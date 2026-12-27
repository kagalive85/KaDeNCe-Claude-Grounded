class_name World extends Node3D
## Streams Sarabande: terrain quadtree, foliage cells, water, landmarks.
const RES := 64
const SETS := [[24.0, 66.0], [64.0, 250.0], [256.0, 1500.0]]
var k: KWorld
var cam: Node3D
var mat: ShaderMaterial
var chunks := {}      # key -> {mi, body, state, used}
var cells := [{}, {}, {}]
var rules: Array
var pending := 0
var detail_scale := 1.0
var foliage_scale := 1.0
var removed := {}     # "set:key:rule:idx" -> true
var bodies := {}
var _t := 0.0
var _frame := 0
var _shapes := {}
var water: MeshInstance3D
var focus := Vector3.ZERO

func setup() -> void:
	k = KWorld.new()
	k.setup(FileAccess.get_file_as_bytes("res://data/height.bin"), FileAccess.get_file_as_bytes("res://data/weights.bin"), FileAccess.get_file_as_string("res://data/layout.json"), clampi(OS.get_processor_count() / 2, 2, 6))
	rules = JSON.parse_string(FileAccess.get_file_as_string("res://data/scatter.json"))
	k.set_rules(FileAccess.get_file_as_string("res://data/scatter.json"))
	mat = DB.sm("terrain", {"ta": DB.tex("terrain_a.res"), "tn": DB.tex("terrain_n.res")})
	var d := k.detail_image(); d.generate_mipmaps()
	mat.set_shader_parameter("detail", ImageTexture.create_from_image(d))
	mat.set_shader_parameter("w0", ImageTexture.create_from_image(k.weight_image(0)))
	mat.set_shader_parameter("w1", ImageTexture.create_from_image(k.weight_image(1)))
	_water()

func h(x: float, z: float) -> float: return k.height(x, z)

func _key(l: int, x: int, z: int) -> int: return l * 1000000 + x * 1000 + z

func _process(dt: float) -> void:
	if cam == null: return
	focus = cam.global_position
	_frame += 1
	for r in k.poll(10 if pending > 60 else 5):
		pending -= 1
		if r[0] == 0: _chunk_done(r)
		else: _scatter_done(r)
	_t -= dt
	if _t <= 0.0:
		_t = 0.2
		_select()
		_scatter_select()
		_near_bodies()
	water.global_position = Vector3(snappedf(focus.x, 8.0), 0.0, snappedf(focus.z, 8.0))

# ------------------------------------------------------------- terrain
func _select() -> void:
	for c in chunks.values(): c.show = false
	for x in 4:
		for z in 4: _visit(0, x, z)
	var now := Time.get_ticks_msec()
	for key in chunks.keys():
		var c = chunks[key]
		if c.mi: c.mi.visible = c.show
		if c.show: c.used = now
		elif c.mi and key >= 1000000 and now - c.used > 9000:
			c.mi.queue_free(); if c.body: c.body.queue_free()
			chunks.erase(key)
func _need(l: int, x: int, z: int) -> bool:
	var key := _key(l, x, z)
	if chunks.has(key): chunks[key].used = Time.get_ticks_msec(); return chunks[key].mi != null
	if pending > 40 and l > 2: return false
	var s := 2048.0 / (1 << l)
	chunks[key] = {"mi": null, "body": null, "show": false, "used": Time.get_ticks_msec(), "s": s, "x": x * s - 4096.0, "z": z * s - 4096.0}
	pending += 1
	k.ask_chunk(key, x * s - 4096.0, z * s - 4096.0, s, RES)
	return false
func _visit(l: int, x: int, z: int) -> void:
	var s := 2048.0 / (1 << l)
	var me := _need(l, x, z)
	var cx := x * s - 4096.0; var cz := z * s - 4096.0
	var dx := maxf(maxf(cx - focus.x, focus.x - cx - s), 0.0); var dz := maxf(maxf(cz - focus.z, focus.z - cz - s), 0.0)
	var dy := maxf(0.0, focus.y - 420.0) * 0.7
	var d := sqrt(dx * dx + dz * dz + dy * dy)
	if l < 5 and d < s * 1.15 * detail_scale:
		var ok := true
		for i in 4: ok = _need(l + 1, x * 2 + (i & 1), z * 2 + (i >> 1)) and ok
		if ok or not me:
			for i in 4: _visit(l + 1, x * 2 + (i & 1), z * 2 + (i >> 1))
			return
	if me: chunks[_key(l, x, z)].show = true
