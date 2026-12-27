//! Terrain chunks, foliage scattering and extruded logistics meshes. Plain data, thread friendly.
use crate::noise::*;
use crate::world::*;
use serde::Deserialize;

#[derive(Default, Clone)]
pub struct Geo { pub v: Vec<[f32; 3]>, pub n: Vec<[f32; 3]>, pub uv: Vec<[f32; 2]>, pub i: Vec<i32> }

pub struct Terrain { pub h: Vec<f32>, pub w: Vec<u8>, pub layout: Layout }

impl Terrain {
    pub fn weight(&self, x: f32, z: f32) -> [f32; NB] {
        let (fx, fz) = (((x + HALF) / 4.0 - 0.5).clamp(0.0, WN as f32 - 2.0), ((z + HALF) / 4.0 - 0.5).clamp(0.0, WN as f32 - 2.0));
        let k = (fz as usize * WN + fx as usize) * 8;
        let mut o = [0.0; NB];
        let mut t = 0.0;
        for b in 0..8 { o[b + 1] = self.w[k + b] as f32 / 255.0; t += o[b + 1]; }
        o[0] = (1.0 - t).max(0.0);
        o
    }
    /// Height with sub-texel relief so the ground under your boots is never flat glass.
    pub fn height(&self, x: f32, z: f32) -> f32 {
        let b = sample(&self.h, x, z);
        let s = ((sample(&self.h, x + 2.0, z) - b).abs() + (sample(&self.h, x, z + 2.0) - b).abs()) * 0.5;
        let k = 0.10 + 0.55 * smooth(0.25, 1.4, s);
        b + fbm(x / 6.5, z / 6.5, 3, 777) * k
    }
    pub fn normal(&self, x: f32, z: f32, e: f32) -> [f32; 3] {
        let dx = self.height(x - e, z) - self.height(x + e, z);
        let dz = self.height(x, z - e) - self.height(x, z + e);
        let l = (dx * dx + dz * dz + 4.0 * e * e).sqrt();
        [dx / l, 2.0 * e / l, dz / l]
    }
    /// Square patch, `res` quads a side, with a skirt to hide seams between levels.
    pub fn chunk(&self, x0: f32, z0: f32, size: f32, res: usize) -> Geo {
        let st = size / res as f32;
        let n = res + 1;
        let mut g = Geo::default();
        g.v.reserve(n * n + 4 * n);
        for j in 0..n { for i in 0..n {
            let (x, z) = (x0 + i as f32 * st, z0 + j as f32 * st);
            g.v.push([i as f32 * st, self.height(x, z), j as f32 * st]);
            g.n.push(self.normal(x, z, st.max(1.0)));
        } }
        for j in 0..res { for i in 0..res {
            let a = (j * n + i) as i32;
            let (b, c, d) = (a + 1, a + n as i32, a + n as i32 + 1);
            // split along the flatter diagonal
            if (g.v[a as usize][1] - g.v[d as usize][1]).abs() < (g.v[b as usize][1] - g.v[c as usize][1]).abs() { g.i.extend([a, b, d, a, d, c]); } else { g.i.extend([a, b, c, b, d, c]); }
        } }
        let drop = st * 2.5 + 1.0;
        let edges: [Vec<usize>; 4] = [(0..n).collect(), (0..n).map(|i| (n - 1) * n + i).rev().collect(), (0..n).map(|j| j * n).rev().collect(), (0..n).map(|j| j * n + n - 1).collect()];
        for e in edges {
            let base = g.v.len() as i32;
            for &k in &e { let v = g.v[k]; g.v.push([v[0], v[1] - drop, v[2]]); let nn = g.n[k]; g.n.push(nn); }
            for q in 0..e.len() - 1 { let (a, b) = (e[q] as i32, e[q + 1] as i32); let (c, d) = (base + q as i32, base + q as i32 + 1); g.i.extend([a, c, b, b, c, d]); }
        }
        g
    }
}

