extends Node
## G: the player's progress, pockets and settings. Everything that gets saved lives here.
signal inv_changed
signal unlocked(ids: Array, title: String, desc: String)
signal toast(text: String, icon: String, kind: String)
signal progress_changed
signal event(id: String)      # story hooks listen here
signal damaged(amount: float, from: Vector3)
signal settings_changed

const SAVE_DIR := "user://saves/"
var main: Node
var world: World
var atmos: Atmos
var fac: Factory
var player: Node
var ui: Node
var audio: Node
var story: Node

var inv := []                 # [{i, n}] or null
var slots_n := 24
var equip := {"weapon": "", "head": "", "legs": "", "back": "", "body": "", "tool": ""}
var owned := {}
var unlocks := {}
var done := {}                # milestones
var active := ""
var paid := {}
var phase := 0                # phases completed
var phase_paid := {}
var research := {}
var researching := {}         # {id, t}
var flags := {}
var seen := {}                # codex: items, creatures, biomes, notes
var notes := {}
var overtones := 0
var overtone_goal := 20.0
var overtone_acc := 0.0
var points := 0.0
var hp := 100.0
var play_time := 0.0
var deaths := 0
var hotbar := []              # ten building ids
var depot_level := 0
var stats := {"built": 0, "walked": 0.0, "crafted": 0, "gathered": 0, "slain": 0}
var slot := "slot1"
var new_game := true
var opts := {"passive": false, "pace": 1, "freebuild": false, "nopower": false}
var set_ := {"quality": 2, "scale": 1.0, "fov": 78.0, "sens": 1.0, "invert": false, "bob": 1.0, "shake": 1.0, "master": 0.85, "music": 0.75, "sfx": 0.9, "voice": 1.0, "amb": 0.8, "subs": true, "ui": 1.0, "fps": 60, "vsync": true, "full": true, "fsr": 1, "hold": 45, "gi": true, "auto": 5, "exposure": 1.0, "hud": true, "keys": {}}

const KEYS := {
	"fwd": [KEY_W, "Walk forward"], "back": [KEY_S, "Walk back"], "left": [KEY_A, "Step left"], "right": [KEY_D, "Step right"], "jump": [KEY_SPACE, "Jump, hold for Updraft"], "sprint": [KEY_SHIFT, "Run"], "crouch": [KEY_CTRL, "Crouch or slide"],
	"use": [KEY_E, "Use, gather"], "inv": [KEY_TAB, "Pockets and crafting"], "build": [KEY_Q, "Build menu"], "dismantle": [KEY_F, "Dismantle"], "rotate": [KEY_R, "Rotate, reload"], "map": [KEY_M, "Map"], "codex": [KEY_L, "Codex"], "scan": [KEY_C, "Sound the ground"], "over": [KEY_V, "Kestrel overhead view"], "pipette": [KEY_X, "Copy what you look at"], "light": [KEY_G, "Suit lamp"], "goals": [KEY_J, "Milestones"], "heal": [KEY_H, "Use a poultice"], "photo": [KEY_P, "Photo mode"], "skip": [KEY_BACKSPACE, "Skip a voice line"], "save": [KEY_F5, "Quick save"], "snap": [KEY_ALT, "Hold for fine placement"], "weapon": [KEY_T, "Change tool in hand"]}

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings(); bind_keys(); reset()
func bind_keys() -> void:
	for k in KEYS:
		if not InputMap.has_action(k): InputMap.add_action(k)
		InputMap.action_erase_events(k)
		var e := InputEventKey.new(); e.physical_keycode = int(set_.keys.get(k, KEYS[k][0])); InputMap.action_add_event(k, e)
	for q in [["fire", MOUSE_BUTTON_LEFT], ["alt", MOUSE_BUTTON_RIGHT]]:
		if not InputMap.has_action(q[0]): InputMap.add_action(q[0]); var m := InputEventMouseButton.new(); m.button_index = q[1]; InputMap.action_add_event(q[0], m)
func key(a: String) -> String:
	var c := int(set_.keys.get(a, KEYS[a][0])); var s := OS.get_keycode_string(DisplayServer.keyboard_get_label_from_physical(c) if DisplayServer.get_name() != "headless" else c)
	return s if s != "" else OS.get_keycode_string(c)

