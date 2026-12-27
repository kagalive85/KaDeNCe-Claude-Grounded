class_name Factory extends Node3D
## The factory you can see and touch. KSim does the sums, this keeps meshes, collision and lights in step.
var sim: KSim
var nodes := {}          # id -> {b, root, mi, body, phase, st, pts, paint}
var wires := {}          # "a:b" -> MeshInstance3D
var item_mm: Array[RID] = []
var _mmi := []
var used_nodes := {}     # ore node index -> building id
var _shapes := {}
var _tops := {}
var _slow := 0.0
var _slow_i := 0
var trains := {}
var drones := {}
var near := []
var paint_now := "b8603a"
const PAINT := {"production": "c26a35", "extraction": "b08a3c", "power": "4a6e78", "logistics": "6a6f78", "transport": "7a4a52", "special": "cfc6b4", "structure": "8a867e", "decor": "3c4046"}
var _lamps := {}

func setup() -> void:
	sim = KSim.new(); sim.setup(FileAccess.get_file_as_string("res://data/content.json"))
	var rids: Array[RID] = []
	for id in DB.items:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D
		if DB.item_mesh.has(id): mm.mesh = DB.item_mesh[id]
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3(-5000, -500, -5000), Vector3(10000, 2000, 10000)); mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; add_child(mi); _mmi.append(mi)
		rids.append(mm.get_rid())
	sim.set_item_meshes(rids)

# ---------------------------------------------------------------- shapes
func kind(b: String) -> String: return DB.builds[b].kind
func mesh_of(b: String) -> Mesh: return DB.meshes.get({"lift3": "lift1"}.get(b, b), DB.meshes.crate)
func shape_of(b: String) -> Array:
	if not _shapes.has(b):
		var d = DB.builds[b]; var m := mesh_of(b)
		if d.kind in ["floor", "wall", "roof"] and b not in ["doorway", "gate"]:
			var bx := BoxShape3D.new(); var t: float = 0.7 if d.kind == "roof" else (0.4 if d.kind == "wall" else d.size[1])
			bx.size = Vector3(d.size[0], d.size[2] if d.kind != "roof" else 0.7, d.size[1] if d.kind != "wall" else 0.4); _shapes[b] = [bx, Vector3(0, d.size[2] * 0.5 if d.kind != "roof" else 0.45, 0)]
		elif d.kind == "ramp":
			var cx := ConvexPolygonShape3D.new(); var h: float = d.size[2]; cx.points = PackedVector3Array([Vector3(-4, 0, 4), Vector3(4, 0, 4), Vector3(-4, 0, -4), Vector3(4, 0, -4), Vector3(-4, h, -4), Vector3(4, h, -4)]); _shapes[b] = [cx, Vector3.ZERO]
		elif d.kind == "stairs":
			var cx := ConvexPolygonShape3D.new(); cx.points = PackedVector3Array([Vector3(-3.9, 0, 4), Vector3(3.9, 0, 4), Vector3(-3.9, 0, -4), Vector3(3.9, 0, -4), Vector3(-3.9, 4, -4), Vector3(3.9, 4, -4)]); _shapes[b] = [cx, Vector3.ZERO]
		else: _shapes[b] = [m.create_trimesh_shape(), Vector3.ZERO]
	return _shapes[b]
func top_of(b: String) -> Vector3:
	if not _tops.has(b):
		var d = DB.builds[b]; var m := mesh_of(b)
		if d.kind == "pole": _tops[b] = Vector3(0, d.size[2] - 0.2, 0)
		elif d.kind == "switch": _tops[b] = Vector3(0, 2.8, 0)
		else:
			var tm := m.generate_triangle_mesh(); var best := Vector3(0, minf(d.size[2], 6.0), 0)
			var hit = tm.intersect_ray(Vector3(d.size[0] * 0.3, 60, 0), Vector3.DOWN)
			if hit and hit.has("position"): best = hit.position
			_tops[b] = best
	return _tops[b]
func wire_point(id: int) -> Vector3:
	var n = nodes[id]; return n.root.global_transform * top_of(n.b)
func paint_of(b: String) -> Color: return Color(PAINT.get(DB.builds[b].cat, "8a8a8a")) if b not in ["hub", "plumb"] else Color("d8cdb8")