func _chunk_done(r: Array) -> void:
	var c = chunks.get(r[1])
	if c == null: return
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r[2])
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m; mi.position = Vector3(c.x, 0, c.z); mi.visible = false
	mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if c.s <= 512.0 else GeometryInstance3D.GI_MODE_DISABLED
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if c.s > 512.0: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi); c.mi = mi
	if c.s <= 64.0:
		var b := StaticBody3D.new(); var cs := CollisionShape3D.new(); var hs := HeightMapShape3D.new()
		hs.map_width = RES + 1; hs.map_depth = RES + 1; hs.map_data = r[3]
		cs.shape = hs; b.add_child(cs); b.position = Vector3(c.x + 32.0, 0, c.z + 32.0); b.collision_layer = 1; b.set_meta("ground", true)
		add_child(b); c.body = b

# ------------------------------------------------------------- foliage
func _scatter_select() -> void:
	for s in 3:
		var size: float = SETS[s][0]; var rad: float = SETS[s][1] * (foliage_scale if s < 2 else lerpf(1.0, foliage_scale, 0.5))
		var n := int(ceil(rad / size)); var ox := int(floor(focus.x / size)); var oz := int(floor(focus.z / size)); var want := {}
		if s < 2 and focus.y > h(focus.x, focus.z) + rad: n = -1
		for x in range(ox - n, ox + n + 1):
			for z in range(oz - n, oz + n + 1):
				var d := Vector2((x + 0.5) * size - focus.x, (z + 0.5) * size - focus.z).length()
				if d > rad + size * 0.7 or absf((x + 0.5) * size) > 4096.0 or absf((z + 0.5) * size) > 4096.0: continue
				var key := (x + 500) * 2000 + z + 500
				want[key] = true
				if not cells[s].has(key) and pending < 70:
					cells[s][key] = {"n": [], "x": x * size, "z": z * size}; pending += 1
					k.ask_scatter(key, x * size, z * size, size, s)
		for key in cells[s].keys():
			if not want.has(key):
				for q in cells[s][key].n: q.queue_free()
				cells[s].erase(key)