func reset() -> void:
	inv = []; slots_n = 24; inv.resize(slots_n); equip = {"weapon": "", "head": "", "legs": "", "back": "", "body": "", "tool": ""}; owned = {}; unlocks = {}; done = {}; active = "bench"; paid = {}; phase = 0; phase_paid = {}; research = {}; researching = {}; flags = {}; seen = {}; notes = {}; overtones = 0; overtone_goal = 20.0; overtone_acc = 0.0; points = 0.0; hp = 100.0; play_time = 0.0; deaths = 0; depot_level = 0
	hotbar = ["", "", "", "", "", "", "", "", "", ""]; stats = {"built": 0, "walked": 0.0, "crafted": 0, "gathered": 0, "slain": 0}; new_game = true
	for u in DB.c.start: unlocks[u] = true

# ---------------------------------------------------------------- pockets
func stack(i: String) -> int: return maxi(1, int(DB.items[i].stack)) if DB.items.has(i) else 100
func count(i: String) -> int:
	var t := 0
	for s in inv: if s and s.i == i: t += s.n
	return t
func have(i: String) -> int: return count(i) + (int(depot_amt.get(i, 0)) if unlocks.has("x:depot") else 0)
var depot_amt := {}
func add(i: String, n: int, quiet := false) -> int:
	var left := n; var st := stack(i)
	for s in inv:
		if left <= 0: break
		if s and s.i == i and s.n < st: var k: int = mini(left, st - s.n); s.n += k; left -= k
	for q in inv.size():
		if left <= 0: break
		if inv[q] == null: var k: int = mini(left, st); inv[q] = {"i": i, "n": k}; left -= k
	if left < n:
		if not seen.has("i:" + i): seen["i:" + i] = true; event.emit("item:" + i)
		inv_changed.emit()
		if not quiet: toast.emit("+%d  %s" % [n - left, DB.item_name(i)], i, "item")
	if left > 0 and not quiet: toast.emit("Pockets full", "", "warn")
	return left
func room(i: String) -> int:
	var t := 0; var st := stack(i)
	for s in inv: t += st if s == null else (st - s.n if s.i == i else 0)
	return t
func take(i: String, n: int) -> bool:
	if have(i) < n: return false
	var left := n
	for q in range(inv.size() - 1, -1, -1):
		var s = inv[q]
		if left > 0 and s and s.i == i:
			var k: int = mini(left, s.n); s.n -= k; left -= k
			if s.n <= 0: inv[q] = null
	if left > 0: fac.sim.depot_take(i, left)
	inv_changed.emit(); return true
func can_pay(cost: Array, mul := 1) -> bool:
	if opts.freebuild: return true
	for c in cost: if have(c[0]) < int(c[1]) * mul: return false
	return true
func pay(cost: Array, mul := 1) -> bool:
	if opts.freebuild: return true
	if not can_pay(cost, mul): return false
	for c in cost: take(c[0], int(c[1]) * mul)
	return true
func refund(cost: Array, mul := 1) -> void:
	if opts.freebuild: return
	for c in cost: give_or_drop(c[0], int(c[1]) * mul)
func give_or_drop(i: String, n: int) -> void:
	var left := add(i, n, true)
	if left > 0 and main: main.drop_items(player.global_position, i, left)
func sort_inv() -> void:
	var t := {}
	for s in inv: if s: t[s.i] = t.get(s.i, 0) + s.n
	inv.fill(null); var ks := t.keys(); ks.sort_custom(func(a, b): return DB.items.keys().find(a) < DB.items.keys().find(b))
	for k in ks: add(k, t[k], true)
	inv_changed.emit()
func compact() -> void: inv_changed.emit()

# ---------------------------------------------------------------- unlocks
func has(u: String) -> bool: return unlocks.has(u)
func pace() -> float: return [0.5, 1.0, 1.6][int(opts.pace)]
func cost_of(l: Array) -> Array:
	var o := []
	for c in l: o.append([c[0], maxi(1, int(round(c[1] * pace())))])
	return o
func milestone(id: String) -> Dictionary:
	for m in DB.c.milestones: if m.id == id: return m
	return {}
func tier_open(t: int) -> bool:
	if t == 0: return true
	for m in DB.c.milestones: if m.tier == 0 and not done.has(m.id): return false
	if t <= 2: return true
	for p in DB.c.phases: if t in p.tiers.map(func(x): return int(x)): return phase >= int(p.n)
	return false
func grant(us: Array, title := "", desc := "") -> void:
	for u in us:
		unlocks[u] = true
		if u.begins_with("i:"): slots_n += int(u.substr(2)); inv.resize(slots_n)
	apply_perks(); unlocked.emit(us, title, desc); progress_changed.emit()
