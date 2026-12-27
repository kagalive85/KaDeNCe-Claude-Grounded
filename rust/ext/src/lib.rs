//! Engine-facing classes: KWorld (terrain, scatter) and KSim (factory).
use godot::builtin::VarDictionary;
use godot::classes::{image, mesh, rendering_server, Image, RenderingServer};
use godot::prelude::*;
use kadence_core::{mesh as km, sim::*, world as kw};
use std::sync::{mpsc, Arc, Mutex, RwLock};

struct Kadence;
#[gdextension]
unsafe impl ExtensionLibrary for Kadence {}

type A3 = [f32; 3];
fn v3(a: A3) -> Vector3 { Vector3::new(a[0], a[1], a[2]) }
fn a3(v: Vector3) -> A3 { [v.x, v.y, v.z] }
fn pv(v: &[A3]) -> PackedVector3Array { v.iter().map(|a| v3(*a)).collect() }
fn arrays(g: &km::Geo) -> VarArray {
    let mut a = VarArray::new();
    a.resize(mesh::ArrayType::MAX.ord() as usize, &Variant::nil());
    a.set(mesh::ArrayType::VERTEX.ord() as usize, &pv(&g.v).to_variant());
    a.set(mesh::ArrayType::NORMAL.ord() as usize, &pv(&g.n).to_variant());
    if !g.uv.is_empty() { a.set(mesh::ArrayType::TEX_UV.ord() as usize, &g.uv.iter().map(|u| Vector2::new(u[0], u[1])).collect::<PackedVector2Array>().to_variant()); }
    a.set(mesh::ArrayType::INDEX.ord() as usize, &PackedInt32Array::from(g.i.as_slice()).to_variant());
    a
}

