//! The factory. Belts, machines, fluids, power, cadence, rail and drones.
use serde::{Deserialize, Serialize};
use std::collections::{HashMap, VecDeque};

pub const GAP: f32 = 1.4;
pub const BASE_TEMPO: f32 = 120.0;

// ---------------------------------------------------------------- content
#[derive(Deserialize, Clone)]
pub struct ItemDef { pub name: String, #[serde(default)] pub stack: u32, pub fluid: bool, #[serde(default)] pub sink: u32 }
#[derive(Deserialize, Clone)]
pub struct RecipeDef { pub machine: String, pub time: f32, pub inp: Vec<(String, f32)>, pub out: Vec<(String, f32)> }
#[derive(Deserialize, Clone)]
pub struct PortDef { pub k: String, pub d: String, pub p: [f32; 3], pub n: [f32; 3] }
#[derive(Deserialize, Clone)]
pub struct BuildDef { pub kind: String, pub size: [f32; 3], pub power: f32, pub param: f32, pub ports: Vec<PortDef> }
#[derive(Deserialize)]
struct RawContent {
    items: serde_json::Map<String, serde_json::Value>, recipes: serde_json::Map<String, serde_json::Value>, buildings: serde_json::Map<String, serde_json::Value>,
    fuel: HashMap<String, f32>, fluid_fuel: HashMap<String, f32>,
}
#[derive(Clone)]
pub struct Recipe { pub id: String, pub machine: usize, pub time: f32, pub inp: Vec<(u16, f32)>, pub out: Vec<(u16, f32)> }
#[derive(Default)]
pub struct Content {
    pub item_ids: Vec<String>, pub items: Vec<ItemDef>, pub item_ix: HashMap<String, u16>,
    pub recipes: Vec<Recipe>, pub recipe_ix: HashMap<String, usize>,
    pub build_ids: Vec<String>, pub builds: Vec<BuildDef>, pub build_ix: HashMap<String, usize>,
    pub fuel: Vec<f32>,
}
impl Content {
    pub fn parse(s: &str) -> Content {
        let r: RawContent = serde_json::from_str(s).expect("content.json");
        let mut c = Content::default();
        for (k, v) in r.items { c.item_ix.insert(k.clone(), c.items.len() as u16); c.item_ids.push(k); c.items.push(serde_json::from_value(v).unwrap()); }
        for (k, v) in r.buildings { c.build_ix.insert(k.clone(), c.builds.len()); c.build_ids.push(k); c.builds.push(serde_json::from_value(v).unwrap()); }
        for (k, v) in r.recipes {
            let d: RecipeDef = serde_json::from_value(v).unwrap();
            let m = |l: &Vec<(String, f32)>| l.iter().map(|(a, n)| (c.item_ix[a], *n)).collect();
            let rr = Recipe { id: k.clone(), machine: *c.build_ix.get(&d.machine).unwrap_or(&usize::MAX), time: d.time, inp: m(&d.inp), out: m(&d.out) };
            c.recipe_ix.insert(k, c.recipes.len());
            c.recipes.push(rr);
        }
        c.fuel = vec![0.0; c.items.len()];
        for (k, v) in r.fuel.iter().chain(r.fluid_fuel.iter()) { c.fuel[c.item_ix[k] as usize] = *v; }
        c
    }
}

// ---------------------------------------------------------------- entities
#[derive(Clone, Copy, PartialEq, Eq, Debug, Serialize, Deserialize)]
#[repr(u8)]
pub enum St { Idle = 0, Work = 1, Starved = 2, Blocked = 3, NoPower = 4, NoRecipe = 5 }

#[derive(Clone, Copy, Debug, Default, Serialize, Deserialize, PartialEq)]
pub struct Slot { pub item: u16, pub n: u32 }

#[derive(Clone, Serialize, Deserialize, Debug)]
pub struct Work { pub tempo: f32, pub prog: f32, pub st: St, pub groove: f32, pub cons: f32, pub eff: f32, pub made: f64, #[serde(default)] pub off: bool }
impl Default for Work { fn default() -> Self { Work { tempo: BASE_TEMPO, prog: 0.0, st: St::Idle, groove: 0.0, cons: 0.0, eff: 0.0, made: 0.0, off: false } } }
impl Work {
    pub fn bonus(&self, max: f32) -> f32 { 1.0 + max * self.groove * self.cons }
    pub fn load(&self) -> f32 { (self.tempo / BASE_TEMPO).powf(1.6) * (1.0 - 0.25 * self.groove * self.cons) }
}

#[derive(Clone, Serialize, Deserialize, Debug)]
pub enum Body {
    Machine { recipe: i32, inb: Vec<f32>, outb: Vec<f32>, w: Work },
    Miner { item: u16, rate: f32, buf: f32, w: Work },
    Gen { fuel: Vec<Slot>, burn: f32, water: f32, waste: u32, load: f32, w: Work },
    Store { slots: Vec<Slot>, cap: u32 },
    Splitter { rr: u8, filt: [i32; 3] },
    Merger { last: i8, want: u8 },
    Relay,
    Belt { items: VecDeque<(u16, f32)>, rate: f32 },
    Pipe { amt: f32, item: i32 },
    Tank { amt: f32, item: i32 },
    Junction { amt: f32, item: i32 },
    Pole,
    Switch { on: bool },
    Battery { charge: f32 },
    Sink { points: f64 },
    Conductor { overtones: f64, score: f32 },
    Rail,
    Station { name: String },
    Platform { slots: Vec<Slot>, cap: u32, unload: bool },
    FPlatform { amt: f32, item: i32, unload: bool },
    Drone { inn: Vec<Slot>, out: Vec<Slot>, pair: u32, cargo: Vec<Slot>, t: f32, phase: u8 },
    Passive { w: Work },
}

#[derive(Clone, Serialize, Deserialize, Debug, Default)]
pub struct Path { pub src: u32, pub sp: u8, pub dst: u32, pub dp: u8, pub pts: Vec<[f32; 3]>, #[serde(skip)] pub cum: Vec<f32> }
impl Path {
    pub fn fix(&mut self) {
        self.cum = vec![0.0; self.pts.len()];
        for i in 1..self.pts.len() { self.cum[i] = self.cum[i - 1] + dist(self.pts[i - 1], self.pts[i]); }
    }
    pub fn len(&self) -> f32 { *self.cum.last().unwrap_or(&0.0) }
    pub fn at(&self, s: f32) -> ([f32; 3], [f32; 3]) {
        let n = self.pts.len();
        if n < 2 { return ([0.0; 3], [0.0, 0.0, 1.0]); }
        let s = s.clamp(0.0, self.len());
        let i = match self.cum.binary_search_by(|c| c.partial_cmp(&s).unwrap()) { Ok(i) => i.min(n - 2), Err(i) => i.max(1).min(n - 1) - 1 };
        let l = (self.cum[i + 1] - self.cum[i]).max(1e-5);
        let t = (s - self.cum[i]) / l;
        let (a, b) = (self.pts[i], self.pts[i + 1]);
        let d = [(b[0] - a[0]) / l, (b[1] - a[1]) / l, (b[2] - a[2]) / l];
        ([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t], d)
    }
}

#[derive(Clone, Serialize, Deserialize, Debug)]
pub struct Ent {
    pub id: u32, pub b: u16, pub pos: [f32; 3], pub yaw: f32, #[serde(default)] pub node: i32, #[serde(default)] pub tag: String,
    pub body: Body, #[serde(default)] pub path: Option<Path>,
    #[serde(skip)] pub conn: Vec<u32>, #[serde(skip)] pub net: i32, #[serde(skip)] pub fnet: Vec<i32>,
}

#[derive(Clone, Default, Debug)]
pub struct PowerNet { pub supply: f32, pub demand: f32, pub sat: f32, pub cap: f32, pub charge: f32, pub charge_cap: f32 }
#[derive(Clone, Default, Debug)]
pub struct FluidNet { pub item: i32, pub vol: f32, pub cap: f32, pub rate: f32 }

#[derive(Clone, Serialize, Deserialize, Debug, Default)]
pub struct Car { pub fluid: bool, pub slots: Vec<Slot>, pub amt: f32, pub item: i32 }
#[derive(Clone, Serialize, Deserialize, Debug, Default)]
pub struct Train {
    pub id: u32, pub name: String, pub cars: Vec<Car>, pub sched: Vec<u32>, pub cur: usize, pub auto: bool,
    /// route as (rail id, forward?) with the head at `s` along the whole route
    pub route: Vec<(u32, bool)>, pub s: f32, pub v: f32, pub wait: f32, pub stop: f32, #[serde(default)] pub lost: bool, #[serde(default)] pub rev: bool,
}

#[derive(Serialize, Deserialize)]
struct SaveFile { items: Vec<String>, recipes: Vec<String>, builds: Vec<String>, ents: Vec<Ent>, lines: Vec<(u32, u32)>, trains: Vec<Train>, next: u32, time: f64, #[serde(default)] flags: Flags, #[serde(default)] depot: Vec<Slot> }
#[derive(Serialize, Deserialize, Clone)]
#[serde(default)]
pub struct Flags { pub groove_rate: f32, pub cad_max: f32, pub overtone: f32, pub depot_cap: f32, pub power_free: bool }
impl Default for Flags { fn default() -> Self { Flags { groove_rate: 1.0, cad_max: 0.25, overtone: 1.0, depot_cap: 1.0, power_free: false } } }

#[derive(Default)]
pub struct Sim {
    pub c: Content, pub ents: Vec<Option<Ent>>, pub lines: Vec<(u32, u32)>, pub trains: Vec<Train>, pub time: f64, pub flags: Flags,
    pub pnets: Vec<PowerNet>, pub fnets: Vec<FluidNet>, pub depot: Vec<Slot>,
    pub produced: Vec<f64>, pub consumed: Vec<f64>, pub hist: VecDeque<(Vec<f64>, Vec<f64>)>, hist_t: f32,
    belts: Vec<u32>, active: Vec<u32>, links: HashMap<u32, Vec<u32>>, dirty: bool, slow: f32, next: u32,
    rails: HashMap<(i32, i32, i32), Vec<(u32, bool)>>,
}

pub fn dist(a: [f32; 3], b: [f32; 3]) -> f32 { ((a[0] - b[0]).powi(2) + (a[1] - b[1]).powi(2) + (a[2] - b[2]).powi(2)).sqrt() }
fn slots_add(slots: &mut [Slot], cap_items: &Content, item: u16, mut n: u32) -> u32 {
    let st = cap_items.items[item as usize].stack.max(1);
    let n0 = n;
    for s in slots.iter_mut() { if n > 0 && s.n > 0 && s.item == item && s.n < st { let k = (st - s.n).min(n); s.n += k; n -= k; } }
    for s in slots.iter_mut() { if n > 0 && s.n == 0 { let k = st.min(n); *s = Slot { item, n: k }; n -= k; } }
    n0 - n
}
fn slots_take(slots: &mut [Slot], item: u16, mut n: u32) -> u32 {
    let n0 = n;
    for s in slots.iter_mut().rev() { if n > 0 && s.n > 0 && s.item == item { let k = s.n.min(n); s.n -= k; n -= k; } }
    n0 - n
}
/// How sweet two tempos sound together, 0..1
pub fn consonance(a: f32, b: f32) -> f32 {
    if a <= 0.0 || b <= 0.0 { return 0.0; }
    let r = if a > b { a / b } else { b / a };
    for (t, s) in [(1.0, 1.0), (2.0, 1.0), (1.5, 0.9), (4.0 / 3.0, 0.85), (3.0, 0.8), (4.0, 0.8), (1.25, 0.7), (5.0 / 3.0, 0.7)] { if (r - t as f32).abs() < 0.012 { return s; } }
    0.0
}

impl Sim {
    pub fn new(content: &str) -> Sim {
        let c = Content::parse(content);
        let n = c.items.len();
        Sim { c, ents: vec![None], next: 1, produced: vec![0.0; n], consumed: vec![0.0; n], dirty: true, ..Default::default() }
    }
    pub fn e(&self, id: u32) -> Option<&Ent> { self.ents.get(id as usize)?.as_ref() }
    pub fn em(&mut self, id: u32) -> Option<&mut Ent> { self.ents.get_mut(id as usize)?.as_mut() }
    pub fn def(&self, e: &Ent) -> &BuildDef { &self.c.builds[e.b as usize] }