# ---------------------------------------------------------------- add / remove
func add(b: String, pos: Vector3, yaw: float, node := -1, paint := "", recipe := "") -> int:
	var item := ""; var rate := 1.0
	if node >= 0: var nd = DB.layout.nodes[node]; item = _node_item(nd.res); rate = [0.5, 1.0, 2.0][int(nd.p)]; used_nodes[node] = -1
	elif kind(b) == "pump": item = "stillwater" if G.world.liquid_at(pos.x, pos.z) == "stillwater" else "water"
	var id := sim.add(b, pos, yaw, node, item, rate)
	if node >= 0: used_nodes[node] = id
	if recipe != "": sim.set_recipe(id, recipe)
	_make(id, b, pos, yaw, paint); return id
func _node_item(res: String) -> String: return {"geyser": ""}.get(res, res)
func add_path(b: String, src: int, sp: int, dst: int, dp: int, pts: PackedVector3Array) -> int:
	var id := sim.add_path(b, src, sp, dst, dp, pts); _make_path(id, b, pts); return id
func _body(root: Node3D, id: int, sh: Shape3D, at: Vector3, layer := 2) -> StaticBody3D:
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = sh; cs.position = at; sb.collision_layer = layer; sb.collision_mask = 0; sb.add_child(cs); sb.set_meta("fid", id); root.add_child(sb); return sb
func _make(id: int, b: String, pos: Vector3, yaw: float, paint := "") -> void:
	var r := Node3D.new(); r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(r); r.position = pos; r.rotation.y = yaw
	var mi := MeshInstance3D.new(); mi.mesh = mesh_of(b); r.add_child(mi); mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if kind(b) in ["floor", "wall", "roof", "ramp", "pillar"] else GeometryInstance3D.GI_MODE_DISABLED
	var c := paint_of(b) if paint == "" else Color(paint); mi.set_instance_shader_parameter("paint", c)
	mi.set_instance_shader_parameter("st", Vector4(0, 0, 1, 0))
	var sz: float = maxf(DB.builds[b].size[0], DB.builds[b].size[2]); mi.visibility_range_end = clampf(sz * 260.0, 500.0, 4500.0)
	var sh := shape_of(b); var bd := _body(r, id, sh[0], sh[1])
	var n := {"b": b, "root": r, "mi": mi, "body": bd, "phase": randf() * 4.0 if false else 0.0, "st": Vector4(0, 0, 1, 0), "paint": paint, "act": 0.0, "yaw": yaw}
	nodes[id] = n
	var d = DB.builds[b]
	if d.kind == "light": _lamp(n, b)
	if d.kind == "relay" and pos.y - G.world.h(pos.x, pos.z) > 0.6: _leg(n, pos)
	elif d.kind in ["machine", "gen", "container", "sink", "battery", "depot", "station", "hub", "plumb", "conductor", "desk", "bench", "workshop", "drone", "platform", "fplatform", "tank", "geo"]: _plinth(n, b, pos, yaw)
	if d.kind == "drone": _drone(id, n)
	if d.kind == "sign": _sign(id)
	if d.kind == "hub": _hub_dress(n)
	if d.kind == "slipend": pass
func _plinth(n: Dictionary, b: String, pos: Vector3, yaw: float) -> void:
	## Machines set on a slope stand on a poured footing instead of hovering.
	var d: Dictionary = DB.builds[b]; var sx: float = d.size[0] * 0.5; var sz: float = d.size[1] * 0.5; var ba := Basis(Vector3.UP, yaw); var lo := pos.y
	for q in [Vector3(-sx, 0, -sz), Vector3(sx, 0, -sz), Vector3(-sx, 0, sz), Vector3(sx, 0, sz)]: var w: Vector3 = pos + ba * q; lo = minf(lo, G.world.h(w.x, w.z))
	var drop := pos.y - lo
	if drop < 0.25 or drop > 7.0: return
	var m := MeshInstance3D.new(); var bx := BoxMesh.new(); bx.size = Vector3(sx * 2.0 + 0.3, drop + 0.6, sz * 2.0 + 0.3); m.mesh = bx; m.material_override = DB.mach_mat("conc"); m.position.y = -(drop + 0.6) * 0.5 + 0.02; n.root.add_child(m)