enum Job { Chunk { key: i64, x: f32, z: f32, size: f32, res: usize }, Scatter { key: i64, x: f32, z: f32, size: f32, set: usize } }
enum Done { Chunk { key: i64, g: km::Geo, col: Vec<f32> }, Scatter { key: i64, set: usize, v: Vec<(usize, Vec<f32>)> } }

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct KWorld {
    t: Option<Arc<km::Terrain>>,
    rules: Arc<RwLock<Vec<Vec<km::Rule>>>>,
    clear: Arc<RwLock<Vec<[f32; 3]>>>,
    tx: Option<mpsc::Sender<Job>>,
    rx: Option<Mutex<mpsc::Receiver<Done>>>,
}
#[godot_api]
impl KWorld {
    #[func]
    fn setup(&mut self, height: PackedByteArray, weights: PackedByteArray, layout: GString, threads: i64) {
        let h = kw::decode_height(height.as_slice());
        let layout = kadence_core::parse_layout(&layout.to_string());
        *self.clear.write().unwrap() = layout.nodes.iter().map(|n| [n.x, n.z, 9.0]).collect();
        let t = Arc::new(km::Terrain { h, w: weights.to_vec(), layout });
        self.t = Some(t.clone());
        let (tx, jobs) = mpsc::channel::<Job>();
        let (done, rx) = mpsc::channel::<Done>();
        let jobs = Arc::new(Mutex::new(jobs));
        for _ in 0..threads.max(1) {
            let (jobs, done, t, rules, clear) = (jobs.clone(), done.clone(), t.clone(), self.rules.clone(), self.clear.clone());
            std::thread::spawn(move || loop {
                let j = { let q = jobs.lock().unwrap(); q.recv() };
                let Ok(j) = j else { return };
                let d = match j {
                    Job::Chunk { key, x, z, size, res } => {
                        let g = t.chunk(x, z, size, res);
                        let col = if size <= 128.0 { let n = res + 1; (0..n * n).map(|i| g.v[i][1]).collect() } else { vec![] };
                        Done::Chunk { key, g, col }
                    }
                    Job::Scatter { key, x, z, size, set } => {
                        let rules = rules.read().unwrap()[set].clone();
                        let clear = clear.read().unwrap().clone();
                        let v = rules.iter().enumerate().map(|(i, r)| (i, km::scatter(&t, r, set as u32 * 1000 + i as u32 + 7, x, z, size, &clear))).filter(|v| !v.1.is_empty()).collect();
                        Done::Scatter { key, set, v }
                    }
                };
                if done.send(d).is_err() { return; }
            });
        }
        self.tx = Some(tx);
        self.rx = Some(Mutex::new(rx));
    }
    #[func]
    fn set_rules(&mut self, sets: VariantArrayJson) { *self.rules.write().unwrap() = serde_json::from_str(&sets.to_string()).expect("scatter rules"); }
    #[func]
    fn add_clear(&mut self, x: f32, z: f32, r: f32) { self.clear.write().unwrap().push([x, z, r]); }
    #[func]
    fn height(&self, x: f32, z: f32) -> f32 { self.t.as_ref().map_or(0.0, |t| t.height(x, z)) }
    #[func]
    fn normal(&self, x: f32, z: f32) -> Vector3 { self.t.as_ref().map_or(Vector3::UP, |t| v3(t.normal(x, z, 1.0))) }
    #[func]
    fn weights(&self, x: f32, z: f32) -> PackedFloat32Array { self.t.as_ref().map_or(PackedFloat32Array::new(), |t| PackedFloat32Array::from(t.weight(x, z).as_slice())) }
    #[func]
    fn biome(&self, x: f32, z: f32) -> i64 { let w = self.t.as_ref().unwrap().weight(x, z); (0..9).max_by(|a, b| w[*a].total_cmp(&w[*b])).unwrap() as i64 }
    #[func]
    fn detail_image(&self) -> Option<Gd<Image>> { let d = km::detail_map(&self.t.as_ref()?.h); Image::create_from_data(4096, 4096, false, image::Format::RGBA8, &PackedByteArray::from(d.as_slice())) }
    #[func]
    fn height_image(&self) -> Option<Gd<Image>> {
        let t = self.t.as_ref()?;
        let mut b = Vec::with_capacity(2048 * 2048 * 4);
        for j in 0..2048 { for i in 0..2048 { b.extend(t.h[j * 2 * 4096 + i * 2].to_le_bytes()); } }
        Image::create_from_data(2048, 2048, false, image::Format::RF, &PackedByteArray::from(b.as_slice()))
    }
    #[func]
    fn weight_image(&self, k: i64) -> Option<Gd<Image>> {
        let w = &self.t.as_ref()?.w;
        let b: Vec<u8> = w.chunks(8).flat_map(|c| if k == 0 { [c[0], c[1], c[2], c[3]] } else { [c[4], c[5], c[6], c[7]] }).collect();
        Image::create_from_data(2048, 2048, false, image::Format::RGBA8, &PackedByteArray::from(b.as_slice()))
    }
    #[func]
    fn ask_chunk(&self, key: i64, x: f32, z: f32, size: f32, res: i64) { let _ = self.tx.as_ref().unwrap().send(Job::Chunk { key, x, z, size, res: res as usize }); }
    #[func]
    fn ask_scatter(&self, key: i64, x: f32, z: f32, size: f32, set: i64) { let _ = self.tx.as_ref().unwrap().send(Job::Scatter { key, x, z, size, set: set as usize }); }
    /// Finished work: [kind, key, payload...]
    #[func]
    fn poll(&self, max: i64) -> VarArray {
        let mut out = VarArray::new();
        let Some(rx) = &self.rx else { return out };
        let rx = rx.lock().unwrap();
        for _ in 0..max {
            match rx.try_recv() {
                Ok(Done::Chunk { key, g, col }) => out.push(&varray![0, key, &arrays(&g), &PackedFloat32Array::from(col.as_slice())].to_variant()),
                Ok(Done::Scatter { key, set, v }) => {
                    let mut l = VarArray::new();
                    for (i, b) in v { l.push(&varray![i as i64, &PackedFloat32Array::from(b.as_slice())].to_variant()); }
                    out.push(&varray![1, key, set as i64, &l].to_variant());
                }
                Err(_) => break,
            }
        }
        out
    }
}
type VariantArrayJson = GString;