func apply_perks() -> void:
	if fac == null: return
	fac.sim.flag("groove", 1.6 if has("x:groove") else 1.0); fac.sim.flag("cad", 0.5 if has("x:chorus") else (0.35 if has("x:groove") else 0.25)); fac.sim.flag("overtone", 1.5 if has("x:overtone") else 1.0); fac.sim.flag("depot", 1.0 + depot_level); fac.sim.flag("free", 1.0 if opts.nopower else 0.0)
func deliver(i: String, n: int) -> int:
	var m := milestone(active)
	if m.is_empty(): return 0
	for c in cost_of(m.cost):
		if c[0] == i:
			var k: int = mini(mini(n, have(i)), c[1] - int(paid.get(i, 0)))
			if k > 0 and take(i, k): paid[i] = int(paid.get(i, 0)) + k; progress_changed.emit(); return k
	return 0
func ready_to_ship() -> bool:
	var m := milestone(active)
	if m.is_empty(): return false
	for c in cost_of(m.cost): if int(paid.get(c[0], 0)) < c[1]: return false
	return true
func finish_milestone() -> void:
	var m := milestone(active)
	if m.is_empty() or done.has(m.id): return
	done[m.id] = true; paid = {}; active = ""
	grant(m.unlocks, m.name, m.desc)
	for n in DB.c.milestones: if not done.has(n.id) and n.tier == m.tier: active = n.id; break
	event.emit("ms:" + m.id); progress_changed.emit()
	if m.tier == 0 and tier_open(1): event.emit("tier0")
func set_active(id: String) -> void:
	if done.has(id) or id == active: return
	for k in paid: give_or_drop(k, int(paid[k]))
	paid = {}; active = id; progress_changed.emit()
func phase_def() -> Dictionary: return DB.c.phases[phase] if phase < DB.c.phases.size() else {}
func deliver_phase(i: String, n: int) -> int:
	var p := phase_def()
	if p.is_empty(): return 0
	for c in cost_of(p.parts):
		if c[0] == i:
			var k: int = mini(mini(n, have(i)), c[1] - int(phase_paid.get(i, 0)))
			if k > 0 and take(i, k): phase_paid[i] = int(phase_paid.get(i, 0)) + k; progress_changed.emit(); return k
	return 0
func phase_ready() -> bool:
	var p := phase_def()
	if p.is_empty(): return false
	for c in cost_of(p.parts): if int(phase_paid.get(c[0], 0)) < c[1]: return false
	return true
func finish_phase() -> void:
	phase += 1; phase_paid = {}
	for m in DB.c.milestones: if active == "" and not done.has(m.id) and tier_open(int(m.tier)): active = m.id
	event.emit("phase:%d" % phase); progress_changed.emit()
func research_def(id: String) -> Dictionary:
	for r in DB.c.research: if r.id == id: return r
	return {}
func can_research(id: String) -> bool:
	var r := research_def(id); return not research.has(id) and researching.is_empty() and (r.pre == null or research.has(r.pre)) and can_pay(cost_of(r.cost))
func start_research(id: String) -> void:
	var r := research_def(id)
	if can_research(id) and pay(cost_of(r.cost)): researching = {"id": id, "t": float(r.time), "len": float(r.time)}; progress_changed.emit()

func known_builds(cat: String) -> Array:
	var o := []
	for b in DB.builds: if (cat == "" or DB.builds[b].cat == cat) and (has("b:" + b) or opts.get("all", false)): o.append(b)
	return o
func paint_ok(b: String) -> bool: return DB.builds[b].cat in ["production", "extraction", "power", "logistics", "special"]
func recipe_known(r: String) -> bool: return has("r:" + r) or opts.get("all", false)

var _tick := 0.0
var _auto := 0.0
func _process(dt: float) -> void:
	if fac == null or main == null or not main.playing or get_tree().paused: return
	play_time += dt; _tick -= dt; _auto += dt
	if not researching.is_empty():
		researching.t -= dt
		if researching.t <= 0.0:
			var r := research_def(researching.id); research[r.id] = true; researching = {}
			grant(r.unlocks, r.name, r.desc); event.emit("research:" + r.id)
	if _tick <= 0.0:
		_tick = 1.0
		depot_amt = {}
		for d in fac.sim.depot(): depot_amt[d[0]] = d[1]
		points += fac.sim.take_points()
		overtone_acc += fac.sim.take_overtones() * 6.0
		var gate := 1000.0 * pow(1.35, float(flags.get("ot_bought", 0)))
		if points >= gate: points -= gate; flags["ot_bought"] = int(flags.get("ot_bought", 0)) + 1; gain_overtone(1, "The Offertory rings")
		if overtone_acc >= overtone_goal: overtone_acc -= overtone_goal; overtone_goal *= 1.18; gain_overtone(1, "The Conductor hears it")
	if set_.auto > 0 and _auto > set_.auto * 60.0: _auto = 0.0; save("auto"); toast.emit("Autosaved", "", "note")