    pub fn port_world(&self, id: u32, p: usize) -> Option<([f32; 3], [f32; 3])> {
        let e = self.e(id)?;
        let pd = self.def(e).ports.get(p)?;
        let (s, c) = e.yaw.sin_cos();
        let r = |v: [f32; 3]| [v[0] * c + v[2] * s, v[1], -v[0] * s + v[2] * c];
        let q = r(pd.p);
        Some(([e.pos[0] + q[0], e.pos[1] + q[1], e.pos[2] + q[2]], r(pd.n)))
    }

    fn make_body(&self, b: usize, item: i32, rate: f32) -> Body {
        let d = &self.c.builds[b];
        let w = Work::default();
        match d.kind.as_str() {
            "machine" => Body::Machine { recipe: -1, inb: vec![], outb: vec![], w },
            "miner" | "pump" | "well" => Body::Miner { item: item.max(0) as u16, rate: d.param * rate, buf: 0.0, w },
            "gen" => Body::Gen { fuel: vec![Slot::default(); 1], burn: 0.0, water: 0.0, waste: 0, load: 0.0, w },
            "container" => Body::Store { slots: vec![Slot::default(); d.param as usize], cap: d.param as u32 },
            "splitter" | "smart" => Body::Splitter { rr: 0, filt: [-1; 3] },
            "merger" => Body::Merger { last: -1, want: 0 },
            "relay" => Body::Relay,
            "belt" | "lift" => Body::Belt { items: VecDeque::new(), rate: d.param },
            "pipe" => Body::Pipe { amt: 0.0, item: -1 },
            "tank" => Body::Tank { amt: 0.0, item: -1 },
            "pjunction" => Body::Junction { amt: 0.0, item: -1 },
            "pole" => Body::Pole,
            "switch" => Body::Switch { on: true },
            "battery" => Body::Battery { charge: 0.0 },
            "sink" => Body::Sink { points: 0.0 },
            "conductor" => Body::Conductor { overtones: 0.0, score: 0.0 },
            "rail" | "slip" => Body::Rail,
            "station" => Body::Station { name: String::new() },
            "platform" => Body::Platform { slots: vec![Slot::default(); d.param as usize], cap: d.param as u32, unload: false },
            "fplatform" => Body::FPlatform { amt: 0.0, item: -1, unload: false },
            "drone" => Body::Drone { inn: vec![Slot::default(); 18], out: vec![Slot::default(); 18], pair: 0, cargo: vec![], t: 0.0, phase: 0 },
            _ => Body::Passive { w },
        }
    }
    fn push(&mut self, mut e: Ent) -> u32 {
        let id = self.next;
        self.next += 1;
        e.id = id;
        if self.ents.len() <= id as usize { self.ents.resize_with(id as usize + 64, || None); }
        self.ents[id as usize] = Some(e);
        self.dirty = true;
        id
    }
    /// item/rate only matter for extractors
    pub fn add(&mut self, b: usize, pos: [f32; 3], yaw: f32, node: i32, item: i32, rate: f32) -> u32 {
        let body = self.make_body(b, item, rate);
        let id = self.push(Ent { id: 0, b: b as u16, pos, yaw, node, tag: String::new(), body, path: None, conn: vec![], net: -1, fnet: vec![] });
        // adopt dangling belts and pipes that already end at one of our ports
        let ports: Vec<_> = (0..self.c.builds[b].ports.len()).filter_map(|p| self.port_world(id, p).map(|w| (p as u8, w.0))).collect();
        for i in 0..self.ents.len() {
            let Some(e) = self.ents[i].as_mut() else { continue };
            let Some(pa) = e.path.as_mut() else { continue };
            for (p, w) in &ports {
                if pa.src == 0 && dist(pa.pts[0], *w) < 0.6 { pa.src = id; pa.sp = *p; }
                if pa.dst == 0 && dist(*pa.pts.last().unwrap(), *w) < 0.6 { pa.dst = id; pa.dp = *p; }
            }
        }
        id
    }
    pub fn add_path(&mut self, b: usize, src: u32, sp: u8, dst: u32, dp: u8, pts: Vec<[f32; 3]>) -> u32 {
        let body = self.make_body(b, -1, 1.0);
        let mut p = Path { src, sp, dst, dp, pts, cum: vec![] };
        p.fix();
        let pos = p.pts[0];
        self.push(Ent { id: 0, b: b as u16, pos, yaw: 0.0, node: -1, tag: String::new(), body, path: Some(p), conn: vec![], net: -1, fnet: vec![] })
    }
    pub fn remove(&mut self, id: u32) {
        if self.e(id).is_none() { return; }
        self.settle_fluids();
        self.ents[id as usize] = None;
        for e in self.ents.iter_mut().flatten() {
            if let Some(p) = e.path.as_mut() { if p.src == id { p.src = 0; } if p.dst == id { p.dst = 0; } }
            if let Body::Drone { pair, .. } = &mut e.body { if *pair == id { *pair = 0; } }
        }
        self.lines.retain(|l| l.0 != id && l.1 != id);
        for t in &mut self.trains { t.sched.retain(|s| *s != id); if t.route.iter().any(|r| r.0 == id) { t.route.clear(); t.v = 0.0; t.lost = true; } }
        self.dirty = true;
    }
    pub fn line(&mut self, a: u32, b: u32) -> bool {
        if a == b || self.e(a).is_none() || self.e(b).is_none() || self.lines.iter().any(|l| *l == (a, b) || *l == (b, a)) { return false; }
        self.lines.push((a, b));
        self.dirty = true;
        true
    }
    pub fn unline(&mut self, a: u32, b: u32) { self.lines.retain(|l| *l != (a, b) && *l != (b, a)); self.dirty = true; }
    pub fn line_count(&self, a: u32) -> usize { self.lines.iter().filter(|l| l.0 == a || l.1 == a).count() }