#[derive(GodotClass)]
#[class(base=RefCounted, init)]
struct KSim { s: Sim, mm: Vec<Rid>, cap: Vec<i32>, bufs: Vec<Vec<f32>>, #[init(val = 1.0)] item_scale: f32 }

fn slots_arr(c: &Content, v: &[Slot]) -> VarArray { v.iter().map(|s| varray![&GString::from(c.item_ids[s.item as usize].as_str()), s.n as i64].to_variant()).collect() }
#[godot_api]
impl KSim {
    #[func]
    fn setup(&mut self, content: GString) { self.s = Sim::new(&content.to_string()); }
    #[func]
    fn tick(&mut self, dt: f32) { self.s.tick(dt); }
    #[func]
    fn time(&self) -> f64 { self.s.time }
    fn bi(&self, b: &GString) -> usize { self.s.c.build_ix[&b.to_string()] }
    fn ii(&self, b: &GString) -> i32 { self.s.c.item_ix.get(&b.to_string()).map_or(-1, |v| *v as i32) }
    #[func]
    fn add(&mut self, b: GString, pos: Vector3, yaw: f32, node: i64, item: GString, rate: f32) -> i64 { let (k, i) = (self.bi(&b), self.ii(&item)); self.s.add(k, a3(pos), yaw, node as i32, i, rate) as i64 }
    #[func]
    fn add_path(&mut self, b: GString, src: i64, sp: i64, dst: i64, dp: i64, pts: PackedVector3Array) -> i64 { let k = self.bi(&b); self.s.add_path(k, src as u32, sp as u8, dst as u32, dp as u8, pts.as_slice().iter().map(|p| a3(*p)).collect()) as i64 }
    #[func]
    fn remove(&mut self, id: i64) { self.s.remove(id as u32); }
    #[func]
    fn exists(&self, id: i64) -> bool { self.s.e(id as u32).is_some() }
    #[func]
    fn upgrade(&mut self, id: i64, b: GString) {
        let k = self.bi(&b);
        let r = self.s.c.builds[k].param;
        if let Some(e) = self.s.em(id as u32) { e.b = k as u16; match &mut e.body { Body::Belt { rate, .. } => *rate = r, Body::Miner { rate, .. } => { let old = *rate; let base = [60.0, 120.0, 240.0].into_iter().find(|b| [0.5, 1.0, 2.0].contains(&(old / b))).unwrap_or(60.0); *rate = r * old / base; } _ => {} } }
        self.s.rebuild();
    }
    #[func]
    fn line(&mut self, a: i64, b: i64) -> bool { self.s.line(a as u32, b as u32) }
    #[func]
    fn unline(&mut self, a: i64, b: i64) { self.s.unline(a as u32, b as u32); }
    #[func]
    fn line_count(&self, a: i64) -> i64 { self.s.line_count(a as u32) as i64 }
    #[func]
    fn lines(&self) -> PackedInt32Array { self.s.lines.iter().flat_map(|l| [l.0 as i32, l.1 as i32]).collect() }
    #[func]
    fn contents(&self, id: i64) -> VarArray { slots_arr(&self.s.c, &self.s.contents(id as u32)) }
    #[func]
    fn insert(&mut self, id: i64, item: GString, n: i64) -> i64 { let i = self.ii(&item); if i < 0 { 0 } else { self.s.insert(id as u32, i as u16, n as u32) as i64 } }
    #[func]
    fn extract(&mut self, id: i64, item: GString, n: i64) -> i64 { let i = self.ii(&item); if i < 0 { 0 } else { self.s.extract(id as u32, i as u16, n as u32) as i64 } }
    #[func]
    fn set_recipe(&mut self, id: i64, r: GString) -> VarArray { let k = self.s.c.recipe_ix.get(&r.to_string()).map_or(-1, |v| *v as i32); let b = self.s.set_recipe(id as u32, k); slots_arr(&self.s.c, &b) }
    #[func]
    fn set_tempo(&mut self, id: i64, t: f32) { if let Some(w) = self.s.work_mut(id as u32) { w.tempo = t; } }
    #[func]
    fn set_off(&mut self, id: i64, off: bool) { if let Some(Ent { body: Body::Switch { on }, .. }) = self.s.em(id as u32) { *on = !off; self.s.rebuild(); return; } if let Some(w) = self.s.work_mut(id as u32) { w.off = off; } }
    #[func]
    fn set_filter(&mut self, id: i64, k: i64, f: GString) {
        let v = match f.to_string().as_str() { "any" => -1, "none" => -2, "rest" => -3, "overflow" => -4, _ => self.ii(&f) };
        if let Some(Ent { body: Body::Splitter { filt, .. }, .. }) = self.s.em(id as u32) { filt[k as usize] = v; }
    }
    #[func]
    fn set_tag(&mut self, id: i64, t: GString) { if let Some(e) = self.s.em(id as u32) { e.tag = t.to_string(); if let Body::Station { name } = &mut e.body { *name = t.to_string(); } } }
    #[func]
    fn set_unload(&mut self, id: i64, u: bool) { match self.s.em(id as u32).map(|e| &mut e.body) { Some(Body::Platform { unload, .. }) | Some(Body::FPlatform { unload, .. }) => *unload = u, _ => {} } }
    #[func]
    fn set_pair(&mut self, id: i64, o: i64) { for (a, b) in [(id, o), (o, id)] { if let Some(Ent { body: Body::Drone { pair, .. }, .. }) = self.s.em(a as u32) { *pair = b as u32; } } }
    #[func]
    fn flush(&mut self, id: i64) { self.s.flush(id as u32); }
    #[func]
    fn flag(&mut self, k: GString, v: f32) { let f = &mut self.s.flags; match k.to_string().as_str() { "groove" => f.groove_rate = v, "cad" => f.cad_max = v, "overtone" => f.overtone = v, "depot" => f.depot_cap = v, "free" => f.power_free = v > 0.5, _ => {} } }
    #[func]
    fn take_points(&mut self) -> f64 { let mut t = 0.0; for e in self.s.ents.iter_mut().flatten() { if let Body::Sink { points } = &mut e.body { t += *points; *points = 0.0; } } t }
    #[func]
    fn take_overtones(&mut self) -> f64 { let mut t = 0.0; for e in self.s.ents.iter_mut().flatten() { if let Body::Conductor { overtones, .. } = &mut e.body { t += *overtones; *overtones = 0.0; } } t }
    #[func]
    fn depot(&self) -> VarArray { slots_arr(&self.s.c, &self.s.depot) }
    #[func]
    fn depot_take(&mut self, item: GString, n: i64) -> i64 { let i = self.ii(&item); let Some(s) = self.s.depot.iter_mut().find(|s| s.item as i32 == i) else { return 0 }; let k = s.n.min(n as u32); s.n -= k; k as i64 }
    #[func]
    fn port(&self, id: i64, p: i64) -> PackedVector3Array { self.s.port_world(id as u32, p as usize).map_or(PackedVector3Array::new(), |(a, b)| PackedVector3Array::from([v3(a), v3(b)].as_slice())) }
    /// -1 no such port, 0 free, otherwise the belt or pipe on it
    #[func]
    fn port_used(&self, id: i64, p: i64) -> i64 {
        for e in self.s.ents.iter().flatten() { if let Some(q) = &e.path { if (q.src == id as u32 && q.sp as i64 == p) || (q.dst == id as u32 && q.dp as i64 == p) { return e.id as i64; } } }
        0
    }
    #[func]
    fn pole_ends(&self, id: i64) -> Vector2i { let (mut i, mut o) = (0, 0); for e in self.s.ents.iter().flatten() { if let Some(q) = &e.path { if q.dst == id as u32 { i += 1; } if q.src == id as u32 { o += 1; } } } Vector2i::new(i, o) }
    #[func]
    fn all(&self) -> VarArray {
        self.s.ents.iter().flatten().map(|e| {
            let mut d = VarDictionary::new();
            d.set("id", e.id as i64);
            d.set("b", self.s.c.build_ids[e.b as usize].as_str());
            d.set("pos", v3(e.pos));
            d.set("yaw", e.yaw);
            d.set("node", e.node);
            d.set("tag", e.tag.as_str());
            if let Some(p) = &e.path { d.set("pts", &pv(&p.pts)); d.set("src", p.src as i64); d.set("dst", p.dst as i64); }
            d.to_variant()
        }).collect()
    }
    /// 0 idle 1 work 2 starved 3 blocked 4 no power 5 no recipe, groove*consonance, progress, power satisfaction
    #[func]
    fn state(&self, id: i64) -> Vector4 {
        let Some(e) = self.s.e(id as u32) else { return Vector4::ZERO };
        let sat = self.s.pnets.get(e.net as usize).map_or(0.0, |p| p.sat);
        match self.s.work(id as u32) { Some(w) => Vector4::new(w.st as u8 as f32, w.groove * w.cons, w.prog, sat), None => Vector4::new(if sat > 0.05 { 1.0 } else { 4.0 }, 0.0, 0.0, sat) }
    }
    #[func]
    fn info(&self, id: i64) -> VarDictionary {
        let mut d = VarDictionary::new();
        let Some(e) = self.s.e(id as u32) else { return d };
        let c = &self.s.c;
        let nm = |i: u16| GString::from(c.item_ids[i as usize].as_str());
        let fl = |i: i32| if i >= 0 { nm(i as u16) } else { GString::new() };
        d.set("id", id);
        d.set("b", c.build_ids[e.b as usize].as_str());
        d.set("tag", e.tag.as_str());
        d.set("node", e.node);
        d.set("pos", v3(e.pos));
        if let Some(p) = self.s.pnets.get(e.net.max(0) as usize) { d.set("sat", p.sat); d.set("supply", p.supply); d.set("demand", p.demand); d.set("cap", p.cap); d.set("charge", p.charge); d.set("charge_cap", p.charge_cap); }
        if let Some(w) = self.s.work(e.id) {
            d.set("tempo", w.tempo); d.set("prog", w.prog); d.set("st", w.st as u8 as i64); d.set("groove", w.groove); d.set("cons", w.cons); d.set("eff", w.eff); d.set("made", w.made); d.set("off", w.off);
            d.set("links", &self.s.links_of(e.id).iter().map(|l| varray![*l as i64, self.s.work(*l).map_or(0.0, |w| w.tempo), &GString::from(c.build_ids[self.s.e(*l).unwrap().b as usize].as_str())].to_variant()).collect::<VarArray>());
            d.set("speed", w.tempo / BASE_TEMPO * w.bonus(self.s.flags.cad_max)); d.set("load", w.load());
        }
        match &e.body {
            Body::Machine { recipe, inb, outb, .. } => {
                d.set("recipe", if *recipe >= 0 { c.recipes[*recipe as usize].id.as_str() } else { "" });
                if *recipe >= 0 { let r = &c.recipes[*recipe as usize]; let f = |l: &[(u16, f32)], b: &[f32]| -> VarArray { l.iter().zip(b).map(|(q, h)| varray![&nm(q.0), *h, q.1].to_variant()).collect() }; d.set("inp", &f(&r.inp, inb)); d.set("out", &f(&r.out, outb)); d.set("time", r.time); }
            }
            Body::Miner { item, rate, buf, .. } => { d.set("item", &nm(*item)); d.set("rate", *rate); d.set("buf", *buf); }
            Body::Gen { fuel, burn, water, waste, load, .. } => { d.set("fuel", &slots_arr(c, fuel)); d.set("burn", *burn); d.set("water", *water); d.set("waste", *waste as i64); d.set("gen_load", *load); }
            Body::Store { slots, cap } => { d.set("slots", &slots_arr(c, &slots.iter().copied().filter(|s| s.n > 0).collect::<Vec<_>>())); d.set("cap", *cap as i64); }
            Body::Platform { slots, cap, unload } => { d.set("slots", &slots_arr(c, &slots.iter().copied().filter(|s| s.n > 0).collect::<Vec<_>>())); d.set("cap", *cap as i64); d.set("unload", *unload); }
            Body::FPlatform { amt, item, unload } => { d.set("amt", *amt); d.set("item", &fl(*item)); d.set("unload", *unload); }
            Body::Splitter { filt, .. } => d.set("filt", &filt.iter().map(|f| match f { -1 => GString::from("any"), -2 => "none".into(), -3 => "rest".into(), -4 => "overflow".into(), i => nm(*i as u16) }.to_variant()).collect::<VarArray>()),
            Body::Belt { items, rate } => { d.set("rate", *rate); d.set("count", items.len() as i64); if let Some(i) = items.front() { d.set("item", &nm(i.0)); } }
            Body::Switch { on } => d.set("on", *on),
            Body::Conductor { score, .. } => d.set("score", *score),
            Body::Station { name } => d.set("name", name.as_str()),
            Body::Drone { inn, out, pair, t, phase, cargo } => { d.set("inn", &slots_arr(c, &inn.iter().copied().filter(|s| s.n > 0).collect::<Vec<_>>())); d.set("out", &slots_arr(c, &out.iter().copied().filter(|s| s.n > 0).collect::<Vec<_>>())); d.set("pair", *pair as i64); d.set("t", *t); d.set("phase", *phase as i64); d.set("cargo", cargo.len() as i64); }
            _ => {}
        }
        if let Some(f) = e.fnet.first() { if *f >= 0 && matches!(e.body, Body::Pipe { .. } | Body::Tank { .. } | Body::Junction { .. }) { let n = &self.s.fnets[*f as usize]; d.set("fluid", &fl(n.item)); d.set("vol", n.vol); d.set("vcap", n.cap); } }
        d
    }
    #[func]
    fn rates(&self) -> VarArray { self.s.rates().iter().map(|(i, p, c)| varray![&GString::from(self.s.c.item_ids[*i as usize].as_str()), *p, *c].to_variant()).collect() }
    #[func]
    fn made(&self, item: GString) -> f64 { let i = self.ii(&item); if i < 0 { 0.0 } else { self.s.produced[i as usize] } }
    #[func]
    fn power(&self) -> VarArray { self.s.pnets.iter().filter(|p| p.cap + p.demand + p.charge_cap > 0.1).map(|p| varray![p.supply, p.demand, p.cap, p.sat, p.charge, p.charge_cap].to_variant()).collect() }
    /// Machines near `at` that are in cadence, loudest first: [id, building, strength, position, tempo]
    #[func]
    fn performers(&self, at: Vector3, r: f32, max: i64) -> VarArray {
        let p = a3(at);
        let mut v: Vec<(f32, u32, f32)> = self.s.ents.iter().flatten().filter_map(|e| { let w = self.s.work(e.id)?; let d = dist(e.pos, p); if d < r && w.st == St::Work { Some((d, e.id, w.groove * w.cons)) } else { None } }).collect();
        v.sort_by(|a, b| a.0.total_cmp(&b.0));
        v.iter().take(max as usize).map(|(_, id, g)| { let e = self.s.e(*id).unwrap(); varray![*id as i64, &GString::from(self.s.c.build_ids[e.b as usize].as_str()), *g, v3(e.pos), self.s.work(*id).unwrap().tempo].to_variant() }).collect()
    }
    /// x: machines working, y: machines total, z: mean cadence
    #[func]
    fn pulse(&self) -> Vector3 { let (mut a, mut n, mut g) = (0.0, 0.0, 0.0); for e in self.s.ents.iter().flatten() { if let Some(w) = self.s.work(e.id) { n += 1.0; if w.st == St::Work { a += 1.0; } g += w.groove * w.cons; } } Vector3::new(a, n, if n > 0.0 { g / n } else { 0.0 }) }