func _scatter_done(r: Array) -> void:
	var s: int = r[2]; var c = cells[s].get(r[1])
	if c == null: return
	for q in c.n: q.queue_free()
	c.n = []; c.buf = {}
	for e in r[3]:
		var id: String = rules[s][e[0]].id
		if not DB.meshes.has(id): continue
		var buf: PackedFloat32Array = e[1]; var n := buf.size() / 16
		if removed.size() > 0:
			for i in n:
				if removed.has("%d:%d:%d:%d" % [s, r[1], e[0], i]): for q in [0, 1, 2, 4, 5, 6, 8, 9, 10]: buf[i * 16 + q] = 0.0
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = DB.meshes[id]; mm.instance_count = n; mm.buffer = buf
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm; mi.position = Vector3(c.x, 0, c.z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if s == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.gi_mode = GeometryInstance3D.GI_MODE_STATIC if s == 2 else GeometryInstance3D.GI_MODE_DISABLED
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		if s == 1: mi.visibility_range_end = 270.0 * foliage_scale; mi.visibility_range_end_margin = 20.0; mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		add_child(mi); c.n.append(mi); c.buf[int(e[0])] = buf
## Re-scatter around a point after something is built or cleared.
func clear_zone(x: float, z: float, r: float) -> void:
	k.add_clear(x, z, r)
	for s in 3:
		var size: float = SETS[s][0]
		for ix in range(int(floor((x - r) / size)), int(floor((x + r) / size)) + 1):
			for iz in range(int(floor((z - r) / size)), int(floor((z + r) / size)) + 1):
				var key := (ix + 500) * 2000 + iz + 500
				if cells[s].has(key): pending += 1; k.ask_scatter(key, ix * size, iz * size, size, s)

const YIELD := {"belltree": ["timber", 6], "scan_quiver": ["timber", 4], "scan_dead": ["timber", 3], "hornreed": ["reedpulp", 8], "hushgrass": ["reedpulp", 3], "coil": ["reedpulp", 6], "parasol": ["reedpulp", 14], "fengrass": ["reedpulp", 3], "velvetgrass": ["reedpulp", 3], "lantern": ["glowsac", 1], "scan_cheiridopsis": ["marrowfruit", 2], "scan_crystalline": ["marrowfruit", 1], "quartz": ["raw_quartz", 5], "cantite_small": ["cantite", 1], "hopper_a": ["iridine", 3], "scan_moon_rock_03": ["limestone", 3], "scan_rock_09": ["limestone", 5], "scan_othonna": ["reedpulp", 6], "scan_fern": ["reedpulp", 5]}
func _yield(id: String) -> Array:
	for q in YIELD: if id.begins_with(q): return YIELD[q]
	return []
## Closest gatherable plant along the view ray. {set, cell, rule, i, pos, item, n, name}
func pick(o: Vector3, d: Vector3, reach: float) -> Dictionary:
	var best := {}; var bd := 0.86
	for s in [1, 2, 0]:
		var size: float = SETS[s][0]
		for ix in range(int(floor((o.x - reach) / size)), int(floor((o.x + reach) / size)) + 1):
			for iz in range(int(floor((o.z - reach) / size)), int(floor((o.z + reach) / size)) + 1):
				var c = cells[s].get((ix + 500) * 2000 + iz + 500)
				if c == null or not c.has("buf"): continue
				for ri in c.buf:
					var id: String = rules[s][ri].id; var y := _yield(id)
					if y.is_empty(): continue
					var b: PackedFloat32Array = c.buf[ri]
					for i in b.size() / 16:
						var p := Vector3(b[i * 16 + 3] + c.x, b[i * 16 + 7] + 0.4, b[i * 16 + 11] + c.z)
						if absf(p.x - o.x) > reach or absf(p.z - o.z) > reach or b[i * 16 + 5] == 0.0: continue
						var v := p - o; var l := v.length()
						if s == 2: v = Vector3(v.x, d.y * l, v.z); l = v.length()
						if l > reach: continue
						var a := v.normalized().dot(d) - l * 0.012
						if a > bd: bd = a; best = {"set": s, "cell": (ix + 500) * 2000 + iz + 500, "rule": ri, "i": i, "pos": p, "item": y[0], "n": y[1], "name": id}
		if not best.is_empty() and s == 1: break
	return best
func harvest(p: Dictionary) -> void:
	removed["%d:%d:%d:%d" % [p.set, p.cell, p.rule, p.i]] = true
	var c = cells[p.set].get(p.cell)
	if c == null: return
	var b: PackedFloat32Array = c.buf[p.rule]
	for q in [0, 1, 2, 4, 5, 6, 8, 9, 10]: b[p.i * 16 + q] = 0.0
	c.buf[p.rule] = b
	for m in c.n: if m.multimesh.mesh == DB.meshes[p.name]: m.multimesh.buffer = b
	bodies.erase("x"); _drop_body("%d:%d:%d" % [p.cell, p.rule, p.i])

# solid trunks and boulders, only near the player
func _shape(id: String) -> Shape3D:
	if not _shapes.has(id):
		var m: Mesh = DB.meshes[id]; var bb := m.get_aabb()
		if id.begins_with("belltree") or id.begins_with("parasol") or id.begins_with("glasstree") or id.begins_with("scan_quiver") or id.begins_with("lantern") or id.begins_with("hornreed"):
			var cy := CylinderShape3D.new(); cy.height = bb.size.y; cy.radius = bb.size.y * (0.035 if not id.begins_with("parasol") else 0.055); _shapes[id] = cy
		else: _shapes[id] = m.create_trimesh_shape()
	return _shapes[id]
func _drop_body(key: String) -> void:
	if bodies.has(key): bodies[key].queue_free(); bodies.erase(key)
func _near_bodies() -> void:
	var keep := {}
	for c_key in cells[2]:
		var c = cells[2][c_key]
		if not c.has("buf") or absf(c.x + 128.0 - focus.x) > 180.0 or absf(c.z + 128.0 - focus.z) > 180.0: continue
		for ri in c.buf:
			var b: PackedFloat32Array = c.buf[ri]
			for i in b.size() / 16:
				var o: int = i * 16; var px: float = b[o + 3] + c.x; var pz: float = b[o + 11] + c.z
				if absf(px - focus.x) > 46.0 or absf(pz - focus.z) > 46.0 or b[o + 5] == 0.0: continue
				var key := "%d:%d:%d" % [c_key, ri, i]; keep[key] = true
				if bodies.has(key) or bodies.size() > 260: continue
				var id: String = rules[2][ri].id; var sh := _shape(id); var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); cs.shape = sh; sb.collision_layer = 1
				var bs := Basis(Vector3(b[o], b[o + 4], b[o + 8]), Vector3(b[o + 1], b[o + 5], b[o + 9]), Vector3(b[o + 2], b[o + 6], b[o + 10])); var t := Transform3D(bs, Vector3(px, b[o + 7], pz))
				if sh is CylinderShape3D: cs.position.y = sh.height * 0.5
				sb.add_child(cs); add_child(sb); sb.global_transform = t; bodies[key] = sb
	for key in bodies.keys(): if not keep.has(key): _drop_body(key)