    // ------------------------------------------------------------ topology
    fn settle_fluids(&mut self) {
        for e in self.ents.iter_mut().flatten() {
            let cap = pipe_cap(&self.c.builds[e.b as usize], e);
            let Some(&f) = e.fnet.first() else { continue };
            if f < 0 { continue; }
            let n = &self.fnets[f as usize];
            if let Body::Pipe { amt, item } | Body::Tank { amt, item } | Body::Junction { amt, item } = &mut e.body {
                *amt = if n.cap > 0.0 { n.vol * cap / n.cap } else { 0.0 };
                *item = if n.vol > 0.01 { n.item } else { -1 };
            }
        }
    }
    pub fn rebuild(&mut self) {
        self.settle_fluids();
        self.dirty = false;
        self.belts.clear();
        self.active.clear();
        let n = self.ents.len();
        let mut conns: Vec<Vec<u32>> = (0..n).map(|i| self.ents[i].as_ref().map(|e| vec![0; self.c.builds[e.b as usize].ports.len().max(2)]).unwrap_or_default()).collect();
        // power and fluid sets share one union-find helper
        let mut pw: Vec<usize> = (0..n).collect();
        let mut fl: Vec<usize> = (0..n).collect();
        fn find(u: &mut [usize], mut i: usize) -> usize { while u[i] != i { u[i] = u[u[i]]; i = u[i]; } i }
        for (a, b) in &self.lines {
            let blocked = |i: u32| matches!(self.e(i).map(|e| &e.body), Some(Body::Switch { on: false }));
            if blocked(*a) || blocked(*b) { continue; }
            let (x, y) = (find(&mut pw, *a as usize), find(&mut pw, *b as usize));
            pw[x] = y;
        }
        let holds = |e: &Ent| matches!(e.body, Body::Pipe { .. } | Body::Tank { .. } | Body::Junction { .. });
        for i in 0..n {
            let Some(e) = &self.ents[i] else { continue };
            if let Some(p) = &e.path {
                let is_belt = matches!(e.body, Body::Belt { .. });
                let is_pipe = matches!(e.body, Body::Pipe { .. });
                if is_belt { self.belts.push(e.id); }
                for (t, tp, out) in [(p.src, p.sp, true), (p.dst, p.dp, false)] {
                    if t == 0 || self.e(t).is_none() { continue; }
                    if is_belt {
                        let relay = matches!(self.e(t).unwrap().body, Body::Relay);
                        let slot = if relay { if out { 1 } else { 0 } } else { tp as usize };
                        if let Some(s) = conns[t as usize].get_mut(slot) { *s = e.id; }
                    } else if is_pipe && holds(self.e(t).unwrap()) {
                        let (x, y) = (find(&mut fl, i), find(&mut fl, t as usize));
                        fl[x] = y;
                    }
                }
            } else if !matches!(e.body, Body::Relay | Body::Pole | Body::Rail) { self.active.push(e.id); }
        }
        let (mut pmap, mut fmap) = (HashMap::new(), HashMap::new());
        let old = std::mem::take(&mut self.pnets);
        self.fnets.clear();
        for i in 0..n {
            if self.ents[i].is_none() { continue; }
            let pr = find(&mut pw, i);
            let k = pmap.len();
            let pi = *pmap.entry(pr).or_insert(k);
            let e = self.ents[i].as_mut().unwrap();
            e.net = pi as i32;
            e.conn = std::mem::take(&mut conns[i]);
            let d = &self.c.builds[e.b as usize];
            e.fnet = vec![-1; d.ports.len().max(1)];
            let cap = pipe_cap(d, e);
            if let Body::Pipe { amt, item } | Body::Tank { amt, item } | Body::Junction { amt, item } = &e.body {
                let fr = find(&mut fl, i);
                let fi = *fmap.entry(fr).or_insert_with(|| { self.fnets.push(FluidNet { item: -1, vol: 0.0, cap: 0.0, rate: f32::MAX }); self.fnets.len() - 1 });
                let f = &mut self.fnets[fi];
                f.cap += cap;
                if matches!(e.body, Body::Pipe { .. }) { f.rate = f.rate.min(d.param / 60.0); }
                if *item >= 0 && *amt > 0.0 { if f.item < 0 { f.item = *item; } if f.item == *item { f.vol += *amt; } }
                for v in &mut e.fnet { *v = fi as i32; }
            }
        }
        self.pnets = vec![PowerNet { sat: 1.0, ..Default::default() }; pmap.len()];
        for (i, p) in self.pnets.iter_mut().enumerate() { if let Some(o) = old.get(i) { p.sat = o.sat; } }
        // machine pipe ports look up the network on the far side of their pipe
        for i in 0..n {
            let Some((s, sp, d, dp, f)) = self.ents[i].as_ref().and_then(|e| if let (Body::Pipe { .. }, Some(p)) = (&e.body, &e.path) { Some((p.src, p.sp, p.dst, p.dp, e.fnet[0])) } else { None }) else { continue };
            for (t, tp) in [(s, sp), (d, dp)] {
                if let Some(e) = self.em(t) { if !holds(e) { if let Some(v) = e.fnet.get_mut(tp as usize) { *v = f; } } }
            }
        }
        self.trace_links();
        self.index_rails();
    }
    /// Which machines feed which, seen through belts, poles, splitters and mergers.
    fn trace_links(&mut self) {
        self.links.clear();
        let ids: Vec<u32> = self.active.iter().copied().filter(|i| self.work(*i).is_some()).collect();
        for id in ids {
            let e = self.e(id).unwrap();
            let mut q: Vec<u32> = self.def(e).ports.iter().enumerate().filter(|(_, p)| p.k == "belt" && p.d == "out").filter_map(|(i, _)| e.conn.get(i).copied()).filter(|b| *b != 0).collect();
            let mut seen = std::collections::HashSet::new();
            while let Some(b) = q.pop() {
                if !seen.insert(b) || seen.len() > 60 { continue; }
                let Some(t) = self.e(b).and_then(|e| e.path.as_ref()).map(|p| p.dst) else { continue };
                let Some(te) = self.e(t) else { continue };
                match te.body {
                    Body::Relay => { if let Some(n) = te.conn.get(1) { if *n != 0 { q.push(*n); } } }
                    Body::Splitter { .. } | Body::Merger { .. } | Body::Store { .. } => for (i, p) in self.def(te).ports.iter().enumerate() { if p.d == "out" && te.conn[i] != 0 { q.push(te.conn[i]); } },
                    _ => if self.work(t).is_some() && t != id { self.links.entry(id).or_default().push(t); self.links.entry(t).or_default().push(id); }
                }
            }
        }
    }
    pub fn links_of(&self, id: u32) -> &[u32] { self.links.get(&id).map(|v| v.as_slice()).unwrap_or(&[]) }
    pub fn work(&self, id: u32) -> Option<&Work> {
        match &self.e(id)?.body { Body::Machine { w, .. } | Body::Miner { w, .. } | Body::Gen { w, .. } => Some(w), _ => None }
    }
    pub fn work_mut(&mut self, id: u32) -> Option<&mut Work> {
        match &mut self.em(id)?.body { Body::Machine { w, .. } | Body::Miner { w, .. } | Body::Gen { w, .. } | Body::Passive { w } => Some(w), _ => None }
    }

    // ------------------------------------------------------------ belts
    fn belt_put(&mut self, belt: u32, item: u16, over: f32) -> bool {
        let Some(Ent { body: Body::Belt { items, .. }, .. }) = self.em(belt) else { return false };
        let p = match items.back() { Some((_, l)) => { if *l < GAP { return false; } over.min(*l - GAP) } None => over };
        items.push_back((item, p.max(0.0)));
        true
    }
    fn belt_free(&self, belt: u32) -> bool {
        matches!(self.e(belt), Some(Ent { body: Body::Belt { items, .. }, .. }) if items.back().map_or(true, |l| l.1 >= GAP))
    }
    /// Hand one item to whatever sits at the end of a belt.
    fn give(&mut self, to: u32, port: u8, item: u16, over: f32) -> bool {
        let Some(e) = self.e(to) else { return false };
        let conn = e.conn.clone();
        let c = &self.c;
        match &e.body {
            Body::Relay => { let n = conn[1]; return n != 0 && self.belt_put(n, item, over); }
            Body::Splitter { rr, filt } => {
                let (rr, filt) = (*rr as usize, *filt);
                // -1 any, -2 nothing, -3 only what nobody asked for, -4 overflow, otherwise an item
                let asked = filt.iter().any(|f| *f == item as i32);
                for pass in 0..2 {
                    for k in 0..3 {
                        let o = (rr + k) % 3;
                        let f = filt[o];
                        let ok = if pass == 0 { f == item as i32 || (f == -1) || (f == -3 && !asked) } else { f == -4 };
                        let b = conn[1 + o];
                        if ok && b != 0 && self.belt_put(b, item, over) {
                            if let Some(Ent { body: Body::Splitter { rr, .. }, .. }) = self.em(to) { *rr = ((o + 1) % 3) as u8; }
                            return true;
                        }
                    }
                }
                return false;
            }
            Body::Merger { last, want } => {
                let (last, want) = (*last, *want);
                let out = conn[3];
                let bit = 1u8 << port;
                let ready = out != 0 && self.belt_free(out);
                let polite = last == port as i8 && want & !bit != 0;
                let ok = ready && !polite && self.belt_put(out, item, over);
                if let Some(Ent { body: Body::Merger { last, want }, .. }) = self.em(to) {
                    if ok { *last = port as i8; *want &= !bit; } else if ready { *want = bit; } else { *want |= bit; }
                }
                return ok;
            }
            _ => {}
        }
        let def = &c.builds[e.b as usize];
        let fuel = c.fuel[item as usize];
        let pile = def.power < -2000.0;
        let depot = def.kind == "depot";
        let stack = c.items[item as usize].stack;
        let value = c.items[item as usize].sink;
        let recipe = if let Body::Machine { recipe, .. } = &e.body { if *recipe >= 0 { Some(c.recipes[*recipe as usize].clone()) } else { None } } else { None };
        let is_rod = c.item_ids[item as usize] == "thorium_rod";
        if depot {
            let cap = (def.param * self.flags.depot_cap) as u32;
            return match self.depot.iter_mut().find(|s| s.item == item) {
                Some(s) if s.n >= cap => false,
                Some(s) => { s.n += 1; true }
                None => { self.depot.push(Slot { item, n: 1 }); true }
            };
        }
        let sim_c = std::mem::take(&mut self.c);
        let e = self.ents[to as usize].as_mut().unwrap();
        let ok = match &mut e.body {
            Body::Machine { inb, .. } => match recipe { Some(r) => r.inp.iter().position(|(i, _)| *i == item).map_or(false, |k| {
                let cap = (r.inp[k].1 * 2.0).max(r.inp[k].1 + 4.0);
                if inb[k] + 1.0 <= cap { inb[k] += 1.0; true } else { false }
            }), None => false },
            Body::Gen { fuel: f, .. } => { if fuel <= 0.0 || pile != is_rod || (f[0].n > 0 && f[0].item != item) || f[0].n >= stack.min(40) { false } else { f[0] = Slot { item, n: f[0].n + 1 }; true } }
            Body::Store { slots, .. } | Body::Platform { slots, .. } | Body::Drone { inn: slots, .. } => slots_add(slots, &sim_c, item, 1) == 1,
            Body::Sink { points } => { *points += value as f64; true }
            _ => false,
        };
        self.c = sim_c;
        if ok && value > 0 && matches!(self.e(to).unwrap().body, Body::Sink { .. }) { self.consumed[item as usize] += 1.0; }
        ok
    }
    fn step_belts(&mut self, dt: f32) {
        for k in 0..self.belts.len() {
            let id = self.belts[k];
            let Some(e) = self.em(id) else { continue };
            let p = e.path.as_ref().unwrap();
            let (len, dst, dp) = (p.len(), p.dst, p.dp);
            let Body::Belt { items, rate } = &mut e.body else { continue };
            if items.is_empty() { continue; }
            let mv = *rate / 60.0 * GAP * dt;
            let mut q = std::mem::take(items);
            let mut lim = f32::MAX;
            for it in q.iter_mut() { it.1 = (it.1 + mv).min(lim).max(it.1.min(lim)); lim = it.1 - GAP; }
            while let Some(&(item, pos)) = q.front() {
                if pos < len { break; }
                if dst != 0 && self.give(dst, dp, item, pos - len) { q.pop_front(); } else {
                    let mut lim = len;
                    for it in q.iter_mut() { if it.1 > lim { it.1 = lim; } lim = it.1 - GAP; if lim > len { break; } }
                    break;
                }
            }
            if let Some(Ent { body: Body::Belt { items, .. }, .. }) = self.em(id) { if !items.is_empty() { q.extend(items.drain(..)); } *items = q; }
        }
    }