func _leg(n: Dictionary, pos: Vector3) -> void:
	var g := G.world.h(pos.x, pos.z); var q := PhysicsRayQueryParameters3D.create(pos + Vector3.DOWN * 0.3, pos + Vector3.DOWN * 60.0, 3); var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit: g = hit.position.y
	var l := pos.y - g
	if l < 0.4: return
	var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.13; cy.bottom_radius = 0.17; cy.height = l + 0.3; cy.radial_segments = 10; m.mesh = cy; m.material_override = DB.mach_mat("steel"); m.position.y = -l * 0.5; n.root.add_child(m)
func _lamp(n: Dictionary, b: String) -> void:
	var l: Light3D
	if b == "flood": l = SpotLight3D.new(); l.spot_range = 48.0; l.spot_angle = 46.0; l.position = Vector3(0, 8.4, 0.5); l.rotation = Vector3(deg_to_rad(-52), PI, 0); l.light_energy = 22.0; l.shadow_enabled = true
	else: l = OmniLight3D.new(); l.omni_range = 20.0 if b == "lamp" else 10.0; l.position = Vector3(0, 4.4, 0.8) if b == "lamp" else Vector3(0, 0.6, 0); l.light_energy = 5.0 if b == "lamp" else 2.6; l.omni_attenuation = 1.4
	l.light_color = Color("ffc88a") if b != "glowjar" else Color("ffb050"); l.distance_fade_enabled = true; l.distance_fade_begin = 90.0; l.distance_fade_length = 30.0; l.distance_fade_shadow = 40.0; l.light_volumetric_fog_energy = 1.6; n.root.add_child(l); n["light"] = l
func _sign(id: int) -> void:
	var n = nodes[id]; if n.has("label"): n.label.text = sim.info(id).get("tag", ""); return
	var l := Label3D.new(); l.text = sim.info(id).get("tag", ""); l.font = UI.font("head") if ResourceLoader.exists("res://assets/fonts/head.ttf") else null; l.font_size = 96; l.pixel_size = 0.005; l.position = Vector3(0, 2.1, 0.14); l.modulate = Color("ffd9a0"); l.outline_size = 0; l.width = 720; l.autowrap_mode = TextServer.AUTOWRAP_WORD; l.shaded = false; n.root.add_child(l); n["label"] = l
func _hub_dress(n: Dictionary) -> void:
	for p in [Vector3(-3.0, 4.2, 5.0), Vector3(3.4, 3.4, -1.0)]:
		var l := OmniLight3D.new(); l.omni_range = 13.0; l.light_energy = 2.4; l.light_color = Color("ffbf80"); l.position = p; l.distance_fade_enabled = true; l.distance_fade_begin = 120.0; n.root.add_child(l)
func _make_path(id: int, b: String, pts: PackedVector3Array) -> void:
	var k := kind(b); var r := Node3D.new(); r.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(r); r.position = pts[0]
	var n := {"b": b, "root": r, "pts": pts, "phase": 0.0, "st": Vector4.ZERO, "paint": "", "act": 0.0}
	if k == "lift": _lift_mesh(n, b, pts); n["body"] = _body(r, id, n.shape, Vector3.ZERO); nodes[id] = n; return
	var am := path_mesh(k, b, pts); var mi := MeshInstance3D.new(); mi.mesh = am; r.add_child(mi); n["mi"] = mi
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; mi.visibility_range_end = 1400.0 if k != "rail" else 3500.0
	if k == "belt": mi.set_instance_shader_parameter("paint", Color(["7a7468", "8a7a52", "8a5a3a", "4a6e78", "6a5a8a"][int(b.substr(4)) - 1])); mi.set_instance_shader_parameter("st", Vector4(0, 1, 1, 0))
	else: mi.set_instance_shader_parameter("paint", Color("8a5a3a") if b == "pipe1" else Color("4a6e78"))
	if k == "slip": n["body"] = _body(r, id, am.create_trimesh_shape(), Vector3.ZERO, 32)
	else: n["body"] = _body(r, id, am.create_trimesh_shape(), Vector3.ZERO)
	nodes[id] = n
