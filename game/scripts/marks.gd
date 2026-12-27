class_name Marks extends Node3D
## Everything placed by hand: deposits, ruins, wrecks, graves, logs, crates and Held Notes.
var data := {}
var nodes_mi := []
var items := {}        # key -> Node3D for things that can be picked up
var gates := []
var _shapes := {}
var _grid := {}        # cell -> [spec]
var _live := {}
var _t := 0.0
const LAY_THING := 16
const DEP := {"raw_quartz": "dep_crystal", "cantite": "dep_crystal", "iridine": "dep_crystal", "crude": "dep_seep", "stillwater": "", "geyser": "dep_vent", "nitrogen": "dep_vent", "murmur": "dep_vent", "mycel": "dep_mat"}

func load_data() -> void: data = JSON.parse_string(FileAccess.get_file_as_string("res://data/marks.json"))
func clear(k: KWorld) -> void:
	for s in data.sites:
		var r := 7.0
		for p in s.props: r = maxf(r, Vector2(p[1], p[2]).length() + 5.0)
		k.add_clear(s.x, s.z, minf(r, 70.0))
	for n in DB.layout.nodes: k.add_clear(n.x, n.z, 7.5)
func setup() -> void:
	var w := G.world
	for i in DB.layout.nodes.size():
		var n = DB.layout.nodes[i]; var m: String = DEP.get(n.res, "dep_ore"); if m == "": continue
		var mi := MeshInstance3D.new(); mi.mesh = DB.meshes[m]; var s: float = [0.8, 1.0, 1.25][int(n.p)]; mi.position = Vector3(n.x, w.h(n.x, n.z), n.z); mi.rotation.y = fposmod(n.x * 1.7 + n.z, TAU); mi.scale = Vector3.ONE * s; mi.visibility_range_end = 900.0; mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var om := DB.ore_mats(n.res); var sl: Array = DB._slots.get(m, [])
		for q in sl.size(): if om.has(sl[q]): mi.set_surface_override_material(q, om[sl[q]])
		add_child(mi); nodes_mi.append(mi)
		if n.res in ["cantite", "murmur"]: var l := OmniLight3D.new(); l.light_color = Color("40ffd0") if n.res == "cantite" else Color("a060ff"); l.omni_range = 14.0; l.light_energy = 2.5; l.position.y = 2.5; l.distance_fade_enabled = true; l.distance_fade_begin = 150.0; mi.add_child(l)
		if n.res in ["geyser", "nitrogen", "murmur"]: _steam(mi, {"geyser": Color(0.9, 0.95, 1, 0.12), "nitrogen": Color(0.75, 0.88, 1, 0.10), "murmur": Color(0.6, 0.3, 1.0, 0.14)}[n.res])
	for s in data.sites:
		var gy := w.h(s.x, s.z)
		for p in s.props: _add_spec(Vector3(s.x + p[1], 0, s.z + p[2]), {"t": "prop", "m": p[0], "yaw": deg_to_rad(p[3]), "s": float(p[4]), "dy": float(p[5]), "site": s.id})
		if s.log: _item("log:" + s.log, Vector3(s.x + 3.2, 0, s.z + 3.6), "reedlog")
		if s.crates.size() > 0: _item("crate:" + s.id, Vector3(s.x - 3.4, 0, s.z + 4.4), "lootcrate")
		if data.graves.has(s.id):
			var g: Array = data.graves[s.id]
			for i in g.size(): var a := 0.6 + i * 0.42; var r := 7.0 + i * 1.1; _item("grave:%d" % int(g[i]), Vector3(s.x + sin(a * 1.9) * r, 0, s.z + cos(a * 1.9) * r), "grave")
	for i in data.notes.size(): _item("note:%d" % i, Vector3(data.notes[i][0], 0, data.notes[i][1]), "note")