/// normal.xz, ambient occlusion, curvature
pub fn detail_map(h: &[f32]) -> Vec<u8> {
    use rayon::prelude::*;
    let blur = |src: &[f32], r: usize| -> Vec<f32> {
        let pass = |s: &[f32]| -> Vec<f32> {
            let mut o = vec![0f32; N * N];
            // horizontal box blur written transposed, so two passes return the original orientation
            let cols: Vec<Vec<f32>> = (0..N).into_par_iter().map(|j| {
                let row = &s[j * N..j * N + N];
                let mut acc: f32 = (0..=r).map(|i| row[i]).sum::<f32>() + row[0] * r as f32;
                (0..N).map(|i| { let v = acc / (2 * r + 1) as f32; acc += row[(i + r + 1).min(N - 1)] - row[i.saturating_sub(r)]; v }).collect()
            }).collect();
            o.par_chunks_mut(N).enumerate().for_each(|(i, out)| for j in 0..N { out[j] = cols[j][i]; });
            o
        };
        pass(&pass(src))
    };
    let (b1, b2) = (blur(h, 5), blur(h, 26));
    let mut out = vec![0u8; N * N * 4];
    out.par_chunks_mut(N * 4).enumerate().for_each(|(j, row)| for i in 0..N {
        let k = j * N + i;
        let (l, r) = (h[j * N + i.saturating_sub(1)], h[j * N + (i + 1).min(N - 1)]);
        let (u, d) = (h[j.saturating_sub(1) * N + i], h[(j + 1).min(N - 1) * N + i]);
        let (dx, dz) = (l - r, u - d);
        let len = (dx * dx + dz * dz + 16.0).sqrt();
        let ao = (1.0 - ((b1[k] - h[k]) * 0.055).clamp(-0.1, 0.55) - ((b2[k] - h[k]) * 0.011).clamp(0.0, 0.4)).clamp(0.0, 1.0);
        let cv = (0.5 + (h[k] - b1[k]) * 0.06).clamp(0.0, 1.0);
        row[i * 4] = ((dx / len * 0.5 + 0.5) * 255.0) as u8;
        row[i * 4 + 1] = ((dz / len * 0.5 + 0.5) * 255.0) as u8;
        row[i * 4 + 2] = (ao * 255.0) as u8;
        row[i * 4 + 3] = (cv * 255.0) as u8;
    });
    out
}

#[derive(Deserialize, Clone, Debug)]
pub struct Rule {
    pub id: String,
    /// instances per 100 m2 where the biome weight is 1
    pub d: f32,
    pub b: [f32; NB],
    #[serde(default = "smax")] pub slope: [f32; 2],
    #[serde(default = "hr")] pub h: [f32; 2],
    #[serde(default = "sc")] pub s: [f32; 2],
    /// cluster noise wavelength and threshold
    #[serde(default)] pub c: [f32; 2],
    #[serde(default)] pub align: f32,
    #[serde(default)] pub sink: f32,
    /// extra clearance from nodes and landmarks
    #[serde(default)] pub clear: f32,
}
fn smax() -> [f32; 2] { [0.0, 0.7] }
fn hr() -> [f32; 2] { [1.5, 900.0] }
fn sc() -> [f32; 2] { [0.8, 1.3] }