func path_mesh(k: String, b: String, pts: PackedVector3Array) -> ArrayMesh:
	var am := ArrayMesh.new(); var s := KSim.extrude(k, pts); var mats := {"belt": ["beltm", "paint"], "pipe": ["copper" if b != "pipe2" else "paint", "brass" if b != "pipe2" else "steel"], "rail": ["steel", "conc"], "slip": ["tubeglass", "brass"]}.get(k, ["rubber", "rubber"])
	for i in s.size():
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s[i])
		var m: String = mats[i]; am.surface_set_material(i, _belt_mat(b) if m == "beltm" else (DB.cached("tubeglass", func(): return DB.sm("mglass", {"tint": Color("6ab0b0"), "alpha": 0.22, "plain": 1.0})) if m == "tubeglass" else DB.path_mat(m)))
	return am
func _belt_mat(b: String) -> Material:
	return DB.cached("belt:" + b, func(): return DB.sm("belt", {"ta": DB.tex("metal_a.res"), "tn": DB.tex("metal_n.res"), "speed": float(DB.builds[b].param) / 60.0 * 1.2}))
func _lift_mesh(n: Dictionary, b: String, pts: PackedVector3Array) -> void:
	# pts: start, start column, end column, end
	var a: Vector3 = pts[1]; var e: Vector3 = pts[pts.size() - 2]; var o: Vector3 = pts[0]; var lo := a if a.y < e.y else e; var hh := absf(e.y - a.y)
	var up := e.y > a.y
	for q in [[pts[0], a], [pts[pts.size() - 1], e]]:
		var m := MeshInstance3D.new(); m.mesh = DB.meshes.lift1; m.position = q[1] - o + Vector3(0, -1.0, 0); var d: Vector3 = q[0] - q[1]; d.y = 0.0
		if d.length() > 0.01: m.rotation.y = atan2(d.x, d.z)
		m.set_instance_shader_parameter("paint", paint_of(b)); m.set_instance_shader_parameter("st", Vector4(0, 1, 1, 0)); n.root.add_child(m)
	var s := MeshInstance3D.new(); s.mesh = DB.meshes.lift_shaft; s.position = lo - o + Vector3(0, 0.6, 0); s.scale.y = maxf(hh - 0.6, 0.1); s.set_instance_shader_parameter("paint", paint_of(b)); s.set_instance_shader_parameter("st", Vector4(0, 1.0 if up else -1.0, 1, 0)); n.root.add_child(s); n["mi"] = s
	var bx := BoxShape3D.new(); bx.size = Vector3(1.9, hh + 2.2, 1.9); n["shape"] = bx; n["shape_at"] = lo - o + Vector3(0, hh * 0.5, 0)
	# collision shape is centred on the column
	var cp := ConvexPolygonShape3D.new(); var c: Vector3 = lo - o; var p := PackedVector3Array()
	for x in [-0.95, 0.95]:
		for z in [-0.95, 0.95]: p.append(c + Vector3(x, -1.0, z)); p.append(c + Vector3(x, hh + 1.2, z))
	cp.points = p; n["shape"] = cp

func remove(id: int) -> Array:
	## Returns what was inside, plus the price of the thing itself.
	if not nodes.has(id): return []
	var n = nodes[id]; var back := []
	for c in sim.contents(id): back.append([c[0], int(c[1])])
	var inf := sim.info(id)
	for l in wires.keys():
		var ab: PackedStringArray = l.split(":")
		if int(ab[0]) == id or int(ab[1]) == id: wires[l].queue_free(); wires.erase(l); back.append(["cable", 1])
	var cost: Array = DB.builds[n.b].cost
	if n.has("pts"): var k := path_units(n.pts); for c in cost: back.append([c[0], int(c[1]) * k])
	else: for c in cost: back.append([c[0], int(c[1])])
	if inf.get("node", -1) >= 0: used_nodes.erase(int(inf.node))
	if drones.has(id): drones[id].queue_free(); drones.erase(id)
	sim.remove(id); n.root.queue_free(); nodes.erase(id); near.erase(id); return back
func path_units(pts: PackedVector3Array) -> int:
	var l := 0.0
	for i in range(1, pts.size()): l += pts[i].distance_to(pts[i - 1])
	return maxi(1, int(ceil(l / 2.0)))