    // ------------------------------------------------------------ machines
    fn fluid_take(&mut self, f: i32, item: u16, want: f32, dt: f32) -> f32 {
        if f < 0 { return 0.0; }
        let n = &mut self.fnets[f as usize];
        if n.item != item as i32 { return 0.0; }
        let k = want.min(n.vol).min(n.rate.min(1e6) * dt * 1.5).max(0.0);
        n.vol -= k;
        k
    }
    fn fluid_put(&mut self, f: i32, item: u16, amt: f32, dt: f32) -> f32 {
        if f < 0 { return 0.0; }
        let n = &mut self.fnets[f as usize];
        if n.item != item as i32 { if n.vol > 0.02 { return 0.0; } n.item = item as i32; n.vol = 0.0; }
        let k = amt.min(n.cap - n.vol).min(n.rate.min(1e6) * dt * 1.5).max(0.0);
        n.vol += k;
        k
    }
    fn power_pass(&mut self, dt: f32) {
        for p in &mut self.pnets { *p = PowerNet { sat: p.sat, ..Default::default() }; }
        let mut gens = vec![];
        let mut bats = vec![];
        for &id in &self.active {
            let Some(e) = self.e(id) else { continue };
            let d = self.def(e);
            let n = e.net as usize;
            if d.power < 0.0 {
                let ready = match &e.body { Body::Gen { burn, w, water, .. } => !w.off && *burn > 0.0 && (!needs_water(d) || *water > 0.01), _ => true };
                if ready {
                    let cap = -d.power * self.work(id).map_or(1.0, |w| w.tempo / BASE_TEMPO * w.bonus(self.flags.cad_max));
                    self.pnets[n].cap += cap;
                    gens.push((id, n, cap));
                }
            } else if d.power > 0.0 {
                let use_ = match &e.body {
                    Body::Machine { w, recipe, .. } => if w.off || *recipe < 0 { 0.0 } else if w.st == St::Work { d.power * w.load() } else { d.power * 0.1 },
                    Body::Miner { w, .. } => if w.off { 0.0 } else if w.st == St::Work { d.power * w.load() } else { d.power * 0.1 },
                    _ => d.power,
                };
                self.pnets[n].demand += use_;
            } else if let Body::Battery { charge } = &e.body { let (ch, cp) = (*charge, d.param * 3600.0); self.pnets[n].charge += ch; self.pnets[n].charge_cap += cp; bats.push((id, n, cp)); }
        }
        for p in &mut self.pnets {
            let from_gen = p.demand.min(p.cap);
            let short = p.demand - from_gen;
            let bat = if short > 0.0 { (p.charge / dt).min(short) } else { 0.0 };
            let spare = if short <= 0.0 && p.charge < p.charge_cap { (p.cap - p.demand).min((p.charge_cap - p.charge) / dt) } else { 0.0 };
            p.supply = from_gen + spare;
            p.sat = if self.flags.power_free { 1.0 } else if p.demand > 0.001 { ((from_gen + bat) / p.demand).min(1.0) } else if p.cap > 0.0 || p.charge > 0.0 { 1.0 } else { 0.0 };
            let delta = (spare - bat) * dt;
            p.charge = (p.charge + delta).clamp(0.0, p.charge_cap);
        }
        for (id, n, cap) in bats { let f = { let p = &self.pnets[n]; if p.charge_cap > 0.0 { p.charge / p.charge_cap } else { 0.0 } }; if let Some(Ent { body: Body::Battery { charge }, .. }) = self.em(id) { *charge = f * cap; } }
        for (id, n, cap) in gens { let p = &self.pnets[n]; let l = if p.cap > 0.0 { p.supply / p.cap } else { 0.0 }; if let Some(Ent { body: Body::Gen { load, .. }, .. }) = self.em(id) { *load = l; let _ = cap; } }
    }
    fn step_machines(&mut self, dt: f32) {
        let water = self.c.item_ix["water"];
        for k in 0..self.active.len() {
            let id = self.active[k];
            let Some(e) = self.e(id) else { continue };
            let sat = self.pnets[e.net as usize].sat;
            let b = e.b as usize;
            let (conn, fnet) = (e.conn.clone(), e.fnet.clone());
            let mut body = std::mem::replace(&mut self.ents[id as usize].as_mut().unwrap().body, Body::Pole);
            let ports: Vec<(bool, bool)> = self.c.builds[b].ports.iter().map(|p| (p.k == "belt", p.d == "out")).collect();
            let cad = self.flags.cad_max;
            match &mut body {
                Body::Machine { recipe, inb, outb, w } => {
                    if *recipe < 0 { w.st = St::NoRecipe; } else {
                        let r = self.c.recipes[*recipe as usize].clone();
                        for (i, (it, need)) in r.inp.iter().enumerate() {
                            if self.c.items[*it as usize].fluid {
                                let want = need * 3.0 - inb[i];
                                if want > 0.0 { for (p, (belt, out)) in ports.iter().enumerate() { if !belt && !out { inb[i] += self.fluid_take(fnet[p], *it, (need * 3.0 - inb[i]).max(0.0), dt); } } }
                            }
                        }
                        let full = r.out.iter().zip(outb.iter()).any(|((_, n), have)| *have + n > (n * 3.0).max(n + 12.0));
                        let fed = r.inp.iter().zip(inb.iter()).all(|((_, n), h)| *h + 1e-3 >= *n);
                        w.st = if w.off { St::Idle } else if full { St::Blocked } else if !fed { St::Starved } else if sat < 0.02 { St::NoPower } else { St::Work };
                        if w.st == St::Work {
                            w.prog += dt / r.time * w.tempo / BASE_TEMPO * w.bonus(cad) * sat;
                            if w.prog >= 1.0 {
                                w.prog -= 1.0;
                                w.made += 1.0;
                                for (i, (it, n)) in r.inp.iter().enumerate() { inb[i] = (inb[i] - n).max(0.0); self.consumed[*it as usize] += *n as f64; }
                                for (i, (it, n)) in r.out.iter().enumerate() { outb[i] += n; self.produced[*it as usize] += *n as f64; }
                            }
                        }
                        for (i, (it, _)) in r.out.iter().enumerate() {
                            let fluid = self.c.items[*it as usize].fluid;
                            for (p, (belt, out)) in ports.iter().enumerate() {
                                if !*out || *belt == fluid { continue; }
                                if fluid { let put = self.fluid_put(fnet[p], *it, outb[i], dt); outb[i] -= put; }
                                else if outb[i] >= 1.0 && conn[p] != 0 && self.belt_put(conn[p], *it, 0.6) { outb[i] -= 1.0; }
                            }
                        }
                    }
                }
                Body::Miner { item, rate, buf, w } => {
                    let fluid = self.c.items[*item as usize].fluid;
                    let cap = if fluid { 20.0 } else { 20.0 };
                    w.st = if w.off { St::Idle } else if *buf >= cap { St::Blocked } else if sat < 0.02 { St::NoPower } else { St::Work };
                    if w.st == St::Work {
                        let g = *rate / 60.0 * dt * w.tempo / BASE_TEMPO * w.bonus(cad) * sat;
                        *buf += g;
                        w.made += g as f64;
                        w.prog = (w.prog + dt * w.tempo / 120.0) % 1.0;
                        self.produced[*item as usize] += g as f64;
                    }
                    for (p, (belt, out)) in ports.iter().enumerate() {
                        if !*out { continue; }
                        if *belt { if *buf >= 1.0 && conn[p] != 0 && self.belt_put(conn[p], *item, 0.6) { *buf -= 1.0; } } else { let k = self.fluid_put(fnet[p], *item, *buf, dt); *buf -= k; }
                    }
                }
                Body::Gen { fuel, burn, water: wat, waste, load, w } => {
                    let d = self.c.builds[b].clone();
                    let wet = needs_water(&d);
                    let wrate = if d.power < -2000.0 { 240.0 } else { 45.0 } / 60.0;
                    for (p, (belt, out)) in ports.iter().enumerate() {
                        if *belt || *out { continue; }
                        if wet { *wat += self.fluid_take(fnet[p], water, (wrate * 4.0 - *wat).max(0.0), dt); }
                        else if fnet[p] >= 0 && *burn < -d.power * 2.0 {
                            let it = self.fnets[fnet[p] as usize].item;
                            let dyn_ = d.power < -1000.0;
                            if it >= 0 && self.c.fuel[it as usize] > 0.0 && dyn_ == (self.c.item_ids[it as usize] == "cantilene") {
                                let fv = self.c.fuel[it as usize];
                                let got = self.fluid_take(fnet[p], it as u16, -d.power * 2.0 / fv, dt);
                                *burn += got * fv;
                                self.consumed[it as usize] += got as f64;
                            }
                        }
                    }
                    if *burn <= 0.0 && fuel[0].n > 0 && *waste < 20 {
                        *burn += self.c.fuel[fuel[0].item as usize];
                        self.consumed[fuel[0].item as usize] += 1.0;
                        if d.power < -2000.0 { *waste += 1; }
                        fuel[0].n -= 1;
                    }
                    let run = *burn > 0.0 && (!wet || *wat > 0.01) && !w.off;
                    w.st = if w.off { St::Idle } else if run { St::Work } else { St::Starved };
                    if run {
                        let use_ = -d.power * *load * dt * w.tempo / BASE_TEMPO;
                        *burn = (*burn - use_).max(0.0);
                        if wet { *wat = (*wat - wrate * *load * dt * w.tempo / BASE_TEMPO).max(0.0); }
                        w.prog = (w.prog + dt) % 1.0;
                    }
                    if *waste > 0 { for (p, (belt, out)) in ports.iter().enumerate() { if *belt && *out && conn[p] != 0 && *waste > 0 { let it = self.c.item_ix["spent_thorium"]; if self.belt_put(conn[p], it, 0.6) { *waste -= 1; } } } }
                }
                Body::Store { slots, .. } | Body::Drone { out: slots, .. } => {
                    for (p, (belt, out)) in ports.iter().enumerate() {
                        if *belt && *out && conn[p] != 0 { if let Some(s) = slots.iter_mut().rev().find(|s| s.n > 0) { if self.belt_put(conn[p], s.item, 0.6) { s.n -= 1; } } }
                    }
                }
                Body::Platform { slots, unload: true, .. } => {
                    for (p, (belt, out)) in ports.iter().enumerate() {
                        if *belt && *out && conn[p] != 0 { if let Some(s) = slots.iter_mut().rev().find(|s| s.n > 0) { if self.belt_put(conn[p], s.item, 0.6) { s.n -= 1; } } }
                    }
                }
                Body::FPlatform { amt, item, unload } => {
                    let cap = self.c.builds[b].param;
                    for (p, (_, out)) in ports.iter().enumerate() {
                        if fnet[p] < 0 { continue; }
                        if *unload && *out && *item >= 0 { let k = self.fluid_put(fnet[p], *item as u16, *amt, dt); *amt -= k; }
                        if !*unload && !*out {
                            let it = self.fnets[fnet[p] as usize].item;
                            if it >= 0 && (*item == it || *amt < 0.01) { *item = it; let k = self.fluid_take(fnet[p], it as u16, cap - *amt, dt); *amt += k; }
                        }
                    }
                }
                _ => {}
            }
            // groove: steady work builds it, stalls spend it
            if let Body::Machine { w, .. } | Body::Miner { w, .. } | Body::Gen { w, .. } = &mut body {
                let on = w.st == St::Work;
                let g = if on { dt / 50.0 * self.flags.groove_rate } else { -dt / 14.0 };
                w.groove = (w.groove + g).clamp(0.0, 1.0);
                w.eff += ((on as i32 as f32) - w.eff) * (dt / 20.0).min(1.0);
            }
            self.ents[id as usize].as_mut().unwrap().body = body;
        }
    }
    fn cadence_pass(&mut self, dt: f32) {
        let cond: Vec<(u32, [f32; 3], f32)> = self.active.iter().filter_map(|i| self.e(*i)).filter(|e| matches!(e.body, Body::Conductor { .. }) && self.pnets[e.net as usize].sat > 0.5).map(|e| (e.id, e.pos, self.def(e).param)).collect();
        let mut score = vec![0.0f32; cond.len()];
        for k in 0..self.active.len() {
            let id = self.active[k];
            let Some(w) = self.work(id) else { continue };
            let (t, working) = (w.tempo, w.st == St::Work);
            let l = self.links_of(id);
            let mut s = 0.0;
            for o in l { if let Some(ow) = self.work(*o) { s += consonance(t, ow.tempo) * if ow.st == St::Work { 1.0 } else { 0.5 }; } }
            let cons = if l.is_empty() { 0.0 } else { s / l.len() as f32 };
            let pos = self.e(id).unwrap().pos;
            let w = self.work_mut(id).unwrap();
            w.cons += (cons - w.cons) * (dt * 0.8).min(1.0);
            let v = w.groove * w.cons;
            for (i, c) in cond.iter().enumerate() {
                if dist(c.1, pos) < c.2 { score[i] += v; if working { w.groove = (w.groove + dt / 50.0).min(1.0); } }
            }
        }
        for (i, c) in cond.iter().enumerate() {
            let m = self.flags.overtone;
            if let Some(Ent { body: Body::Conductor { overtones, score: s }, .. }) = self.em(c.0) { *s = score[i]; *overtones += (score[i] * dt * m) as f64 / 300.0; }
        }
    }