/// Deterministic scatter of one rule over one cell. Returns MultiMesh-ready 3x4 rows + 4 custom floats, relative to the cell corner.
pub fn scatter(t: &Terrain, r: &Rule, seed: u32, x0: f32, z0: f32, size: f32, clear: &[[f32; 3]]) -> Vec<f32> {
    let mut out = vec![];
    let step = 10.0 / r.d.max(1e-4).sqrt();
    let n = (size / step).ceil().max(1.0) as i32;
    let step = size / n as f32;
    let (gx, gz) = ((x0 / step).round() as i32, (z0 / step).round() as i32);
    let near: Vec<&[f32; 3]> = clear.iter().filter(|c| c[0] > x0 - c[2] - 30.0 && c[0] < x0 + size + c[2] + 30.0 && c[1] > z0 - c[2] - 30.0 && c[1] < z0 + size + c[2] + 30.0).collect();
    // whole-cell early out
    let any = [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0), (0.5, 0.5)].iter().any(|(a, b)| { let w = t.weight(x0 + a * size, z0 + b * size); (0..NB).any(|k| w[k] * r.b[k] > 0.0) });
    if !any { return out; }
    for j in 0..n { for i in 0..n {
        let (cx, cz) = (gx + i, gz + j);
        let q = |k: u32| rand01(cx, cz, seed.wrapping_mul(31).wrapping_add(k));
        let (x, z) = (x0 + (i as f32 + q(1)) * step, z0 + (j as f32 + q(2)) * step);
        let w = t.weight(x, z);
        let mut p: f32 = (0..NB).map(|k| w[k] * r.b[k]).sum();
        if p <= 0.0 { continue; }
        if r.c[0] > 0.0 { p *= smooth(r.c[1] - 0.12, r.c[1] + 0.12, fbm(x / r.c[0], z / r.c[0], 3, seed ^ 0xABC)); }
        if q(3) >= p { continue; }
        let h = t.height(x, z);
        if h < r.h[0] || h > r.h[1] { continue; }
        let nm = t.normal(x, z, 1.0);
        let sl = 1.0 - nm[1];
        if sl < r.slope[0] || sl > r.slope[1] { continue; }
        if near.iter().any(|c| (c[0] - x).powi(2) + (c[1] - z).powi(2) < (c[2] + r.clear).powi(2)) { continue; }
        let s = lerp(r.s[0], r.s[1], q(4) * q(5) * 0.6 + q(4) * 0.4);
        let a = q(6) * std::f32::consts::TAU;
        let up = { let u = [nm[0] * r.align, 1.0 - r.align + nm[1] * r.align, nm[2] * r.align]; let l = (u[0] * u[0] + u[1] * u[1] + u[2] * u[2]).sqrt(); [u[0] / l, u[1] / l, u[2] / l] };
        let f0 = [a.cos(), 0.0, a.sin()];
        let d = f0[0] * up[0] + f0[2] * up[2];
        let mut xa = [f0[0] - up[0] * d, -up[1] * d, f0[2] - up[2] * d];
        let l = (xa[0] * xa[0] + xa[1] * xa[1] + xa[2] * xa[2]).sqrt();
        for v in &mut xa { *v /= l; }
        let za = [xa[1] * up[2] - xa[2] * up[1], xa[2] * up[0] - xa[0] * up[2], xa[0] * up[1] - xa[1] * up[0]];
        let sy = s * (0.85 + 0.3 * q(7));
        out.extend([xa[0] * s, up[0] * sy, za[0] * s, x - x0, xa[1] * s, up[1] * sy, za[1] * s, h - r.sink * s, xa[2] * s, up[2] * sy, za[2] * s, z - z0, q(8), q(9), nm[1], h]);
    } }
    out
}

// -------------------------------------------------------------- paths and extrusion
fn sub(a: [f32; 3], b: [f32; 3]) -> [f32; 3] { [a[0] - b[0], a[1] - b[1], a[2] - b[2]] }
fn cross(a: [f32; 3], b: [f32; 3]) -> [f32; 3] { [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]] }
fn norm(a: [f32; 3]) -> [f32; 3] { let l = (a[0] * a[0] + a[1] * a[1] + a[2] * a[2]).sqrt().max(1e-6); [a[0] / l, a[1] / l, a[2] / l] }

/// Smooth hermite between two ports. `tight` scales how far the curve honours the port direction.
pub fn curve(a: [f32; 3], na: [f32; 3], b: [f32; 3], nb: [f32; 3], tight: f32, step: f32) -> Vec<[f32; 3]> {
    let d = sub(b, a);
    let l = (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]).sqrt();
    let k = l * tight;
    let n = ((l * 1.2 / step).ceil() as usize).clamp(2, 400);
    (0..=n).map(|i| {
        let t = i as f32 / n as f32;
        let (t2, t3) = (t * t, t * t * t);
        let (h0, h1, h2, h3) = (2.0 * t3 - 3.0 * t2 + 1.0, t3 - 2.0 * t2 + t, -2.0 * t3 + 3.0 * t2, t3 - t2);
        let mut p = [0.0; 3];
        for q in 0..3 { p[q] = h0 * a[q] + h1 * na[q] * k + h2 * b[q] - h3 * nb[q] * k; }
        // height follows a gentler ease than the plan curve
        p[1] = lerp(a[1], b[1], smooth(0.0, 1.0, t) * 0.55 + t * 0.45);
        p
    }).collect()
}