    // ---- item drawing
    #[func]
    fn set_item_meshes(&mut self, rids: Array<Rid>) { self.mm = rids.iter_shared().collect(); self.cap = vec![0; self.mm.len()]; self.bufs = vec![vec![]; self.mm.len()]; }
    #[func]
    fn draw_items(&mut self, cam: Vector3, radius: f32) {
        let c = a3(cam);
        for b in &mut self.bufs { b.clear(); }
        let lift = 0.02;
        for e in self.s.ents.iter().flatten() {
            let (Body::Belt { items, .. }, Some(p)) = (&e.body, &e.path) else { continue };
            if items.is_empty() { continue; }
            let mid = p.pts[p.pts.len() / 2];
            if dist(mid, c) > radius + p.len() * 0.5 { continue; }
            for (it, s) in items {
                let (q, d) = p.at(*s);
                let l = (d[0] * d[0] + d[2] * d[2]).sqrt();
                let (f, k) = if l < 0.05 { ([0.0, 0.0, 1.0], 1.0) } else { ([d[0], d[1], d[2]], l) };
                let r = [-f[2] / k, 0.0, f[0] / k];
                let u = if l < 0.05 { [0.0, 1.0, 0.0] } else { [r[1] * f[2] - r[2] * f[1], r[2] * f[0] - r[0] * f[2], r[0] * f[1] - r[1] * f[0]] };
                let z = self.item_scale;
                self.bufs[*it as usize].extend([r[0] * z, u[0] * z, f[0] * z, q[0] + u[0] * lift, r[1] * z, u[1] * z, f[1] * z, q[1] + u[1] * lift, r[2] * z, u[2] * z, f[2] * z, q[2] + u[2] * lift]);
            }
        }
        let mut rs = RenderingServer::singleton();
        for i in 0..self.mm.len() {
            let n = (self.bufs[i].len() / 12) as i32;
            if n == 0 { if self.cap[i] > 0 { rs.multimesh_set_visible_instances(self.mm[i], 0); } continue; }
            if n > self.cap[i] { self.cap[i] = (n * 2).max(64); rs.multimesh_allocate_data(self.mm[i], self.cap[i], rendering_server::MultimeshTransformFormat::TRANSFORM_3D); }
            self.bufs[i].resize(self.cap[i] as usize * 12, 0.0);
            rs.multimesh_set_buffer(self.mm[i], &PackedFloat32Array::from(self.bufs[i].as_slice()));
            rs.multimesh_set_visible_instances(self.mm[i], n);
        }
    }