func _steam(n: Node3D, c: Color) -> void:
	var g := GPUParticles3D.new(); g.amount = 26; g.lifetime = 4.0; g.preprocess = 4.0; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 9.0; m.initial_velocity_min = 2.5; m.initial_velocity_max = 4.5; m.gravity = Vector3(0.4, 0.3, 0.1); m.scale_min = 2.0; m.scale_max = 5.0; m.damping_min = 0.4; m.damping_max = 0.8
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 0)); gr.add_point(0.2, Color(1, 1, 1, 1)); gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0)); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt; g.process_material = m; g.draw_pass_1 = G.atmos._quad(c, Vector2(1.2, 1.2)); g.visibility_aabb = AABB(Vector3(-8, -2, -8), Vector3(16, 24, 16)); g.visibility_range_end = 260.0; n.add_child(g)
func _item(key: String, p: Vector3, m: String) -> void:
	if G.flags.has("took:" + key) and not key.begins_with("grave") and not key.begins_with("log"): return
	_add_spec(p, {"t": "item", "m": m, "key": key, "yaw": fposmod(p.x * 3.1, TAU), "s": 1.0, "dy": 0.0})
func _add_spec(p: Vector3, d: Dictionary) -> void:
	d["x"] = p.x; d["z"] = p.z; var c := Vector2i(floori(p.x / 128.0), floori(p.z / 128.0))
	if not _grid.has(c): _grid[c] = []
	_grid[c].append(d)