    // ------------------------------------------------------------ rail
    fn rkey(p: [f32; 3]) -> (i32, i32, i32) { ((p[0] * 1.0).round() as i32, (p[1] / 2.0).round() as i32, (p[2] * 1.0).round() as i32) }
    /// Every rail-bearing entity as a polyline: tracks use their path, platforms a straight segment through the middle.
    pub fn rail_path(&self, id: u32) -> Option<Path> {
        let e = self.e(id)?;
        let k = self.def(e).kind.as_str();
        if k == "rail" { return e.path.clone(); }
        if matches!(k, "station" | "platform" | "fplatform") {
            let h = self.def(e).size[1] * 0.5;
            let (s, c) = e.yaw.sin_cos();
            let mk = |z: f32| [e.pos[0] + z * s, e.pos[1] + 0.5, e.pos[2] + z * c];
            let mut p = Path { pts: vec![mk(h), mk(0.0), mk(-h)], ..Default::default() };
            p.fix();
            return Some(p);
        }
        None
    }
    fn index_rails(&mut self) {
        self.rails.clear();
        for i in 0..self.ents.len() {
            let Some(p) = self.rail_path(i as u32) else { continue };
            self.rails.entry(Self::rkey(p.pts[0])).or_default().push((i as u32, true));
            self.rails.entry(Self::rkey(*p.pts.last().unwrap())).or_default().push((i as u32, false));
        }
    }
    fn rail_next(&self, id: u32, fwd: bool) -> Vec<(u32, bool)> {
        let Some(p) = self.rail_path(id) else { return vec![] };
        let (end, dir) = if fwd { (*p.pts.last().unwrap(), p.at(p.len()).1) } else { let d = p.at(0.0).1; (p.pts[0], [-d[0], -d[1], -d[2]]) };
        let mut out = vec![];
        let k = Self::rkey(end);
        for dx in -1..=1 { for dy in -1..=1 { for dz in -1..=1 {
            for &(o, start) in self.rails.get(&(k.0 + dx, k.1 + dy, k.2 + dz)).into_iter().flatten() {
                if o == id { continue; }
                let q = self.rail_path(o).unwrap();
                let (pt, d) = if start { (q.pts[0], q.at(0.0).1) } else { let d = q.at(q.len()).1; (*q.pts.last().unwrap(), [-d[0], -d[1], -d[2]]) };
                if dist(pt, end) < 1.6 && d[0] * dir[0] + d[1] * dir[1] + d[2] * dir[2] > 0.6 && !out.contains(&(o, start)) { out.push((o, start)); }
            }
        } } }
        out
    }
    pub fn rail_route(&self, from: (u32, bool), to: u32) -> Option<Vec<(u32, bool)>> {
        let mut distm: HashMap<(u32, bool), (f32, Option<(u32, bool)>)> = HashMap::new();
        let mut heap = std::collections::BinaryHeap::new();
        distm.insert(from, (0.0, None));
        heap.push((std::cmp::Reverse(0u64), from));
        while let Some((std::cmp::Reverse(d), cur)) = heap.pop() {
            if cur.0 == to && (cur != from || d > 0) {
                let mut r = vec![cur];
                let mut c = cur;
                while let Some((_, Some(p))) = distm.get(&c) { r.push(*p); c = *p; if c == from { break; } }
                r.reverse();
                return Some(r);
            }
            for n in self.rail_next(cur.0, cur.1) {
                let nd = d + (self.rail_path(n.0).map_or(1.0, |p| p.len()) * 100.0) as u64 + 1;
                if distm.get(&n).map_or(true, |o| (nd as f32) < o.0) { distm.insert(n, (nd as f32, Some(cur))); heap.push((std::cmp::Reverse(nd), n)); }
            }
        }
        None
    }
    pub fn add_train(&mut self, rail: u32, name: String) -> u32 {
        let id = self.trains.iter().map(|t| t.id).max().unwrap_or(0) + 1;
        let l = self.rail_path(rail).map_or(0.0, |p| p.len());
        self.trains.push(Train { id, name, route: vec![(rail, true)], s: l * 0.5, ..Default::default() });
        id
    }
    pub fn train_len(t: &Train, sim: &Sim) -> f32 { t.route.iter().map(|r| sim.rail_path(r.0).map_or(0.0, |p| p.len())).sum() }
    /// World pose of car `i` (0 = locomotive)
    pub fn train_pose(&self, t: &Train, i: usize) -> Option<([f32; 3], [f32; 3])> {
        // running backwards, the last car leads and the locomotive pushes
        let k = if t.rev { t.cars.len() as f32 - i as f32 } else { i as f32 };
        let g = |d: [f32; 3]| if t.rev { [-d[0], -d[1], -d[2]] } else { d };
        let s = t.s - k * 20.0;
        if s < 0.0 { let (p, d) = self.route_at(t, 0.0)?; return Some(([p[0] + d[0] * s, p[1] + d[1] * s, p[2] + d[2] * s], g(d))); }
        let l = Self::train_len(t, self);
        self.route_at(t, s.min(l)).map(|(p, d)| (p, g(d)))
    }
    fn seg_len(&self, id: u32) -> f32 { self.rail_path(id).map_or(0.0, |p| p.len()) }
    /// Turn the train round in place: what was the tail now leads.
    fn flip(&self, t: &Train) -> Option<Train> {
        let mut q = t.clone();
        let n = q.cars.len() as f32 * 20.0;
        while q.s - n < 0.0 {
            let (id, f) = *q.route.first()?;
            let (o, d) = *self.rail_next(id, !f).first()?;
            q.s += self.seg_len(o);
            q.route.insert(0, (o, !d));
            if q.route.len() > 400 { return None; }
        }
        let l = Self::train_len(&q, self);
        q.route.reverse();
        for r in &mut q.route { r.1 = !r.1; }
        q.s = l - (q.s - n);
        // drop the rails ahead of the new leader so a fresh route can start there
        let (mut c, mut keep) = (0.0, q.route.len());
        for (i, r) in q.route.iter().enumerate() { c += self.seg_len(r.0); if c >= q.s - 0.01 { keep = i + 1; break; } }
        q.route.truncate(keep);
        q.rev = !q.rev;
        Some(q)
    }
    /// Route to a station in the current direction. Going backwards the train must fit beyond the station.
    fn plan(&self, t: &Train, goal: u32) -> Option<Train> {
        let mut q = t.clone();
        let n = if q.rev { q.cars.len() as f32 * 20.0 } else { 0.0 };
        let mut c = 0.0;
        for r in &q.route { let l = self.seg_len(r.0); if r.0 == goal && q.s - n <= c + l && q.s - n >= c { q.stop = (c + l - 10.0 + n).max(q.s); return (q.stop <= Self::train_len(&q, self) + 0.5).then_some(q); } c += l; }
        let head = *q.route.last()?;
        q.route.extend(self.rail_route(head, goal)?.into_iter().skip(1));
        q.stop = Self::train_len(&q, self) - 10.0 + n;
        let mut l = q.stop + 10.0 - n;
        while l < q.stop + 8.0 && n > 0.0 { let (id, f) = *q.route.last()?; let o = *self.rail_next(id, f).first()?; l += self.seg_len(o.0); q.route.push(o); }
        let tail = (q.cars.len() as f32 + 1.0) * 20.0 + 10.0;
        loop { let l = self.seg_len(q.route[0].0); if q.route.len() > 1 && q.s - l > tail { q.s -= l; q.stop -= l; q.route.remove(0); } else { break; } }
        Some(q)
    }
    fn route_at(&self, t: &Train, mut s: f32) -> Option<([f32; 3], [f32; 3])> {
        let n = t.route.len();
        for (k, (r, f)) in t.route.iter().enumerate() {
            let p = self.rail_path(*r)?;
            let l = p.len();
            if s <= l || k + 1 == n { let (q, d) = p.at(if *f { s } else { l - s }); return Some((q, if *f { d } else { [-d[0], -d[1], -d[2]] })); }
            s -= l;
        }
        None
    }
    fn step_trains(&mut self, dt: f32) {
        for k in 0..self.trains.len() {
            let mut t = std::mem::take(&mut self.trains[k]);
            if t.auto && !t.sched.is_empty() && !t.route.is_empty() {
                t.cur %= t.sched.len();
                let goal = t.sched[t.cur];
                if t.wait > 0.0 {
                    t.wait -= dt;
                    if t.wait <= 0.0 { self.dock(&mut t); t.cur = (t.cur + 1) % t.sched.len(); t.stop = 0.0; }
                } else {
                    if t.stop <= 0.0 {
                        // forwards if any track allows it, otherwise back the way we came
                        let f = if t.rev { self.flip(&t) } else { None };
                        let best = f.and_then(|q| self.plan(&q, goal)).or_else(|| self.plan(&t, goal)).or_else(|| if t.rev { None } else { self.flip(&t).and_then(|q| self.plan(&q, goal)) });
                        match best { Some(q) => { t = q; t.lost = false; } None => { t.lost = true; } }
                    }
                    if t.stop > 0.0 {
                        let left = t.stop - t.s;
                        let vmax = (2.0 * 5.0 * left.max(0.0)).sqrt().min(44.0);
                        t.v = (t.v + 4.0 * dt).min(vmax).max(0.6);
                        t.s = (t.s + t.v * dt).min(t.stop);
                        if left < 0.15 { t.v = 0.0; t.wait = 7.0; }
                    }
                }
            } else { t.v = (t.v - 8.0 * dt).max(0.0); }
            self.trains[k] = t;
        }
    }
    fn dock(&mut self, t: &mut Train) {
        // cars line up with platforms behind the station, one per 20 m
        for i in 0..t.cars.len() {
            let Some((pos, _)) = self.train_pose(t, i + 1) else { continue };
            let c = std::mem::take(&mut self.c);
            for e in self.ents.iter_mut().flatten() {
                if dist(e.pos, pos) > 11.5 { continue; }
                let car = &mut t.cars[i];
                match &mut e.body {
                    Body::Platform { slots, unload, .. } if !car.fluid => {
                        let (from, to) = if *unload { (&mut car.slots, slots) } else { (slots, &mut car.slots) };
                        for s in from.iter_mut() { if s.n > 0 { let k = slots_add(to, &c, s.item, s.n); s.n -= k; } }
                        break;
                    }
                    Body::FPlatform { amt, item, unload } if car.fluid => {
                        let cap = c.builds[e.b as usize].param;
                        let (fa, fi, ta, ti) = if *unload { (&mut car.amt, &mut car.item, amt, item) } else { (amt, item, &mut car.amt, &mut car.item) };
                        if *ti == *fi || *ta < 0.01 { *ti = *fi; let k = fa.min(cap - *ta); *ta += k; *fa -= k; }
                        break;
                    }
                    _ => {}
                }
            }
            self.c = c;
        }
    }
    fn step_drones(&mut self, dt: f32) {
        for k in 0..self.active.len() {
            let id = self.active[k];
            let Some(Ent { body: Body::Drone { pair, .. }, pos, net, .. }) = self.e(id) else { continue };
            let (pair, pos, sat) = (*pair, *pos, self.pnets[*net as usize].sat);
            let Some(pp) = self.e(pair).map(|e| e.pos) else { continue };
            let fly = dist(pos, pp) / 55.0 + 9.0;
            let c = std::mem::take(&mut self.c);
            let mut land = vec![];
            let mut fetch = false;
            if let Some(Ent { body: Body::Drone { inn, cargo, t, phase, out, .. }, .. }) = self.em(id) {
                // phase 0 loading, 1 outbound, 2 unloading there, 3 inbound
                *t += dt * if *phase == 0 { sat } else { 1.0 };
                match *phase {
                    0 if *t > 6.0 && (inn.iter().any(|s| s.n > 0) || *t > 45.0) => { cargo.clear(); let mut left = 9; for s in inn.iter_mut() { if s.n > 0 && left > 0 { cargo.push(*s); s.n = 0; left -= 1; } } *t = 0.0; *phase = 1; }
                    1 if *t > fly => { land = std::mem::take(cargo); *t = 0.0; *phase = 2; }
                    2 if *t > 5.0 => { fetch = true; *t = 0.0; *phase = 3; }
                    3 if *t > fly => { for s in cargo.iter_mut() { let k = slots_add(out, &c, s.item, s.n); s.n -= k; } cargo.retain(|s| s.n > 0); if cargo.is_empty() { *t = 0.0; *phase = 0; } }
                    _ => {}
                }
            }
            if !land.is_empty() { if let Some(Ent { body: Body::Drone { out, .. }, .. }) = self.em(pair) { for s in &mut land { let k = slots_add(out, &c, s.item, s.n); s.n -= k; } } }
            let _ = fetch; // return leg flies empty: each port sends its own drone
            self.c = c;
        }
    }

