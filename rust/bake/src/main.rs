use kadence_core::world::*;
use rayon::prelude::*;
use std::{fs, io::BufWriter, time::Instant};

fn main() {
    let a: Vec<String> = std::env::args().collect();
    let (layout, out, preview) = (&a[1], &a[2], &a[3]);
    let l: Layout = serde_json_from(layout);
    let t = Instant::now();
    let w = generate(&l, &|s| println!("{:>6.1}s {s}", t.elapsed().as_secs_f32()));
    fs::write(format!("{out}/height.bin"), encode_height(&w.h)).unwrap();
    // nine weights: eight stored, the Lull is the remainder
    let mut wb = vec![0u8; WN * WN * 8];
    for i in 0..WN * WN { wb[i * 8..i * 8 + 8].copy_from_slice(&w.w[i * NB + 1..i * NB + 9]); }
    fs::write(format!("{out}/weights.bin"), wb).unwrap();
    map(&w, &l, preview, 1536);
    for n in &l.nodes {
        let h = sample(&w.h, n.x, n.z);
        let sl = (sample(&w.h, n.x + 8.0, n.z) - sample(&w.h, n.x - 8.0, n.z)).abs().max((sample(&w.h, n.x, n.z + 8.0) - sample(&w.h, n.x, n.z - 8.0)).abs()) / 16.0;
        if (h < 2.0 || sl > 0.35) && n.res != "stillwater" { println!("CHECK {} at {},{} h={h:.1} slope={sl:.2}", n.res, n.x, n.z); }
    }
    let hmax = w.h.iter().cloned().fold(-1e9, f32::max);
    println!("{:>6.1}s done, max {hmax:.0} m", t.elapsed().as_secs_f32());
}
fn serde_json_from(p: &str) -> Layout { kadence_core::parse_layout(&fs::read_to_string(p).unwrap()) }

fn map(w: &World, l: &Layout, path: &str, n: usize) {
    const C: [[f32; 3]; 9] = [[0.30, 0.42, 0.36], [0.30, 0.31, 0.36], [0.55, 0.38, 0.62], [0.20, 0.34, 0.24], [0.83, 0.80, 0.74], [0.62, 0.27, 0.16], [0.28, 0.16, 0.36], [0.86, 0.92, 0.98], [0.46, 0.44, 0.40]];
    let mut px = vec![0u8; n * n * 3];
    let s = 8192.0 / n as f32;
    px.par_chunks_mut(n * 3).enumerate().for_each(|(j, row)| for i in 0..n {
        let (x, z) = (i as f32 * s - HALF, j as f32 * s - HALF);
        let h = sample(&w.h, x, z);
        let (dx, dz) = (sample(&w.h, x + 5.0, z) - sample(&w.h, x - 5.0, z), sample(&w.h, x, z + 5.0) - sample(&w.h, x, z - 5.0));
        let len = (dx * dx + dz * dz + 100.0).sqrt();
        let li = ((-dx * -0.55 + -dz * -0.55) * -1.0 + 10.0 * 0.63) / len;
        let li = 0.35 + 0.95 * li.max(0.0);
        let k = ((z + HALF) / 4.0) as usize * WN + ((x + HALF) / 4.0) as usize;
        let mut c = [0.0; 3];
        for b in 0..9 { let f = w.w[k * NB + b] as f32 / 255.0; for q in 0..3 { c[q] += C[b][q] * f; } }
        if h < 0.0 { let d = (h / -60.0).min(1.0); c = [0.10 - 0.06 * d, 0.32 - 0.2 * d, 0.38 - 0.2 * d]; }
        for lk in &l.lakes { if (x - lk.x).hypot(z - lk.z) < lk.r && h < lk.level { c = match lk.kind.as_str() { "lava" => [1.0, 0.4, 0.05], "stillwater" => [0.05, 0.05, 0.12], _ => [0.12, 0.4, 0.45] }; } }
        for q in 0..3 { row[i * 3 + q] = ((c[q] * li).clamp(0.0, 1.0).powf(0.8) * 255.0) as u8; }
    });
    let f = BufWriter::new(fs::File::create(path).unwrap());
    let mut e = png::Encoder::new(f, n as u32, n as u32);
    e.set_color(png::ColorType::Rgb);
    e.set_depth(png::BitDepth::Eight);
    e.write_header().unwrap().write_image_data(&px).unwrap();
}