func gain_overtone(n: int, why: String) -> void:
	overtones += n; toast.emit("%s: +%d Overtone" % [why, n], "", "overtone"); event.emit("overtone"); progress_changed.emit()

# ---------------------------------------------------------------- files
func load_settings() -> void:
	var f := FileAccess.get_file_as_string("user://settings.json")
	var d = JSON.parse_string(f) if f != "" else null
	if d is Dictionary: for k in d: set_[k] = d[k]
	else: var hh := DisplayServer.screen_get_size().y; set_.scale = 1.0 if hh <= 1200 else (0.77 if hh <= 1600 else 0.5)   # a first guess by screen
func save_settings() -> void:
	var f := FileAccess.open("user://settings.json", FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(set_))
	settings_changed.emit()
const FIELDS := ["inv", "slots_n", "equip", "owned", "unlocks", "done", "active", "paid", "phase", "phase_paid", "research", "researching", "flags", "seen", "notes", "overtones", "overtone_goal", "overtone_acc", "points", "hp", "play_time", "deaths", "hotbar", "stats", "opts", "depot_level"]
func save(to := "") -> void:
	if to == "": to = slot
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var d := {"v": 1}
	for f in FIELDS: d[f] = get(f)
	d["when"] = Time.get_datetime_string_from_system(false, true); d["slot"] = slot
	d["main"] = main.save_state(); d["fac"] = fac.save_state()
	var f := FileAccess.open(SAVE_DIR + to + ".tmp", FileAccess.WRITE)
	if f == null: toast.emit("Could not write the save", "", "warn"); return
	var raw := JSON.stringify(d).to_utf8_buffer()
	var head := JSON.stringify({"n": raw.size(), "when": d.when, "time": play_time, "phase": phase, "tier": top_tier(), "passive": opts.passive})
	f.store_line(head); f.store_buffer(raw.compress(FileAccess.COMPRESSION_ZSTD)); f.close()
	DirAccess.rename_absolute(SAVE_DIR + to + ".tmp", SAVE_DIR + to + ".kdn")
func top_tier() -> int:
	var t := 0
	for m in DB.c.milestones: if done.has(m.id): t = maxi(t, int(m.tier))
	return t
const VERSION := "1.0.1"
func _js(t: String) -> Variant: var j := JSON.new(); return j.data if j.parse(t) == OK else null
func saves() -> Array:
	var o := []
	for f in DirAccess.get_files_at(SAVE_DIR) if DirAccess.dir_exists_absolute(SAVE_DIR) else []:
		if f.ends_with(".kdn"):
			var h := FileAccess.open(SAVE_DIR + f, FileAccess.READ); var j = _js(h.get_line()) if h else null
			if j is Dictionary and j.has("when") and j.has("n"): j["id"] = f.trim_suffix(".kdn"); o.append(j)
	o.sort_custom(func(a, b): return a.when > b.when); return o
func read_save(id: String) -> Dictionary:
	var f := FileAccess.open(SAVE_DIR + id + ".kdn", FileAccess.READ)
	if f == null: return {}
	var h = _js(f.get_line()); if not h is Dictionary or int(h.get("n", 0)) <= 0: return {}
	var b := f.get_buffer(f.get_length() - f.get_position())
	if b.size() < 8 or b.decode_u32(0) != 0xFD2FB528: return {}          # not Zstandard: cut short or overwritten
	var d = _js(b.decompress(int(h.n), FileAccess.COMPRESSION_ZSTD).get_string_from_utf8()); return d if d is Dictionary and d.has("main") and d.has("fac") else {}
func apply_save(d: Dictionary) -> void:
	for f in FIELDS: if d.has(f): set(f, d[f])
	for s in inv: if s: s.n = int(s.n)
	for k in ["slots_n", "phase", "overtones", "deaths", "depot_level"]: set(k, int(get(k)))
	for k in paid: paid[k] = int(paid[k])
	inv.resize(slots_n); new_game = false; slot = d.get("slot", "slot1")
	inv_changed.emit(); progress_changed.emit()