    pub fn tick(&mut self, dt: f32) {
        let mut left = dt.min(0.25);
        while left > 1e-5 {
            let h = left.min(1.0 / 30.0);
            left -= h;
            if self.dirty { self.rebuild(); }
            self.time += h as f64;
            self.power_pass(h);
            self.step_machines(h);
            self.step_belts(h);
            self.step_trains(h);
            self.step_drones(h);
            self.slow += h;
            if self.slow > 0.5 { let s = self.slow; self.slow = 0.0; self.cadence_pass(s); }
            self.hist_t += h;
            if self.hist_t >= 10.0 { self.hist_t = 0.0; self.hist.push_back((self.produced.clone(), self.consumed.clone())); if self.hist.len() > 31 { self.hist.pop_front(); } }
        }
    }
    /// per-minute production and consumption over the last minute
    pub fn rates(&self) -> Vec<(u16, f32, f32)> {
        let k = self.hist.len();
        if k == 0 { return vec![]; }
        let old = &self.hist[k.saturating_sub(6)];
        let mins = (((k - k.saturating_sub(6)) as f32 - 1.0) * 10.0 + self.hist_t).max(5.0) / 60.0;
        (0..self.c.items.len()).filter_map(|i| { let (p, c) = ((self.produced[i] - old.0[i]) as f32 / mins, (self.consumed[i] - old.1[i]) as f32 / mins); if p + c > 0.01 { Some((i as u16, p, c)) } else { None } }).collect()
    }