# ------------------------------------------------------------- water
func _water() -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rs := [0.0]; var r := 1.6
	while r < 9000.0: rs.append(r); r *= 1.075
	var n := 96
	for i in rs.size():
		for j in n: var a := TAU * j / n; st.add_vertex(Vector3(cos(a) * rs[i], 0, sin(a) * rs[i]))
	for i in rs.size() - 1:
		for j in n:
			var a := i * n + j; var b := i * n + (j + 1) % n; var c := a + n; var d := b + n
			for q in [a, b, c, b, d, c]: st.add_index(q)
	var m := st.commit(); m.surface_set_material(0, DB.sm("water"))
	water = MeshInstance3D.new(); water.mesh = m; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; water.custom_aabb = AABB(Vector3(-9000, -3, -9000), Vector3(18000, 6, 18000)); water.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	water.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(water)
	for l in DB.layout.lakes:
		var pm := PlaneMesh.new(); pm.size = Vector2.ONE * l.r * 2.9; pm.subdivide_width = 60; pm.subdivide_depth = 60
		match l.kind:
			"lava": pm.material = DB.cached("lava", func(): return DB.sm("lava"))
			"stillwater": pm.material = DB.cached("stillw", func(): return DB.sm("water", {"still": true, "clarity": 0.7, "shallow": Color("1a1830"), "deep": Color("04040c")}))
			_: pm.material = DB.cached("lakew", func(): return DB.sm("water", {"waves": 0.22}))
		var mi := MeshInstance3D.new(); mi.mesh = pm; mi.position = Vector3(l.x, l.level, l.z); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = 2600.0; add_child(mi)
		if l.kind == "lava":
			var li := OmniLight3D.new(); li.light_color = Color("ff6a20"); li.light_energy = 6.0; li.omni_range = l.r * 2.0; li.position = Vector3(l.x, l.level + 26.0, l.z); li.light_volumetric_fog_energy = 2.5; li.distance_fade_enabled = true; li.distance_fade_begin = 900.0; add_child(li)
func water_level(x: float, z: float) -> float:
	for l in DB.layout.lakes:
		if Vector2(x - l.x, z - l.z).length() < l.r * 1.45 and h(x, z) < l.level: return l.level
	return 0.0
func liquid_at(x: float, z: float) -> String:
	for l in DB.layout.lakes:
		if Vector2(x - l.x, z - l.z).length() < l.r * 1.45 and h(x, z) < l.level: return l.kind
	return "water" if h(x, z) < 0.0 else ""
func ready_ratio() -> float: return 1.0 if pending <= 0 else clampf(1.0 - pending / 60.0, 0.0, 0.98)

# ---------------------------------------------------------------- what you have seen, for the chart
var seen_img: Image
var _seen_tex: ImageTexture
var _seen_t := 0.0
func seen_reset(b64 := "") -> void:
	seen_img = Image.create(128, 128, false, Image.FORMAT_L8)
	if b64 != "":
		var b := Marshalls.base64_to_raw(b64).decompress(128 * 128, FileAccess.COMPRESSION_ZSTD)
		if b.size() == 128 * 128: seen_img = Image.create_from_data(128, 128, false, Image.FORMAT_L8, b)
func seen_save() -> String: return Marshalls.raw_to_base64(seen_img.get_data().compress(FileAccess.COMPRESSION_ZSTD)) if seen_img else ""
func reveal(x: float, z: float, r: float) -> void:
	if seen_img == null: seen_reset()
	var c := Vector2(x, z) / 64.0 + Vector2(64, 64); var q := r / 64.0
	for j in range(maxi(0, int(c.y - q)), mini(127, int(c.y + q)) + 1):
		for i in range(maxi(0, int(c.x - q)), mini(127, int(c.x + q)) + 1):
			var d := Vector2(i + 0.5, j + 0.5).distance_to(c) / q
			if d < 1.0: var v := clampf((1.0 - d) * 2.4, 0.0, 1.0); if v > seen_img.get_pixel(i, j).r: seen_img.set_pixel(i, j, Color(v, v, v))
func seen_tex() -> Texture2D:
	if seen_img == null: seen_reset()
	_seen_tex = ImageTexture.create_from_image(seen_img); return _seen_tex
