//! Small, fast, deterministic 2D noise toolkit.
#[inline]
pub fn hash2(x: i32, y: i32, seed: u32) -> u32 {
    let mut h = (x as u32).wrapping_mul(0x9E37_79B1) ^ (y as u32).wrapping_mul(0x85EB_CA77) ^ seed.wrapping_mul(0xC2B2_AE3D);
    h ^= h >> 15;
    h = h.wrapping_mul(0x2C1B_3C6D);
    h ^= h >> 12;
    h = h.wrapping_mul(0x297A_2D39);
    h ^ (h >> 15)
}
#[inline]
pub fn rand01(x: i32, y: i32, seed: u32) -> f32 {
    (hash2(x, y, seed) >> 8) as f32 / 16_777_216.0
}
#[inline]
fn grad(h: u32, x: f32, y: f32) -> f32 {
    const G: [(f32, f32); 8] = [(1.0, 0.0), (-1.0, 0.0), (0.0, 1.0), (0.0, -1.0), (0.7071, 0.7071), (-0.7071, 0.7071), (0.7071, -0.7071), (-0.7071, -0.7071)];
    let g = G[(h & 7) as usize];
    g.0 * x + g.1 * y
}
#[inline]
pub fn perlin(x: f32, y: f32, seed: u32) -> f32 {
    let (xf, yf) = (x.floor(), y.floor());
    let (xi, yi) = (xf as i32, yf as i32);
    let (fx, fy) = (x - xf, y - yf);
    let u = fx * fx * fx * (fx * (fx * 6.0 - 15.0) + 10.0);
    let v = fy * fy * fy * (fy * (fy * 6.0 - 15.0) + 10.0);
    let a = grad(hash2(xi, yi, seed), fx, fy);
    let b = grad(hash2(xi + 1, yi, seed), fx - 1.0, fy);
    let c = grad(hash2(xi, yi + 1, seed), fx, fy - 1.0);
    let d = grad(hash2(xi + 1, yi + 1, seed), fx - 1.0, fy - 1.0);
    let ab = a + (b - a) * u;
    let cd = c + (d - c) * u;
    (ab + (cd - ab) * v) * 1.5
}
pub fn fbm(mut x: f32, mut y: f32, oct: u32, seed: u32) -> f32 {
    let (mut a, mut s, mut n) = (0.5, 0.0, 0.0);
    for i in 0..oct {
        s += perlin(x, y, seed.wrapping_add(i * 131)) * a;
        n += a;
        a *= 0.5;
        let (nx, ny) = (x * 1.6 - y * 1.2, x * 1.2 + y * 1.6);
        x = nx + 17.3;
        y = ny - 9.1;
    }
    s / n
}
/// Ridged multifractal, 0..1
pub fn ridged(mut x: f32, mut y: f32, oct: u32, seed: u32) -> f32 {
    let (mut a, mut s, mut n, mut prev) = (0.5, 0.0, 0.0, 1.0);
    for i in 0..oct {
        let mut v = 1.0 - (perlin(x, y, seed.wrapping_add(i * 131)) * 1.25).abs().min(1.0);
        v *= v;
        s += v * a * prev;
        n += a;
        prev = v.min(1.0);
        a *= 0.5;
        let (nx, ny) = (x * 1.6 - y * 1.2, x * 1.2 + y * 1.6);
        x = nx + 5.7;
        y = ny + 11.9;
    }
    s / n
}
pub fn billow(x: f32, y: f32, oct: u32, seed: u32) -> f32 {
    let (mut a, mut s, mut n) = (0.5, 0.0, 0.0);
    let (mut x, mut y) = (x, y);
    for i in 0..oct {
        s += perlin(x, y, seed.wrapping_add(i * 77)).abs() * a;
        n += a;
        a *= 0.5;
        x = x * 2.03 + 3.1;
        y = y * 2.03 - 7.7;
    }
    s / n
}
/// Jittered cellular: returns (cell x, cell y, centre x, centre y, d1, d2)
pub fn cell(x: f32, y: f32, jitter: f32, seed: u32) -> (i32, i32, f32, f32, f32, f32) {
    let (xi, yi) = (x.floor() as i32, y.floor() as i32);
    let mut best = (0, 0, 0.0, 0.0, 1e9f32, 1e9f32);
    for j in -1..=1 {
        for i in -1..=1 {
            let (cx, cy) = (xi + i, yi + j);
            let px = cx as f32 + 0.5 + (rand01(cx, cy, seed) - 0.5) * jitter;
            let py = cy as f32 + 0.5 + (rand01(cx, cy, seed ^ 0x55AA) - 0.5) * jitter;
            let d = ((px - x).powi(2) + (py - y).powi(2)).sqrt();
            if d < best.4 {
                best = (cx, cy, px, py, d, best.4);
            } else if d < best.5 {
                best.5 = d;
            }
        }
    }
    best
}
/// Hexagonal cell: (id q, id r, centre x, centre y, distance to edge 0..1)
pub fn hex(x: f32, y: f32, size: f32) -> (i32, i32, f32, f32, f32) {
    let (px, py) = (x / size, y / size);
    let q = 2.0 / 3.0 * px;
    let r = -1.0 / 3.0 * px + 0.577_350_3 * py;
    let s = -q - r;
    let (mut rq, mut rr, rs) = (q.round(), r.round(), s.round());
    let (dq, dr, ds) = ((rq - q).abs(), (rr - r).abs(), (rs - s).abs());
    if dq > dr && dq > ds {
        rq = -rr - rs;
    } else if dr > ds {
        rr = -rq - rs;
    }
    let cx = 1.5 * rq;
    let cy = 1.732_050_8 * (rr + rq * 0.5);
    let (lx, ly) = ((px - cx).abs(), (py - cy).abs());
    let e = (ly * 1.154_700_5).max(lx + ly * 0.577_350_3);
    (rq as i32, rr as i32, cx * size, cy * size, 1.0 - e)
}
#[inline]
pub fn smooth(a: f32, b: f32, x: f32) -> f32 {
    let t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    t * t * (3.0 - 2.0 * t)
}
#[inline]
pub fn lerp(a: f32, b: f32, t: f32) -> f32 {
    a + (b - a) * t
}
