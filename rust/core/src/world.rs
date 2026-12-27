//! Sarabande: hand-composed macro layout, per-biome landform maths, erosion.
use crate::noise::*;
use rayon::prelude::*;
use serde::{Deserialize, Serialize};

pub const N: usize = 4096;
pub const TEXEL: f32 = 2.0;
pub const HALF: f32 = 4096.0;
pub const HMIN: f32 = -150.0;
pub const HRANGE: f32 = 1000.0;
pub const WN: usize = 2048;
pub const NB: usize = 9;

pub const LULL: usize = 0;
pub const PIPES: usize = 1;
pub const STAIRS: usize = 2;
pub const FEN: usize = 3;
pub const ORCHARD: usize = 4;
pub const KILN: usize = 5;
pub const VELVET: usize = 6;
pub const RIME: usize = 7;
pub const FERMATA: usize = 8;

#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Seed { pub b: usize, pub x: f32, pub z: f32, #[serde(default)] pub w: f32 }
#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct NodeDef { pub res: String, pub p: u8, pub x: f32, pub z: f32 }
#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Flat { pub x: f32, pub z: f32, pub r: f32, #[serde(default)] pub h: Option<f32> }
#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Lake { pub x: f32, pub z: f32, pub r: f32, pub level: f32, pub depth: f32, pub kind: String }
/// A gorge (floor below the land) or a raised spine, drawn as a polyline.
#[derive(Serialize, Deserialize, Clone, Debug)]
pub struct Cut { pub pts: Vec<[f32; 2]>, pub w: f32, pub floor: f32, pub bank: f32, #[serde(default)] pub raise: bool }
#[derive(Serialize, Deserialize, Clone, Debug, Default)]
pub struct Layout {
    #[serde(default)]
    pub cuts: Vec<Cut>,
    pub seeds: Vec<Seed>,
    pub flats: Vec<Flat>,
    pub lakes: Vec<Lake>,
    #[serde(default)]
    pub nodes: Vec<NodeDef>,
}

pub struct World {
    pub h: Vec<f32>,
    /// weights for biomes 0..8 at WN x WN, 9 bytes per texel
    pub w: Vec<u8>,
}

fn warp(x: f32, z: f32) -> (f32, f32) {
    let f = 1.0 / 760.0;
    let wx = fbm(x * f, z * f, 4, 11) * 560.0;
    let wz = fbm(x * f + 40.0, z * f - 13.0, 4, 12) * 560.0;
    (x + wx, z + wz)
}

/// Signed distance-ish to coast. Positive inland.
pub fn coast(x: f32, z: f32) -> f32 {
    let r = (x * x + z * z).sqrt();
    let th = z.atan2(x);
    let (c, s) = (th.cos(), th.sin());
    let lobes = 3560.0 + 520.0 * fbm(c * 1.6 + 3.0, s * 1.6, 3, 21) + 150.0 * (th * 3.0 + 0.7).sin();
    let mut d = lobes - r + fbm(x / 420.0, z / 420.0, 5, 22) * 210.0;
    // the Long Rest: a sea inlet biting in from the south-west
    let (ax, az) = (-1750.0, 3300.0);
    let bite = 620.0 - ((x - ax).powi(2) + ((z - az) * 0.62).powi(2)).sqrt() + fbm(x / 210.0, z / 210.0, 4, 23) * 120.0;
    d = d.min(-bite);
    for (bx, bz, br, k) in [(3500.0, -350.0, 520.0, 0.8), (-3300.0, 250.0, 330.0, 1.3), (-2250.0, -3150.0, 620.0, 1.0), (1500.0, -3750.0, 520.0, 0.7), (2700.0, 2650.0, 560.0, 1.2), (150.0, 3650.0, 420.0, 0.8)] {
        let q = br - ((x - bx as f32).powi(2) + ((z - bz as f32) * k).powi(2)).sqrt() + fbm(x / 230.0, z / 230.0, 4, 25) * 170.0;
        d = d.min(-q);
    }
    for (bx, bz, br) in [(3250.0, 2350.0, 230.0), (-2950.0, -2950.0, 250.0), (-900.0, 3500.0, 170.0), (3700.0, -1500.0, 200.0)] {
        let q = br - ((x - bx as f32).powi(2) + (z - bz as f32).powi(2)).sqrt() + fbm(x / 170.0, z / 170.0, 4, 26) * 120.0;
        d = d.max(q);
    }
    // offshore stacks off the Stopped Pipes
    let isl = 260.0 - ((x + 3640.0).powi(2) + (z - 1350.0).powi(2)).sqrt() + fbm(x / 150.0, z / 150.0, 4, 24) * 90.0;
    d.max(isl)
}

pub fn weights(l: &Layout, x: f32, z: f32) -> [f32; NB] {
    let (wx, wz) = warp(x, z);
    let mut best = [1e9f32; NB];
    for s in &l.seeds {
        let d = ((wx - s.x).powi(2) + (wz - s.z).powi(2)).sqrt() - s.w;
        if d < best[s.b] { best[s.b] = d; }
    }
    // the Fermata is a true circle, untouched by the warp
    if let Some(f) = l.seeds.iter().find(|s| s.b == FERMATA) {
        let d = ((x - f.x).powi(2) + (z - f.z).powi(2)).sqrt();
        best[FERMATA] = if d < f.w { -5000.0 } else { (d - f.w) * 4.5 - 420.0 };
    }
    let m = best.iter().cloned().fold(1e9, f32::min);
    let mut w = [0.0; NB];
    let mut t = 0.0;
    for i in 0..NB {
        w[i] = (-(best[i] - m) / 58.0).exp();
        if w[i] < 0.004 { w[i] = 0.0; }
        t += w[i];
    }
    for v in &mut w { *v /= t; }
    w
}

fn terrace(h: f32, step: f32, sharp: f32) -> f32 {
    let k = h / step;
    let f = k - k.floor();
    (k.floor() + smooth(0.5 - sharp, 0.5 + sharp, f)) * step
}

/// Hopper crystal staircase, the signature landform of the Iridine Stairs.
fn hopper(x: f32, z: f32) -> f32 {
    let s = 430.0;
    let (gx, gz) = ((x / s).floor() as i32, (z / s).floor() as i32);
    let mut out: f32 = 0.0;
    for j in -1..=1 {
        for i in -1..=1 {
            let (cx, cz) = (gx + i, gz + j);
            let r = |k: u32| rand01(cx, cz, 900 + k);
            if r(9) < 0.22 { continue; }
            let px = (cx as f32 + 0.5 + (r(0) - 0.5) * 0.7) * s;
            let pz = (cz as f32 + 0.5 + (r(1) - 0.5) * 0.7) * s;
            let a = (r(2) * 4.0).floor() * 0.19 + r(3) * 0.12;
            let (sa, ca) = a.sin_cos();
            let (dx, dz) = (x - px, z - pz);
            let (u, v) = ((dx * ca + dz * sa) * (0.8 + r(4) * 0.5), -dx * sa + dz * ca);
            let c = u.abs().max(v.abs());
            let rad = 110.0 + r(5) * 130.0;
            let w = 15.0 + r(6) * 13.0;
            let st = 9.0 + r(7) * 11.0;
            // quarter-turn spiral offset
            let q = if u.abs() > v.abs() { if u > 0.0 { 0.0 } else { 2.0 } } else if v > 0.0 { 1.0 } else { 3.0 };
            let k = (rad - c + q * w * 0.25) / w;
            if k <= 0.0 { continue; }
            let kmax = (rad / w * (0.45 + 0.3 * r(8))).floor();
            let mut lev = k.floor().min(kmax);
            if k.floor() > kmax { lev = kmax - (k.floor() - kmax) * 0.8; }
            out = out.max(lev.max(0.0) * st + q * st * 0.25 * (lev > 0.0) as i32 as f32);
        }
    }
    out
}

fn pipes(x: f32, z: f32, d: f32) -> f32 {
    let size = 9.0 + 3.0 * perlin(x / 900.0, z / 900.0, 71);
    let size = if size > 9.5 { 12.0 } else { 9.0 };
    let (q, r, cx, cz, _) = hex(x, z, size);
    let m = fbm(cx / 360.0, cz / 360.0, 4, 31);
    let ridge = ridged(cx / 520.0 + 9.0, cz / 520.0, 3, 32);
    let mask = smooth(0.42, 0.66, ridge + m * 0.35);
    let cliffs = smooth(40.0, 330.0, d) * 58.0;
    let jitter = (rand01(q, r, 33) - 0.5) * lerp(1.4, 26.0, mask * mask);
    let tall = mask * (70.0 + 95.0 * smooth(-0.3, 0.5, m));
    8.0 + cliffs + tall + jitter + m * 10.0
}

pub fn biome_height(b: usize, x: f32, z: f32, d: f32) -> f32 {
    match b {
        LULL => {
            let roll = fbm(x / 640.0, z / 640.0, 5, 41) * 34.0;
            let tors = smooth(0.62, 0.82, ridged(x / 560.0, z / 560.0, 4, 42)) * 52.0;
            let t = terrace(tors, 17.0, 0.16);
            42.0 + roll + t + billow(x / 70.0, z / 70.0, 2, 43) * 2.2
        }
        PIPES => pipes(x, z, d),
        STAIRS => 58.0 + fbm(x / 700.0, z / 700.0, 3, 51) * 16.0 + hopper(x, z),
        FEN => {
            let m = fbm(x / 210.0, z / 210.0, 4, 61);
            let hum = smooth(0.15, 0.55, fbm(x / 95.0, z / 95.0, 3, 62)) * 9.0;
            let spine = smooth(0.70, 0.9, ridged(x / 480.0, z / 480.0, 3, 63)) * 34.0;
            1.6 + m * 7.5 + hum + spine
        }
        ORCHARD => {
            let (wx, wz) = (x + fbm(x / 300.0, z / 300.0, 3, 74) * 90.0, z);
            let t = (wx * 0.86 + wz * 0.5) / 118.0;
            let f = t - t.floor();
            let dune = if f < 0.7 { smooth(0.0, 0.7, f) } else { 1.0 - smooth(0.7, 1.0, f) };
            let amp = 7.0 + 15.0 * smooth(-0.2, 0.5, fbm(x / 420.0, z / 420.0, 3, 75));
            let fins = smooth(0.74, 0.86, ridged(x / 640.0, z / 640.0, 3, 76)) * 78.0;
            30.0 + dune * amp + fins + fbm(x / 800.0, z / 800.0, 3, 77) * 22.0
        }
        KILN => {
            let m = ridged(x / 780.0, z / 780.0, 5, 81);
            let f = fbm(x / 330.0, z / 330.0, 4, 82);
            let mesa = terrace(m * 210.0 + f * 46.0, 27.0, 0.13);
            let canyon = smooth(0.80, 0.94, 1.0 - (perlin(x / 520.0, z / 520.0, 83) + 0.25 * f).abs() * 1.6);
            78.0 + mesa * 0.92 - canyon * 62.0
        }
        VELVET => {
            let m = fbm(x / 520.0, z / 520.0, 4, 91);
            let (_, _, _, _, d1, _) = cell(x / 340.0, z / 340.0, 0.8, 92);
            let sink = smooth(0.30, 0.16, d1) * 46.0;
            let roots = smooth(0.72, 0.92, ridged(x / 260.0, z / 260.0, 2, 93)) * 13.0;
            56.0 + m * 40.0 - sink + roots
        }
        RIME => {
            let r = ridged(x / 1150.0, z / 1150.0, 7, 101);
            let v = smooth(0.12, 0.75, r);
            120.0 + v * v * 520.0 + fbm(x / 300.0, z / 300.0, 4, 102) * 26.0
        }
        _ => 40.0,
    }
}

pub fn fermata_height(r: f32, th: f32, rad: f32) -> f32 {
    // Chladni figures pressed into the floor of a two-kilometre bowl, ringed by a broken rim
    let t = r / rad;
    let floor = 24.0 + smooth(0.0, 0.75, t) * 14.0;
    let chl = ((t * 34.0).cos() * (th * 6.0).cos() + (t * 21.0 + 1.3).cos() * (th * 10.0).cos()) * 3.4 * smooth(0.10, 0.2, t) * smooth(0.86, 0.72, t);
    let gate = |c: f32, w: f32| { let mut a = (th - c).abs(); if a > std::f32::consts::PI { a = 2.0 * std::f32::consts::PI - a; } smooth(w, w * 0.45, a) };
    let g = gate(1.72, 0.20).max(gate(-2.6, 0.13)).max(gate(-0.35, 0.13));
    let teeth = 0.72 + 0.28 * (th * 23.0).sin() * (th * 9.0 + 1.0).cos();
    let rim = (-((t - 0.95) / 0.085).powi(2)).exp() * 215.0 * teeth * (1.0 - g * 0.97);
    let dais = smooth(0.105, 0.09, t) * 20.0;
    floor + chl + rim + dais
}

pub fn generate(l: &Layout, log: &(dyn Fn(&str) + Sync)) -> World {
    // biome weights at half resolution
    let mut w = vec![0u8; WN * WN * NB];
    w.par_chunks_mut(WN * NB).enumerate().for_each(|(j, row)| {
        for i in 0..WN {
            let (x, z) = ((i as f32 + 0.5) * 4.0 - HALF, (j as f32 + 0.5) * 4.0 - HALF);
            let ww = weights(l, x, z);
            for b in 0..NB { row[i * NB + b] = (ww[b] * 255.0 + 0.5) as u8; }
        }
    });
    log("biomes");
    let ferm = l.seeds.iter().find(|s| s.b == FERMATA).cloned().unwrap_or(Seed { b: FERMATA, x: 0.0, z: 0.0, w: 900.0 });
    let mut h = vec![0f32; N * N];
    h.par_chunks_mut(N).enumerate().for_each(|(j, row)| {
        for (i, out) in row.iter_mut().enumerate() {
            let (x, z) = (i as f32 * TEXEL - HALF, j as f32 * TEXEL - HALF);
            let d = coast(x, z);
            if d < -700.0 { *out = -75.0; continue; }
            let ww = weights(l, x, z);
            let mut v = 0.0;
            for b in 0..NB {
                if ww[b] > 0.0 && b != FERMATA { v += ww[b] * biome_height(b, x, z, d); }
            }
            let (fx, fz) = (x - ferm.x, z - ferm.z);
            let fr = (fx * fx + fz * fz).sqrt();
            if fr < ferm.w * 1.35 {
                let base = if ww[FERMATA] < 0.999 { v / (1.0 - ww[FERMATA]) } else { 40.0 };
                let fh = fermata_height(fr, fz.atan2(fx), ferm.w);
                v = lerp(base.max(fh), fh, smooth(1.12, 0.93, fr / ferm.w));
            }
            // land falls away into the sea
            let shelf = smooth(-20.0, 300.0, d);
            let beach = smooth(-40.0, 90.0, d);
            let sea = -75.0 + 71.0 * smooth(-700.0, -10.0, d);
            let steep = ww[PIPES] + ww[RIME] * 0.5;
            let k = lerp(shelf, smooth(-5.0, 45.0, d), steep.min(1.0));
            *out = lerp(sea, lerp(3.0, v, k), beach);
        }
    });
    log("landforms");
    erode(&mut h, &w, 1_400_000);
    log("erosion");
    apply_layout(&mut h, l);
    World { h, w }
}

/// Droplet erosion at 4 m, applied back as a delta so crystal and column biomes keep hard edges.
fn erode(h: &mut [f32], w: &[u8], drops: u32) {
    let n = WN;
    let mut g: Vec<f32> = (0..n * n).map(|i| h[(i / n) * 2 * N + (i % n) * 2]).collect();
    let orig = g.clone();
    let soft: Vec<f32> = (0..n * n).map(|i| {
        let b = &w[i * NB..i * NB + NB];
        1.0 - (b[PIPES] as f32 + b[STAIRS] as f32 + b[FERMATA] as f32 + b[ORCHARD] as f32 * 0.6 + b[KILN] as f32 * 0.35) / 255.0
    }).collect();
    let mut rng = 0x1234_5678u32;
    let mut rnd = || { rng ^= rng << 13; rng ^= rng >> 17; rng ^= rng << 5; (rng >> 8) as f32 / 16_777_216.0 };
    let sample = |g: &[f32], x: f32, y: f32| -> (f32, f32, f32) {
        let (i, j) = (x as usize, y as usize);
        let (u, v) = (x - i as f32, y - j as f32);
        let k = j * n + i;
        let (a, b, c, d) = (g[k], g[k + 1], g[k + n], g[k + n + 1]);
        ((a * (1.0 - u) + b * u) * (1.0 - v) + (c * (1.0 - u) + d * u) * v, (b - a) * (1.0 - v) + (d - c) * v, (c - a) * (1.0 - u) + (d - b) * u)
    };
    for _ in 0..drops {
        let (mut x, mut y) = (rnd() * (n - 3) as f32 + 1.0, rnd() * (n - 3) as f32 + 1.0);
        let (mut dx, mut dy, mut vel, mut water, mut sed) = (0.0f32, 0.0f32, 1.0f32, 1.0f32, 0.0f32);
        for _ in 0..38 {
            let (hh, gx, gy) = sample(&g, x, y);
            if hh < -2.0 { break; }
            dx = dx * 0.08 - gx * 0.92;
            dy = dy * 0.08 - gy * 0.92;
            let l = (dx * dx + dy * dy).sqrt();
            if l < 1e-5 { break; }
            dx /= l; dy /= l;
            let (nx, ny) = (x + dx, y + dy);
            if nx < 1.0 || ny < 1.0 || nx > (n - 3) as f32 || ny > (n - 3) as f32 { break; }
            let nh = sample(&g, nx, ny).0;
            let dh = nh - hh;
            let (i, j) = (x as usize, y as usize);
            let k = j * n + i;
            let cap = (-dh).max(0.02) * vel * water * 1.6;
            let (u, v) = (x - i as f32, y - j as f32);
            let ws = [(k, (1.0 - u) * (1.0 - v)), (k + 1, u * (1.0 - v)), (k + n, (1.0 - u) * v), (k + n + 1, u * v)];
            if sed > cap || dh > 0.0 {
                let dep = if dh > 0.0 { dh.min(sed) } else { (sed - cap) * 0.14 };
                sed -= dep;
                for (c, wt) in ws { g[c] += dep * wt; }
            } else {
                let er = ((cap - sed) * 0.11).min(-dh) * soft[k];
                sed += er;
                for (c, wt) in ws { g[c] -= er * wt; }
            }
            vel = (vel * vel + (-dh) * 0.9).max(0.0).sqrt().min(9.0);
            water *= 0.975;
            x = nx; y = ny;
        }
    }
    let delta: Vec<f32> = g.iter().zip(&orig).map(|(a, b)| (a - b).clamp(-26.0, 14.0)).collect();
    h.par_chunks_mut(N).enumerate().for_each(|(j, row)| {
        for (i, v) in row.iter_mut().enumerate() {
            let (x, y) = ((i as f32 * 0.5).min((n - 2) as f32), (j as f32 * 0.5).min((n - 2) as f32));
            let (a, b) = (x as usize, y as usize);
            let (u, t) = (x - a as f32, y - b as f32);
            let k = b * n + a;
            *v += (delta[k] * (1.0 - u) + delta[k + 1] * u) * (1.0 - t) + (delta[k + n] * (1.0 - u) + delta[k + n + 1] * u) * t;
        }
    });
}

fn stamp(h: &mut [f32], x: f32, z: f32, outer: f32, f: impl Fn(f32, f32, f32, f32) -> f32) {
    let (cx, cz) = ((x + HALF) / TEXEL, (z + HALF) / TEXEL);
    let r = (outer / TEXEL) as i32 + 2;
    for j in (cz as i32 - r).max(0)..(cz as i32 + r).min(N as i32 - 1) {
        for i in (cx as i32 - r).max(0)..(cx as i32 + r).min(N as i32 - 1) {
            let d = (((i as f32 - cx).powi(2) + (j as f32 - cz).powi(2)).sqrt()) * TEXEL;
            if d <= outer {
                let k = j as usize * N + i as usize;
                h[k] = f(d, h[k], i as f32 * TEXEL - HALF, j as f32 * TEXEL - HALF);
            }
        }
    }
}
fn mean(h: &[f32], x: f32, z: f32, r: f32) -> f32 {
    let (mut s, mut n) = (0.0, 0.0);
    let m = 9;
    for j in -m..=m { for i in -m..=m {
        let (dx, dz) = (i as f32 / m as f32 * r, j as f32 / m as f32 * r);
        if dx * dx + dz * dz <= r * r { s += sample(h, x + dx, z + dz); n += 1.0; }
    } }
    s / n
}

fn cuts(h: &mut [f32], l: &Layout) {
    h.par_chunks_mut(N).enumerate().for_each(|(j, row)| {
        let z = j as f32 * TEXEL - HALF;
        for c in &l.cuts {
            let reach = c.w + c.bank + 90.0;
            for s in c.pts.windows(2) {
                let (a, b) = (s[0], s[1]);
                if z < a[1].min(b[1]) - reach || z > a[1].max(b[1]) + reach { continue; }
                let i0 = (((a[0].min(b[0]) - reach + HALF) / TEXEL).max(0.0)) as usize;
                let i1 = (((a[0].max(b[0]) + reach + HALF) / TEXEL).max(0.0) as usize).min(N - 1);
                for i in i0..=i1 {
                    let x = i as f32 * TEXEL - HALF;
                    let px = x + fbm(x / 130.0, z / 130.0, 4, 201) * 85.0;
                    let pz = z + fbm(x / 130.0 + 7.0, z / 130.0, 4, 202) * 85.0;
                    let (vx, vz) = (b[0] - a[0], b[1] - a[1]);
                    let t = (((px - a[0]) * vx + (pz - a[1]) * vz) / (vx * vx + vz * vz)).clamp(0.0, 1.0);
                    let d = ((px - a[0] - vx * t).powi(2) + (pz - a[1] - vz * t).powi(2)).sqrt();
                    if c.raise {
                        let k = smooth(c.w + c.bank, c.w * 0.3, d);
                        row[i] += k * c.floor * (0.75 + 0.5 * ridged(x / 160.0, z / 160.0, 4, 203));
                    } else {
                        let k = smooth(c.w + c.bank, c.w, d);
                        let fl = c.floor + fbm(x / 60.0, z / 60.0, 3, 204) * 3.0;
                        // strata ledges on the gorge walls
                        let kk = lerp(k, terrace(k, 0.25, 0.22), 0.6);
                        if row[i] > fl { row[i] = lerp(row[i], fl, kk); }
                    }
                }
            }
        }
    });
}

/// Organic radius: a circle with a wandering edge.
fn wob(d: f32, x: f32, z: f32, amt: f32) -> f32 { d * (1.0 + amt * fbm(x / 95.0, z / 95.0, 3, 301)) }

pub fn apply_layout(h: &mut [f32], l: &Layout) {
    cuts(h, l);
    for f in &l.flats {
        let t = f.h.unwrap_or_else(|| mean(h, f.x, f.z, f.r * 0.8).max(5.0));
        let (r, o) = (f.r, f.r * 1.55 + 30.0);
        stamp(h, f.x, f.z, o * 1.3, |d, v, x, z| {
            let d = wob(d, x, z, 0.75);
            let k = smooth(o, r, d);
            lerp(v, t + (v - t) * 0.045, k)
        });
    }
    for k in &l.lakes {
        let o = k.r * 1.7 + 24.0;
        stamp(h, k.x, k.z, o * 1.3, |d, v, x, z| {
            let d = wob(d, x, z, 0.6);
            let bed = k.level - k.depth * (1.0 - (d / k.r).powi(2)).max(0.0).powf(0.6);
            if d < k.r { bed.min(k.level - 0.3) } else {
                let rim = k.level + 1.6 + (d - k.r) * 0.06;
                lerp(rim, v.max(rim * smooth(o, k.r, d) + v * (1.0 - smooth(o, k.r, d))), smooth(k.r, o, d))
            }
        });
    }
    for n in &l.nodes {
        let t = mean(h, n.x, n.z, 9.0);
        stamp(h, n.x, n.z, 30.0, |d, v, _, _| lerp(v, t + (v - t) * 0.06, smooth(30.0, 12.0, d)));
    }
}

#[inline]
pub fn sample(h: &[f32], x: f32, z: f32) -> f32 {
    let fx = ((x + HALF) / TEXEL).clamp(0.0, (N - 2) as f32);
    let fz = ((z + HALF) / TEXEL).clamp(0.0, (N - 2) as f32);
    let (i, j) = (fx as usize, fz as usize);
    let (u, v) = (fx - i as f32, fz - j as f32);
    let k = j * N + i;
    (h[k] * (1.0 - u) + h[k + 1] * u) * (1.0 - v) + (h[k + N] * (1.0 - u) + h[k + N + 1] * u) * v
}

/// Row-delta u16, split into byte planes so generic compressors do well.
pub fn encode_height(h: &[f32]) -> Vec<u8> {
    let q: Vec<u16> = h.iter().map(|v| (((v - HMIN) / HRANGE).clamp(0.0, 1.0) * 65535.0 + 0.5) as u16).collect();
    let mut out = vec![0u8; q.len() * 2];
    for i in 0..q.len() {
        let p = if i % N == 0 { if i >= N { q[i - N] } else { 0 } } else { q[i - 1] };
        let d = q[i].wrapping_sub(p);
        let z = ((d << 1) as i16 ^ ((d as i16) >> 15)) as u16;
        out[i] = z as u8;
        out[q.len() + i] = (z >> 8) as u8;
    }
    out
}
pub fn decode_height(b: &[u8]) -> Vec<f32> {
    let n = b.len() / 2;
    let mut q = vec![0u16; n];
    for i in 0..n {
        let z = b[i] as u16 | (b[n + i] as u16) << 8;
        let d = (z >> 1) ^ (0u16.wrapping_sub(z & 1));
        let p = if i % N == 0 { if i >= N { q[i - N] } else { 0 } } else { q[i - 1] };
        q[i] = p.wrapping_add(d);
    }
    q.into_par_iter().map(|v| v as f32 / 65535.0 * HRANGE + HMIN).collect()
}