/// Sweep closed or open 2D profile (right, up) along a polyline.
pub fn sweep(pts: &[[f32; 3]], prof: &[[f32; 2]], closed: bool, origin: [f32; 3], g: &mut Geo) {
    let m = prof.len();
    let base = g.v.len() as i32;
    let mut s = 0.0;
    let mut around = vec![0.0f32; m];
    for i in 1..m { around[i] = around[i - 1] + ((prof[i][0] - prof[i - 1][0]).powi(2) + (prof[i][1] - prof[i - 1][1]).powi(2)).sqrt(); }
    for (i, p) in pts.iter().enumerate() {
        let a = pts[i.saturating_sub(1)];
        let b = pts[(i + 1).min(pts.len() - 1)];
        let f = norm(sub(b, a));
        let r = if f[1].abs() > 0.97 { [1.0, 0.0, 0.0] } else { norm(cross(f, [0.0, 1.0, 0.0])) };
        let u = cross(r, f);
        if i > 0 { let d = sub(*p, pts[i - 1]); s += (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]).sqrt(); }
        for k in 0..m {
            let c = prof[k];
            g.v.push([p[0] - origin[0] + r[0] * c[0] + u[0] * c[1], p[1] - origin[1] + r[1] * c[0] + u[1] * c[1], p[2] - origin[2] + r[2] * c[0] + u[2] * c[1]]);
            let (pa, pb) = (prof[(k + m - 1) % m], prof[(k + 1) % m]);
            let (pa, pb) = if closed { (pa, pb) } else { (prof[k.saturating_sub(1)], prof[(k + 1).min(m - 1)]) };
            let t = [pb[0] - pa[0], pb[1] - pa[1]];
            let l = (t[0] * t[0] + t[1] * t[1]).sqrt().max(1e-6);
            let nn = [-t[1] / l, t[0] / l];
            g.n.push([r[0] * nn[0] + u[0] * nn[1], r[1] * nn[0] + u[1] * nn[1], r[2] * nn[0] + u[2] * nn[1]]);
            g.uv.push([around[k], s]);
        }
    }
    let seg = if closed { m } else { m - 1 };
    for i in 0..pts.len() as i32 - 1 { for k in 0..seg as i32 {
        let k2 = (k + 1) % m as i32;
        let (a, b, c, d) = (base + i * m as i32 + k, base + i * m as i32 + k2, base + (i + 1) * m as i32 + k, base + (i + 1) * m as i32 + k2);
        g.i.extend([a, b, c, b, d, c]);
    } }
}
/// Hard-edged box profile helper: duplicates corners so faces stay crisp.
fn hard(p: &[[f32; 2]]) -> Vec<Vec<[f32; 2]>> { (0..p.len()).map(|i| vec![p[i], p[(i + 1) % p.len()]]).collect() }