func upgrade(id: int, b: String) -> void:
	sim.upgrade(id, b); var n = nodes[id]
	if n.has("pts"): var pts = n.pts; n.root.queue_free(); nodes.erase(id); _make_path(id, b, pts)
	else: var p: Vector3 = n.root.position; var pa: String = n.paint; n.root.queue_free(); nodes.erase(id); _make(id, b, p, n.yaw, pa)
	near.erase(id)
func paint(id: int, c: String) -> void:
	var n = nodes[id]; n.paint = c
	if n.has("mi"): n.mi.set_instance_shader_parameter("paint", Color(c) if c != "" else paint_of(n.b))

# ---------------------------------------------------------------- wires
const WIRE_CAP := {"pole": -1, "switch": -1}
func wire_cap(id: int) -> int:
	var b: String = nodes[id].b; var d = DB.builds[b]; return int(d.param) if d.kind in ["pole", "switch"] else 2
func can_wire(id: int) -> bool:
	if not nodes.has(id) or nodes[id].has("pts"): return false
	var d = DB.builds[nodes[id].b]; return (d.power != 0.0 or d.kind in ["pole", "switch", "battery"]) and sim.line_count(id) < wire_cap(id)
func wire_range(a: int, b: int) -> float:
	var r := func(i): return {"tower": 140.0, "pole2": 55.0}.get(nodes[i].b, 40.0)
	return minf(r.call(a), r.call(b)) if nodes[a].b == "tower" and nodes[b].b == "tower" else maxf(minf(r.call(a), 60.0), minf(r.call(b), 60.0))
func wire(a: int, b: int) -> bool:
	if not sim.line(a, b): return false
	_wire_mesh(a, b); G.audio.at("wire", wire_point(b)); return true
func wire_curve(p: Vector3, q: Vector3) -> PackedVector3Array:
	var o := PackedVector3Array(); var l := p.distance_to(q); var sag := l * 0.045 + 0.1
	for i in 13: var t := i / 12.0; var v := p.lerp(q, t); v.y -= sag * 4.0 * t * (1.0 - t); o.append(v)
	return o
func _wire_mesh(a: int, b: int) -> void:
	if not nodes.has(a) or not nodes.has(b): return
	var pts := wire_curve(wire_point(a), wire_point(b)); var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, KSim.extrude("wire", pts)[0]); am.surface_set_material(0, DB.path_mat("rubber"))
	var m := MeshInstance3D.new(); m.mesh = am; m.position = pts[0]; m.visibility_range_end = 600.0; m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(m); wires["%d:%d" % [a, b]] = m
func unwire(id: int) -> void:
	for l in wires.keys():
		var ab: PackedStringArray = l.split(":")
		if int(ab[0]) == id or int(ab[1]) == id: sim.unline(int(ab[0]), int(ab[1])); wires[l].queue_free(); wires.erase(l); G.add("cable", 1, true)

# ---------------------------------------------------------------- per frame
func _process(dt: float) -> void:
	if sim == null or G.main == null or not G.main.playing: return
	sim.tick(minf(dt, 0.1))
	var cp := G.world.focus
	sim.draw_items(cp, 90.0 if G.set_.quality > 0 else 55.0)
	var bps: float = G.atmos.bpm / 60.0
	for id in near:
		var n = nodes.get(id)
		if n == null or not n.has("mi"): continue
		n.act = lerpf(n.act, 1.0 if n.st.x == 1.0 else 0.0, 1.0 - exp(-dt * 2.0))
		n.phase = fposmod(n.phase + dt * bps * n.act * n.rate, 256.0)
		n.mi.set_instance_shader_parameter("st", Vector4(n.phase, n.act, n.st.x, n.fill))
		if n.has("light"): n.light.visible = n.st.x != 4.0 or n.b == "glowjar"
	_slow -= dt
	if _slow <= 0.0: _slow = 0.25; _refresh(cp)
	_trains(dt); _drones(dt)