func _process(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or G.world == null or data.is_empty(): return
	_t = 0.4; var f := G.world.focus; var c := Vector2i(floori(f.x / 128.0), floori(f.z / 128.0)); var budget := 14
	for cell in _grid:
		var big := false; var d := Vector2(cell - c).length()
		for i in _grid[cell].size():
			var s: Dictionary = _grid[cell][i]; var far: float = 40.0 if s.m == "fermata" else (12.0 if s.t == "prop" else (3.0 if s.m != "note" else 5.0)); var on: bool = s.has("n") and is_instance_valid(s.n)
			if d <= far and not on and budget > 0 and not s.get("gone", false): _spawn(s); budget -= 1
			elif d > far + 1.0 and on: s.n.queue_free(); s.erase("n")
func _spawn(s: Dictionary) -> void:
	var m: Mesh = DB.meshes[s.m]; var y := G.world.h(s.x, s.z); var n: Node3D
	if s.t == "prop":
		var ext = minf(m.get_aabb().size.x, 16.0) * 0.3 * s.s; for q in [Vector2(ext, 0), Vector2(-ext, 0), Vector2(0, ext), Vector2(0, -ext)]: y = minf(y, G.world.h(s.x + q.x, s.z + q.y) + 0.35)
		n = StaticBody3D.new(); n.collision_layer = 1; n.collision_mask = 0; n.set_meta("ruin", s.m)
		if not _shapes.has(s.m): _shapes[s.m] = m.create_trimesh_shape()
		var cs := CollisionShape3D.new(); cs.shape = _shapes[s.m]; cs.scale = Vector3.ONE * s.s; n.add_child(cs)
		if s.m == "gate_door": gates.append(n); s["closed_y"] = y; if G.flags.has("gates"): y -= 23.0 * s.s
		if s.m == "wreck_pod" and s.site == "pod": _smoke(n)
	else: n = _thing(s)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.scale = Vector3.ONE * s.s; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; n.add_child(mi); add_child(n); s["n"] = n; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mi.set_instance_shader_parameter("st", Vector4(0, 1, 1, 0)); mi.set_instance_shader_parameter("paint", Color("c8b89a"))
	n.position = Vector3(s.x, y + s.dy, s.z); n.rotation.y = s.yaw
	if s.m == "note": var l := OmniLight3D.new(); l.light_color = Color("50ffd8"); l.omni_range = 7.0; l.light_energy = 1.8; l.position.y = 1.0; n.add_child(l); var tw := mi.create_tween().set_loops(); tw.tween_property(mi, "rotation:y", TAU, 9.0).as_relative()
	if s.m == "fermata": n.add_child(_disc())
func _smoke(n: Node3D) -> void: _steam(n, Color(0.12, 0.11, 0.11, 0.25))
func _thing(s: Dictionary) -> Area3D:
	var a := Area3D.new(); a.collision_layer = LAY_THING; a.collision_mask = 0; var cs := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = {"note": Vector3(1.8, 2.0, 1.8), "grave": Vector3(1.4, 2.2, 1.2), "lootcrate": Vector3(1.9, 1.4, 1.4)}.get(s.m, Vector3(0.9, 1.5, 0.9)); cs.shape = b; cs.position.y = b.size.y * 0.5; a.add_child(cs)
	var k: String = s.key; var id := k.get_slice(":", 1)
	match k.get_slice(":", 0):
		"note": a.set_meta("act", {"verb": "Take", "name": "Held Note", "fn": func(): _take(s); G.notes[id] = true; G.audio.at("note", a.global_position, 0.0, pow(2.0, [0, 2, 4, 7, 9, 12][int(id) % 6] / 12.0)); G.gain_overtone(1, "Held Note %d of %d" % [G.notes.size(), data.notes.size()]); G.event.emit("note")})
		"log": a.set_meta("act", {"verb": "Listen", "name": "Reed Log", "fn": func(): G.story.log_play(id)})
		"crate": a.set_meta("act", {"verb": "Open", "name": "Sealed Crate", "hold": 0.8, "fn": func(): _open(s, id)})
		"grave": a.set_meta("act", {"verb": "Read", "name": "Marker %s" % _num(int(id)), "fn": func(): G.story.grave(int(id))})
	return a
func _disc() -> Area3D:
	var a := Area3D.new(); a.collision_layer = LAY_THING; a.collision_mask = 0; var cs := CollisionShape3D.new(); var b := CylinderShape3D.new(); b.radius = 7.0; b.height = 4.0; cs.shape = b; cs.position.y = 2.0; a.add_child(cs)
	a.set_meta("act", {"verb": "Stand", "name": "The Fermata", "hold": 1.6, "fn": func(): G.story.at_disc()}); return a
func _num(n: int) -> String: return "%02d" % n
func _take(s: Dictionary) -> void: G.flags["took:" + s.key] = true; s["gone"] = true; s.n.queue_free(); s.erase("n")
func _open(s: Dictionary, id: String) -> void:
	for q in data.sites: if q.id == id: for c in q.crates: G.give_or_drop(c[0], int(c[1])); G.toast.emit("+%d  %s" % [int(c[1]), DB.item_name(c[0])], c[0], "item")
	G.audio.at("crate", s.n.global_position); _take(s); G.event.emit("crate")
func secrets(p: Vector3, r: float) -> Array:
	var o := []
	for cell in _grid: for s in _grid[cell]:
		if s.t != "item" or s.get("gone", false) or s.m == "grave": continue
		if s.m == "note" and not G.has("x:codex2"): continue
		if s.m == "reedlog" and G.seen.has(s.key): continue
		if Vector2(s.x - p.x, s.z - p.z).length() < r: o.append([Vector3(s.x, G.world.h(s.x, s.z) + 1.4, s.z), {"note": "Held Note", "reedlog": "Reed Log", "lootcrate": "Sealed Crate"}[s.m]])
	return o
func node_at(p: Vector3, r: float) -> int:
	for i in DB.layout.nodes.size(): var n = DB.layout.nodes[i]; if absf(n.x - p.x) < r and absf(n.z - p.z) < r and Vector2(n.x - p.x, n.z - p.z).length() < r: return i
	return -1
func struck(b: Node, good: bool) -> void:
	var m: String = b.get_meta("ruin"); var pit := {"ruin_bell": 0.5, "ruin_pillar": 0.8, "ruin_stele": 0.67, "ruin_arch": 0.6, "ruin_disc": 0.75, "fermata": 0.35}.get(m, 1.0); G.audio.at("bell", b.global_position, 0.0 if good else -8.0, pit)
	if good: G.event.emit("rung:" + m)
func site_near(p: Vector3, r := 34.0) -> Dictionary:
	for s in data.sites: if Vector2(s.x - p.x, s.z - p.z).length() < (r if s.id != "fermata" else 90.0): return s
	return {}
func site(id: String) -> Dictionary:
	for s in data.sites: if s.id == id: return s
	return {}
func open_gates(now := false) -> void:
	G.flags["gates"] = true
	for g in gates: if is_instance_valid(g): var y: float = g.position.y - 36.0; if now: g.position.y = y
	if not now: for g in gates: if is_instance_valid(g): var tw := create_tween(); tw.tween_property(g, "position:y", g.position.y - 36.0, 14.0).set_trans(Tween.TRANS_SINE); G.audio.at("gate", g.global_position)