    // ------------------------------------------------------------ player-facing edits
    pub fn set_recipe(&mut self, id: u32, r: i32) -> Vec<Slot> {
        let back = self.contents(id);
        let (ni, no) = if r >= 0 { let q = &self.c.recipes[r as usize]; (q.inp.len(), q.out.len()) } else { (0, 0) };
        if let Some(Ent { body: Body::Machine { recipe, inb, outb, w }, .. }) = self.em(id) { *recipe = r; *inb = vec![0.0; ni]; *outb = vec![0.0; no]; w.prog = 0.0; w.groove = 0.0; }
        back
    }
    /// Everything solid inside an entity
    pub fn contents(&self, id: u32) -> Vec<Slot> {
        let mut v: Vec<Slot> = vec![];
        let Some(e) = self.e(id) else { return v };
        let mut a = |i: u16, n: u32| if n > 0 && !self.c.items[i as usize].fluid { match v.iter_mut().find(|s| s.item == i) { Some(s) => s.n += n, None => v.push(Slot { item: i, n }) } };
        match &e.body {
            Body::Machine { recipe, inb, outb, .. } if *recipe >= 0 => { let r = &self.c.recipes[*recipe as usize]; for (k, q) in r.inp.iter().enumerate() { a(q.0, inb[k] as u32); } for (k, q) in r.out.iter().enumerate() { a(q.0, outb[k] as u32); } }
            Body::Miner { item, buf, .. } => a(*item, *buf as u32),
            Body::Gen { fuel, .. } => for s in fuel { a(s.item, s.n) },
            Body::Store { slots, .. } | Body::Platform { slots, .. } => for s in slots { a(s.item, s.n) },
            Body::Drone { inn, out, cargo, .. } => for s in inn.iter().chain(out).chain(cargo) { a(s.item, s.n) },
            Body::Belt { items, .. } => for s in items { a(s.0, 1) },
            _ => {}
        }
        v
    }
    pub fn insert(&mut self, id: u32, item: u16, n: u32) -> u32 { let mut k = 0; while k < n && self.give_direct(id, item) { k += 1; } k }
    fn give_direct(&mut self, id: u32, item: u16) -> bool {
        match self.e(id).map(|e| &e.body) { Some(Body::Relay | Body::Splitter { .. } | Body::Merger { .. } | Body::Belt { .. }) | None => false, _ => self.give(id, 0, item, 0.0) }
    }
    pub fn extract(&mut self, id: u32, item: u16, n: u32) -> u32 {
        let Some(e) = self.ents[id as usize].as_mut() else { return 0 };
        match &mut e.body {
            Body::Machine { recipe, inb, outb, .. } if *recipe >= 0 => {
                let r = &self.c.recipes[*recipe as usize];
                let mut left = n as f32;
                for (k, q) in r.out.iter().enumerate() { if q.0 == item { let t = outb[k].floor().min(left); outb[k] -= t; left -= t; } }
                for (k, q) in r.inp.iter().enumerate() { if q.0 == item { let t = inb[k].floor().min(left); inb[k] -= t; left -= t; } }
                n - left as u32
            }
            Body::Miner { item: i, buf, .. } if *i == item => { let t = buf.floor().min(n as f32); *buf -= t; t as u32 }
            Body::Gen { fuel, .. } => slots_take(fuel, item, n),
            Body::Store { slots, .. } | Body::Platform { slots, .. } => slots_take(slots, item, n),
            Body::Drone { inn, out, .. } => { let a = slots_take(out, item, n); a + slots_take(inn, item, n - a) }
            Body::Belt { items, .. } => { if let Some(p) = items.iter().position(|s| s.0 == item) { items.remove(p); 1 } else { 0 } }
            _ => 0,
        }
    }
    pub fn flush(&mut self, id: u32) { if let Some(f) = self.e(id).and_then(|e| e.fnet.first().copied()) { if f >= 0 { self.fnets[f as usize].vol = 0.0; self.fnets[f as usize].item = -1; } } }

    // ------------------------------------------------------------ saving
    pub fn save(&mut self) -> String {
        self.settle_fluids();
        serde_json::to_string(&SaveFile { items: self.c.item_ids.clone(), recipes: self.c.recipes.iter().map(|r| r.id.clone()).collect(), builds: self.c.build_ids.clone(), ents: self.ents.iter().flatten().cloned().collect(), lines: self.lines.clone(), trains: self.trains.clone(), next: self.next, time: self.time, flags: self.flags.clone(), depot: self.depot.clone() }).unwrap()
    }
    pub fn load(&mut self, s: &str) -> Result<(), String> {
        let f: SaveFile = serde_json::from_str(s).map_err(|e| e.to_string())?;
        let im: Vec<u16> = f.items.iter().map(|k| *self.c.item_ix.get(k).unwrap_or(&0)).collect();
        let rm: Vec<i32> = f.recipes.iter().map(|k| self.c.recipe_ix.get(k).map_or(-1, |v| *v as i32)).collect();
        let bm: Vec<Option<usize>> = f.builds.iter().map(|k| self.c.build_ix.get(k).copied()).collect();
        let ms = |v: &mut Vec<Slot>| for s in v { s.item = im[s.item as usize]; };
        let mi = |i: &mut i32| if *i >= 0 { *i = im[*i as usize] as i32; };
        self.ents = vec![None];
        self.ents.resize_with(f.next as usize + 64, || None);
        for mut e in f.ents {
            let Some(b) = bm[e.b as usize] else { continue };
            e.b = b as u16;
            if let Some(p) = &mut e.path { p.fix(); }
            match &mut e.body {
                Body::Machine { recipe, .. } => if *recipe >= 0 { *recipe = rm[*recipe as usize]; },
                Body::Miner { item, .. } => *item = im[*item as usize],
                Body::Gen { fuel, .. } => ms(fuel),
                Body::Store { slots, .. } | Body::Platform { slots, .. } => ms(slots),
                Body::Splitter { filt, .. } => for q in filt { mi(q) },
                Body::Belt { items, .. } => for q in items { q.0 = im[q.0 as usize]; },
                Body::Pipe { item, .. } | Body::Tank { item, .. } | Body::Junction { item, .. } | Body::FPlatform { item, .. } => mi(item),
                Body::Drone { inn, out, cargo, .. } => { ms(inn); ms(out); ms(cargo); }
                _ => {}
            }
            let id = e.id as usize;
            self.ents[id] = Some(e);
        }
        self.trains = f.trains;
        for t in &mut self.trains { for c in &mut t.cars { ms(&mut c.slots); mi(&mut c.item); } }
        self.depot = f.depot;
        ms(&mut self.depot);
        self.lines = f.lines;
        self.next = f.next;
        self.time = f.time;
        self.flags = f.flags;
        self.fnets.clear();
        self.pnets.clear();
        self.dirty = true;
        self.rebuild();
        Ok(())
    }
}

fn needs_water(d: &BuildDef) -> bool { d.kind == "gen" && d.ports.iter().any(|p| p.k == "pipe") && d.ports.iter().any(|p| p.k == "belt") }
fn pipe_cap(d: &BuildDef, e: &Ent) -> f32 {
    match e.body { Body::Pipe { .. } => e.path.as_ref().map_or(1.0, |p| p.len()) * 1.3, Body::Tank { .. } => d.param, Body::Junction { .. } => 2.0, _ => 0.0 }
}

#[cfg(test)]
mod tests {
    use super::*;
    fn sim() -> Sim { let mut s = Sim::new(include_str!("../../../game/data/content.json")); s.flags.power_free = true; s }
    fn b(s: &Sim, n: &str) -> usize { s.c.build_ix[n] }
    fn it(s: &Sim, n: &str) -> u16 { s.c.item_ix[n] }
    fn place(s: &mut Sim, n: &str, x: f32, z: f32) -> u32 { let k = b(s, n); s.add(k, [x, 0.0, z], 0.0, -1, -1, 1.0) }
    fn belt(s: &mut Sim, n: &str, a: u32, ap: u8, z: u32, zp: u8) -> u32 {
        let (p, q) = (s.port_world(a, ap as usize).unwrap().0, s.port_world(z, zp as usize).unwrap().0);
        let k = b(s, n);
        s.add_path(k, a, ap, z, zp, vec![p, q])
    }
    fn run(s: &mut Sim, secs: f32) { for _ in 0..(secs * 60.0) as u32 { s.tick(1.0 / 60.0); } }
    fn count(s: &Sim, id: u32, i: &str) -> u32 { s.contents(id).iter().filter(|q| q.item == it(s, i)).map(|q| q.n).sum() }