func _refresh(cp: Vector3) -> void:
	near.clear()
	var far: bool = _slow_i % 4 == 0; _slow_i += 1
	for id in nodes:
		var n = nodes[id]
		if n.has("pts"): continue
		var d: float = n.root.position.distance_squared_to(cp)
		if d < 130.0 * 130.0:
			var st: Vector4 = sim.state(id); n.st = st; n["cad"] = st.y
			var kd: String = DB.builds[n.b].kind; n["fill"] = st.z; n["rate"] = 1.0
			if kd in ["battery", "tank", "container"]:
				var inf := sim.info(id); n.st.x = 1.0; n["fill"] = (inf.get("charge", 0.0) / maxf(inf.get("charge_cap", 1.0), 1.0)) if kd == "battery" else ((inf.get("vol", 0.0) / maxf(inf.get("vcap", 1.0), 1.0)) if kd == "tank" else float(inf.get("slots", []).size()) / maxf(inf.get("cap", 1), 1))
			elif kd in ["machine", "miner", "gen"]: n.rate = clampf(float(n.get("tempo", 120.0)) / 120.0, 0.5, 2.5)
			elif DB.builds[n.b].power == 0.0 and kd != "pole": n.st.x = 1.0
			near.append(id)
		elif far and d < 700.0 * 700.0 and n.has("mi"):
			var st: Vector4 = sim.state(id)
			if st.x != n.st.x: n.st = st; n.mi.set_instance_shader_parameter("st", Vector4(n.phase, 0.0, st.x, st.z))
	_lampf()
## Work lights: the two dozen nearest running machines spill warm light on the ground after dark.
const GLOW := {"crucible": "ff7a30", "foundry": "ff7a30", "kiln": "ff8a40", "burner": "ff8a40", "steamer": "ffa050", "collider": "70e0ff", "choir": "8affe0", "attune": "8affe0", "confluence": "8ad0ff", "pile": "90ffd0", "dynamo": "8affe0", "lithograph": "ffd890"}
var _pool: Array[OmniLight3D] = []
func _lampf() -> void:
	var night: float = clampf((G.atmos.night - 0.05) * 1.4, 0.0, 1.0); var want := []
	if night > 0.0:
		var cp := G.world.focus
		for id in near:
			var n = nodes[id]; var kd: String = DB.builds[n.b].kind
			if kd in ["machine", "miner", "gen", "geo", "pump", "well", "drone", "station", "platform", "fplatform", "conductor", "mast", "sink", "container", "depot", "desk", "workshop", "battery"]: want.append([n.root.position.distance_squared_to(cp), id])
		want.sort_custom(func(a, b): return a[0] < b[0])
	while _pool.size() < mini(want.size(), 24):
		var l := OmniLight3D.new(); l.omni_attenuation = 1.3; l.light_energy = 0.0; l.light_volumetric_fog_energy = 1.4; l.light_specular = 0.6; add_child(l); _pool.append(l)
	for i in _pool.size():
		var l := _pool[i]
		if i >= want.size(): l.visible = false; continue
		var n = nodes[want[i][1]]; var d: Dictionary = DB.builds[n.b]; var at: Vector3 = n.root.position + n.root.basis * Vector3(d.size[0] * 0.5 + 0.8, minf(d.size[2] * 0.45, 5.0), d.size[1] * 0.18); var on := 1.0 if n.st.x == 1.0 else 0.25
		if l.position != at: l.position = at; l.light_energy = 0.0
		l.visible = true; l.omni_range = 9.0 + maxf(d.size[0], d.size[1]) * 0.55; l.light_color = Color(GLOW.get(n.b, "ffc488")); l.light_energy = lerpf(l.light_energy, 2.6 * night * on, 0.4)