/// kind -> list of surfaces: belts [moving, frame], pipes [shell, bands], rails [steel, sleepers], tube [glass, rings]
pub fn logistic(kind: &str, pts: &[[f32; 3]]) -> Vec<Geo> {
    let o = pts[0];
    let circ = |r: f32, n: usize| -> Vec<[f32; 2]> { (0..n).map(|i| { let a = -(i as f32) / n as f32 * std::f32::consts::TAU; [a.cos() * r, a.sin() * r] }).collect() };
    let mut cum = vec![0.0f32];
    for i in 1..pts.len() { let d = sub(pts[i], pts[i - 1]); cum.push(cum[i - 1] + (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]).sqrt()); }
    let len = *cum.last().unwrap();
    let at = |s: f32| -> [f32; 3] { let i = cum.partition_point(|c| *c < s).clamp(1, pts.len() - 1); let t = (s - cum[i - 1]) / (cum[i] - cum[i - 1]).max(1e-5); let (a, b) = (pts[i - 1], pts[i]); [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t)] };
    let (mut a, mut b) = (Geo::default(), Geo::default());
    match kind {
        "belt" => {
            sweep(pts, &[[-0.78, 0.0], [0.78, 0.0]], false, o, &mut a);
            for s in [-1.0f32, 1.0] {
                let c = |x: f32| s * x;
                let mut p = vec![[c(0.78), -0.12], [c(0.78), 0.16], [c(0.84), 0.2], [c(1.0), 0.2], [c(1.04), 0.14], [c(1.04), -0.42], [c(0.94), -0.5], [c(0.78), -0.5]];
                if s < 0.0 { p.reverse(); }
                for f in hard(&p) { sweep(pts, &f, false, o, &mut b); }
            }
            for f in hard(&[[-0.78, -0.42], [-0.78, -0.2], [0.78, -0.2], [0.78, -0.42]]) { sweep(pts, &f, false, o, &mut b); }
        }
        "pipe" => {
            sweep(pts, &circ(0.62, 14), true, o, &mut a);
            let n = (len / 4.0).round().max(1.0);
            for i in 0..=n as i32 { let s = (i as f32 / n * len).clamp(0.11, (len - 0.11).max(0.11)); let (p, q) = (at(s - 0.1), at(s + 0.1)); let d = norm(sub(q, p)); let e = [p[0] + d[0] * 0.02, p[1] + d[1] * 0.02, p[2] + d[2] * 0.02]; let w = [q[0] - d[0] * 0.02, q[1] - d[1] * 0.02, q[2] - d[2] * 0.02]; let mut t = Geo::default(); sweep(&[p, e, w, q], &circ(1.0, 14), true, [0.0; 3], &mut t); let m = 14;
                for (k, v) in t.v.iter_mut().enumerate() { let c = [p, e, w, q][k / m]; let r = if k / m == 0 || k / m == 3 { 0.61 } else { 0.76 }; for z in 0..3 { v[z] = c[z] + (v[z] - c[z]) * r - o[z]; } }
                let bs = b.v.len() as i32; b.v.extend(t.v); b.n.extend(t.n); b.uv.extend(t.uv); b.i.extend(t.i.iter().map(|x| x + bs)); }
        }
        "slip" => {
            sweep(pts, &circ(1.35, 20), true, o, &mut a);
            let n = (len / 5.0).round().max(1.0);
            for i in 0..=n as i32 { let s = (i as f32 / n * len).clamp(0.2, (len - 0.2).max(0.2)); let (p, q) = (at(s - 0.18), at(s + 0.18)); sweep(&[p, q], &circ(1.5, 20), true, o, &mut b); }
        }
        "rail" => {
            for x in [-0.95f32, 0.95] { for f in hard(&[[x - 0.09, -0.1], [x - 0.09, 0.18], [x + 0.09, 0.18], [x + 0.09, -0.1]]) { sweep(pts, &f, false, o, &mut a); } }
            let n = (len / 1.1).round().max(1.0);
            for i in 0..n as i32 { let s = (i as f32 + 0.5) / n * len; let (p, q) = (at((s - 0.2).max(0.0)), at((s + 0.2).min(len))); for f in hard(&[[-1.7, -0.45], [-1.6, -0.1], [1.6, -0.1], [1.7, -0.45]]) { sweep(&[p, q], &f, false, o, &mut b); } }
            for f in hard(&[[-2.6, -1.1], [-1.9, -0.32], [1.9, -0.32], [2.6, -1.1]]) { sweep(pts, &f, false, o, &mut b); }
        }
        _ => sweep(pts, &circ(0.045, 5), true, o, &mut a),
    }
    if b.v.is_empty() { vec![a] } else { vec![a, b] }
}