    #[test]
    fn line_runs_at_rated_speed_and_finds_its_cadence() {
        let mut s = sim();
        let k = b(&s, "bore1");
        let ore = it(&s, "iron_ore") as i32;
        let m = s.add(k, [0.0, 0.0, 40.0], 0.0, 0, ore, 1.0);
        let f = place(&mut s, "crucible", 0.0, 20.0);
        let c = place(&mut s, "crate", 0.0, 0.0);
        belt(&mut s, "belt1", m, 0, f, 0);
        belt(&mut s, "belt1", f, 1, c, 0);
        let r = s.c.recipe_ix["iron_ingot"] as i32;
        s.set_recipe(f, r);
        run(&mut s, 60.0);
        let early = count(&s, c, "iron_ingot");
        assert!((20..=32).contains(&early), "early {early}");
        run(&mut s, 120.0);
        let a = count(&s, c, "iron_ingot");
        run(&mut s, 60.0);
        let late = count(&s, c, "iron_ingot") - a;
        assert!((36..=39).contains(&late), "cadence should lift 30/min to 37.5, got {late}");
        assert!(s.work(f).unwrap().groove > 0.99);
    }
    #[test]
    fn belts_hit_full_throughput_through_poles_splitters_mergers() {
        for (n, rate) in [("belt1", 60.0f32), ("belt5", 780.0)] {
            let mut s = sim();
            let a = place(&mut s, "vault", 0.0, 80.0);
            for _ in 0..40 { let i = it(&s, "screw"); s.insert(a, i, 500); }
            let (p, sp, mg, z) = (place(&mut s, "belt_pole", 0.0, 60.0), place(&mut s, "splitter", 0.0, 40.0), place(&mut s, "merger", 0.0, 20.0), place(&mut s, "vault", 0.0, 0.0));
            let k = b(&s, n);
            let pw = s.port_world(a, 2).unwrap().0;
            s.add_path(k, a, 2, p, 0, vec![pw, [0.0, 1.0, 60.0]]);
            s.add_path(k, p, 1, sp, 0, vec![[0.0, 1.0, 60.0], [0.0, 1.0, 42.0]]);
            for (o, i) in [(1u8, 0u8), (2, 1), (3, 2)] { belt(&mut s, n, sp, o, mg, i); }
            belt(&mut s, n, mg, 3, z, 0);
            run(&mut s, 90.0);
            let c0 = count(&s, z, "screw");
            run(&mut s, 60.0);
            let got = (count(&s, z, "screw") - c0) as f32;
            assert!((got - rate).abs() / rate < 0.05, "{n}: {got} vs {rate}");
        }
    }
    #[test]
    fn fluids_power_and_brownout() {
        let mut s = sim();
        s.flags.power_free = false;
        let (pump, st) = (b(&s, "pump"), place(&mut s, "steamer", 0.0, 0.0));
        let w = it(&s, "water") as i32;
        let p = s.add(pump, [0.0, 0.0, 40.0], 0.0, -1, w, 1.0);
        let hub = place(&mut s, "hub", 60.0, 0.0);
        let k = b(&s, "pipe1");
        let (a, z) = (s.port_world(p, 0).unwrap().0, s.port_world(st, 1).unwrap().0);
        s.add_path(k, p, 0, st, 1, vec![a, z]);
        let coal = it(&s, "coal");
        s.insert(st, coal, 40);
        s.line(p, hub); s.line(hub, st);
        run(&mut s, 20.0);
        assert!(s.pnets[s.e(st).unwrap().net as usize].cap > 100.0, "steam + pod core on line");
        let f = place(&mut s, "collider", 100.0, 0.0);
        let r = s.c.recipe_ix["stillmass"] as i32;
        s.set_recipe(f, r); s.line(f, hub);
        if let Body::Machine { inb, .. } = &mut s.em(f).unwrap().body { for v in inb { *v = 99.0; } }
        run(&mut s, 2.0);
        let sat = s.pnets[s.e(f).unwrap().net as usize].sat;
        assert!(sat > 0.1 && sat < 0.5, "brownout, not blackout: {sat}");
    }
    #[test]
    fn merger_is_fair_and_smart_splitter_sorts() {
        let mut s = sim();
        let (a, c) = (place(&mut s, "crate", 0.0, 40.0), place(&mut s, "crate", -30.0, 20.0));
        let (sc, wi) = (it(&s, "screw"), it(&s, "wire"));
        s.insert(a, sc, 5000); s.insert(c, wi, 5000);
        let m = place(&mut s, "merger", 0.0, 20.0);
        belt(&mut s, "belt1", a, 1, m, 0); belt(&mut s, "belt1", c, 1, m, 1);
        let sp = place(&mut s, "smart_splitter", 0.0, 0.0);
        belt(&mut s, "belt1", m, 3, sp, 0);
        let (x, y) = (place(&mut s, "crate", 0.0, -30.0), place(&mut s, "crate", 30.0, 0.0));
        belt(&mut s, "belt1", sp, 1, x, 0); belt(&mut s, "belt1", sp, 3, y, 0);
        if let Body::Splitter { filt, .. } = &mut s.em(sp).unwrap().body { *filt = [sc as i32, -2, wi as i32]; }
        run(&mut s, 60.0);
        let (n0, o0) = (count(&s, x, "screw"), count(&s, y, "wire"));
        run(&mut s, 120.0);
        let (n, o) = (count(&s, x, "screw") - n0, count(&s, y, "wire") - o0);
        assert_eq!(count(&s, x, "wire") + count(&s, y, "screw"), 0);
        assert!(n > 50 && (n as i32 - o as i32).abs() < 4, "{n} {o}");
    }
    #[test]
    fn trains_and_drones_deliver_and_saves_round_trip() {
        let mut s = sim();
        // a loop is not needed: out along one straight, stations at both ends, trains reverse by looping track
        let rail = b(&s, "rail");
        let st = |s: &mut Sim, z: f32, yaw: f32, x: f32| { let k = b(s, "station"); s.add(k, [x, 0.0, z], yaw, -1, -1, 1.0) };
        let fr = |s: &mut Sim, z: f32, yaw: f32, x: f32, un: bool| { let k = b(s, "freight"); let i = s.add(k, [x, 0.0, z], yaw, -1, -1, 1.0); if let Body::Platform { unload, .. } = &mut s.em(i).unwrap().body { *unload = un; } i };
        // heading -z at x=0, heading +z at x=60, joined by half circles
        let (a, pa) = (st(&mut s, 0.0, 0.0, 0.0), fr(&mut s, 20.0, 0.0, 0.0, false));
        let pi = std::f32::consts::PI;
        let (z, pz) = (st(&mut s, 0.0, pi, 60.0), fr(&mut s, -20.0, pi, 60.0, true));
        let arc = |cz: f32, from: f32| -> Vec<[f32; 3]> { (0..=24).map(|i| { let t = from + pi * i as f32 / 24.0; [30.0 - 30.0 * t.cos(), 0.5, cz - 30.0 * t.sin()] }).collect() };
        s.add_path(rail, 0, 0, 0, 0, vec![[0.0, 0.5, -10.0], [0.0, 0.5, -60.0]]);
        s.add_path(rail, 0, 0, 0, 0, arc(-60.0, 0.0));
        s.add_path(rail, 0, 0, 0, 0, vec![[60.0, 0.5, -60.0], [60.0, 0.5, -30.0]]);
        s.add_path(rail, 0, 0, 0, 0, vec![[60.0, 0.5, 10.0], [60.0, 0.5, 60.0]]);
        s.add_path(rail, 0, 0, 0, 0, arc(60.0, pi));
        s.add_path(rail, 0, 0, 0, 0, vec![[0.0, 0.5, 60.0], [0.0, 0.5, 30.0]]);
        let i = it(&s, "iron_plate");
        s.insert(pa, i, 1000);
        let t = s.add_train(a, "Test".into());
        s.rebuild();
        { let tr = s.trains.iter_mut().find(|q| q.id == t).unwrap(); tr.cars.push(Car { slots: vec![Slot::default(); 32], item: -1, ..Default::default() }); tr.sched = vec![a, z]; tr.auto = true; }
        let (d1, d2) = (place(&mut s, "droneport", 300.0, 0.0), place(&mut s, "droneport", 900.0, 0.0));
        s.insert(d1, i, 200);
        if let Body::Drone { pair, .. } = &mut s.em(d1).unwrap().body { *pair = d2; }
        run(&mut s, 60.0);
        let js = s.save();
        let mut s2 = sim();
        s2.load(&js).unwrap();
        s2.flags.power_free = true;
        run(&mut s2, 120.0);
        assert!(count(&s2, pz, "iron_plate") > 0, "train delivered: {:?}", s2.trains[0]);
        assert_eq!(count(&s2, d2, "iron_plate"), 200, "drone delivered");
    }
    #[test]
    fn a_shuttle_backs_up_without_a_loop() {
        let mut s = sim();
        s.flags.power_free = true;
        let rail = b(&s, "rail");
        let put = |s: &mut Sim, n: &str, z: f32| { let k = b(s, n); s.add(k, [0.0, 0.0, z], 0.0, -1, -1, 1.0) };
        let (a, pa) = (put(&mut s, "station", 0.0), put(&mut s, "freight", 20.0));
        let (z, pz) = (put(&mut s, "station", 200.0), put(&mut s, "freight", 220.0));
        if let Body::Platform { unload, .. } = &mut s.em(pz).unwrap().body { *unload = true; }
        s.add_path(rail, 0, 0, 0, 0, vec![[0.0, 0.5, 30.0], [0.0, 0.5, 190.0]]);
        let i = it(&s, "iron_plate");
        s.insert(pa, i, 1000);
        let t = s.add_train(a, "Shuttle".into());
        s.rebuild();
        { let tr = s.trains.iter_mut().find(|q| q.id == t).unwrap(); tr.cars.push(Car { slots: vec![Slot::default(); 32], item: -1, ..Default::default() }); tr.sched = vec![a, z]; tr.auto = true; }
        let (mut back, mut home) = (false, false);
        for _ in 0..1800 { s.tick(0.1); let q = &s.trains[0]; let p = s.train_pose(q, 0).unwrap().0; if (p[2] - 200.0).abs() < 1.0 { back = true; } if back && p[2].abs() < 1.0 { home = true; } }
        assert!(back && home, "went there and back: {:?}", s.trains[0]);
        assert!(count(&s, pz, "iron_plate") >= 1000, "delivered {}", count(&s, pz, "iron_plate"));
    }
    #[test]
    fn big_factory_is_cheap() {
        let mut s = sim();
        for k in 0..2000 { let (x, z) = ((k % 50) as f32 * 20.0, (k / 50) as f32 * 40.0); let a = place(&mut s, "crate", x, z); let c = place(&mut s, "crate", x, z - 25.0); let i = it(&s, "screw"); s.insert(a, i, 3000); belt(&mut s, "belt3", a, 1, c, 0); }
        s.tick(0.03);
        let t = std::time::Instant::now();
        for _ in 0..300 { s.tick(1.0 / 60.0); }
        let ms = t.elapsed().as_secs_f32() * 1000.0 / 300.0;
        println!("4000 buildings + 2000 belts: {ms:.2} ms/tick");
        assert!(ms < 8.0);
    }
}