# ---------------------------------------------------------------- trains and drones
func _trains(dt: float) -> void:
	var seen := {}
	for t in sim.trains():
		seen[t.id] = true
		if not trains.has(t.id): trains[t.id] = []
		var cars: Array = trains[t.id]; var want: int = t.cars.size() + 1
		while cars.size() < want:
			var k := cars.size(); var nd := DB.actor("engine" if k == 0 else ("tankcar" if t.cars[k - 1][0] else "boxcar")); nd.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(nd)
			var ab := AnimatableBody3D.new(); ab.sync_to_physics = false; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(3.6, 5.4, 18.0); cs.shape = bx; cs.position.y = 3.2; ab.add_child(cs); ab.collision_layer = 2; ab.set_meta("train", t.id); nd.add_child(ab); cars.append(nd)
			if k == 0: var l := SpotLight3D.new(); l.position = Vector3(0, 3.2, 9.3); l.rotation.y = PI; l.spot_range = 90.0; l.spot_angle = 24.0; l.light_energy = 30.0; l.light_color = Color("ffe0b0"); l.light_volumetric_fog_energy = 3.0; nd.add_child(l)
		var p: PackedVector3Array = t.pose
		for i in mini(cars.size(), p.size() / 2):
			var f: Vector3 = p[i * 2 + 1]
			if f.length() < 0.1: continue
			cars[i].visible = true; cars[i].global_transform = Transform3D(Basis.looking_at(-f, Vector3.UP), p[i * 2] + Vector3(0, 0.18, 0))
	for id in trains.keys(): if not seen.has(id): for c in trains[id]: c.queue_free()
	for id in trains.keys(): if not seen.has(id): trains.erase(id)
func _drone(id: int, n: Dictionary) -> void:
	var d := DB.actor("hauler"); d.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(d); d.position = n.root.position + Vector3(0, 5.4, 0); drones[id] = d
func _drones(dt: float) -> void:
	for id in drones:
		var d: Node3D = drones[id]; var home: Vector3 = nodes[id].root.position + Vector3(0, 5.4, 0); var inf := sim.info(id); var pr: int = inf.get("pair", 0); var ph: int = inf.get("phase", 0); var to := home; var spin := 4.0
		if pr > 0 and nodes.has(pr) and ph > 0:
			var o: Vector3 = nodes[pr].root.position + Vector3(0, 5.4, 0); var L := home.distance_to(o); var t: float = clampf(inf.get("t", 0.0) / maxf(L / 32.0 + 8.0, 1.0), 0.0, 1.0)
			if ph == 2: t = 1.0 - t
			to = home.lerp(o, smoothstep(0.0, 1.0, t)); to.y += sin(t * PI) * clampf(L * 0.12, 30.0, 140.0); spin = 40.0
		var v := to - d.position; d.position = d.position.lerp(to, 1.0 - exp(-dt * 3.0))
		if v.length() > 1.0: d.rotation.y = lerp_angle(d.rotation.y, atan2(v.x, v.z), dt * 2.0); d.rotation.x = lerpf(d.rotation.x, 0.18, dt * 2.0)
		else: d.rotation.x = lerpf(d.rotation.x, 0.0, dt * 2.0)
		for i in 4: var f = d.find_child("rotor%d" % i, true, false); if f: f.rotate_y(dt * spin)

# ---------------------------------------------------------------- lookups
func ports(id: int, kindp := "belt") -> Array:
	var o := []; var n = nodes[id]
	if n.has("pts"): return o
	var i := 0
	for p in DB.builds[n.b].ports:
		if p.k == kindp: var w := sim.port(id, i); o.append({"id": id, "p": i, "pos": w[0], "dir": w[1], "out": p.d == "out", "both": p.d == "io" or p.d == "any", "used": sim.port_used(id, i) > 0})
		i += 1
	return o
func hub_id() -> int:
	for id in nodes: if nodes[id].b == "hub": return id
	return 0
func of(b: String) -> Array:
	var o := []
	for id in nodes: if nodes[id].b == b: o.append(id)
	return o

func save_state() -> Dictionary:
	var p := {}
	for id in nodes: if nodes[id].paint != "": p[id] = nodes[id].paint
	return {"sim": sim.save(), "paint": p}
func load_state(d: Dictionary) -> void:
	sim.load(d.sim)
	for e in sim.all():
		if e.has("pts"): _make_path(e.id, e.b, e.pts)
		else:
			_make(e.id, e.b, e.pos, e.yaw, d.paint.get(str(e.id), ""))
			if e.node >= 0: used_nodes[int(e.node)] = e.id
			if nodes.has(e.id) and DB.builds[e.b].kind in ["machine", "miner", "gen", "pump", "well"]: nodes[e.id].tempo = float(sim.info(e.id).get("tempo", 120.0))
			if e.b in ["floor", "floor2", "floor4", "hub", "plumb"] or DB.builds[e.b].size[0] > 5.0: pass
	var l := sim.lines()
	for i in l.size() / 2: _wire_mesh(l[i * 2], l[i * 2 + 1])