    // ---- rail
    #[func]
    fn add_train(&mut self, rail: i64, name: GString) -> i64 { self.s.add_train(rail as u32, name.to_string()) as i64 }
    #[func]
    fn remove_train(&mut self, id: i64) { self.s.trains.retain(|t| t.id as i64 != id); }
    #[func]
    fn train_car(&mut self, id: i64, fluid: bool) { if let Some(t) = self.s.trains.iter_mut().find(|t| t.id as i64 == id) { if t.cars.len() < 8 { t.cars.push(Car { fluid, slots: vec![Slot::default(); 32], amt: 0.0, item: -1 }); } } }
    #[func]
    fn train_set(&mut self, id: i64, name: GString, sched: PackedInt32Array, auto: bool) { if let Some(t) = self.s.trains.iter_mut().find(|t| t.id as i64 == id) { t.name = name.to_string(); t.sched = sched.as_slice().iter().map(|v| *v as u32).collect(); t.auto = auto; t.stop = 0.0; } }
    #[func]
    fn trains(&self) -> VarArray {
        self.s.trains.iter().map(|t| {
            let mut d = VarDictionary::new();
            d.set("id", t.id as i64); d.set("name", t.name.as_str()); d.set("auto", t.auto); d.set("v", t.v); d.set("cur", t.cur as i64); d.set("lost", t.lost); d.set("wait", t.wait);
            d.set("sched", &t.sched.iter().map(|s| *s as i32).collect::<PackedInt32Array>());
            let mut p = PackedVector3Array::new();
            for i in 0..=t.cars.len() { if let Some((a, b)) = self.s.train_pose(t, i) { p.push(v3(a)); p.push(v3(b)); } }
            d.set("pose", &p);
            d.set("cars", &t.cars.iter().map(|c| varray![c.fluid, if c.fluid { c.amt } else { c.slots.iter().filter(|s| s.n > 0).count() as f32 }].to_variant()).collect::<VarArray>());
            d.to_variant()
        }).collect()
    }
    #[func]
    fn stations(&self) -> VarArray { self.s.ents.iter().flatten().filter_map(|e| if let Body::Station { name } = &e.body { Some(varray![e.id as i64, &GString::from(name.as_str()), v3(e.pos)].to_variant()) } else { None }).collect() }
    #[func]
    fn save(&mut self) -> GString { GString::from(self.s.save().as_str()) }
    #[func]
    fn load(&mut self, s: GString) -> bool { match self.s.load(&s.to_string()) { Ok(()) => true, Err(e) => { godot_error!("save: {e}"); false } } }

    // ---- geometry helpers
    #[func]
    fn curve(a: Vector3, na: Vector3, b: Vector3, nb: Vector3, tight: f32, step: f32) -> PackedVector3Array { pv(&km::curve(a3(a), a3(na), a3(b), a3(nb), tight, step)) }
    #[func]
    fn extrude(kind: GString, pts: PackedVector3Array) -> VarArray { let p: Vec<A3> = pts.as_slice().iter().map(|v| a3(*v)).collect(); km::logistic(&kind.to_string(), &p).iter().map(|g| arrays(g).to_variant()).collect() }
}
