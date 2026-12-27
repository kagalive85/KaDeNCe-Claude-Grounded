extends Node
## Listens to the game, decides what Tacit says, tracks goals and leads, runs cutscenes and the endings.
var S := {}
var queue := []          # line ids
var cur := ""
var gap := 0.0
var goal_i := 0
var chat_t := 240.0
var _t := 0.0
var _biome := -1
var _biome_t := 0.0
var in_cut := false
var skip := false
var stage: Node3D
var _was_night := false
var ending_ask := false

func _ready() -> void:
	S = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json")); G.event.connect(on)
func start(fresh: bool) -> void:
	queue = []; cur = ""; gap = 1.0; goal_i = int(G.flags.get("goal", 0)); in_cut = false; _biome = -1; ending_ask = false
	if G.flags.has("gates"): G.main.marks.open_gates(true)
	if fresh:
		if OS.get_environment("NOCUT") == "": await cut("intro")
		G.ui.intertitle("Anacrusis", "Act I"); await get_tree().create_timer(2.0).timeout; on("start")
	G.progress_changed.emit()
func act() -> int: return mini(5, G.phase + 1)
func once(k: String) -> bool:
	if G.flags.has("said:" + k): return false
	G.flags["said:" + k] = true; return true

# ---------------------------------------------------------------- triggers
func on(id: String) -> void:
	if G.main == null or (not G.main.playing and id != "start"): return
	if S.trig.has(id):
		for t in S.trig[id]:
			if t.act != null and int(t.act) != act(): continue
			if t.pool:
				var left: Array = t.l.filter(func(k): return not G.flags.has("said:" + k))
				if left.is_empty(): continue
				var k: String = left[randi() % left.size()]; G.flags["said:" + k] = true; say([k])
			elif once(id): say(t.l)
	if id == "death":
		if G.deaths == 1: on("death1")
		elif G.deaths == 2: on("death2")
	elif id.begins_with("phase:") and id.get_slice_count(":") == 2: _phase(int(id.get_slice(":", 1)))
	elif id == "ms:steel": on("onsteel")
	elif id.begins_with("built:") and id == "built:mast": _masts()
	elif id == "slain:unstrung": G.flags["guard"] = true
func say(l: Array) -> void: for k in l: queue.append(k)
func _process(dt: float) -> void:
	if G.main == null or not G.main.playing or in_cut or get_tree().paused: return
	if cur == "":
		gap -= dt
		if gap <= 0.0 and not queue.is_empty() and not G.player.dead: _line(queue.pop_front())
	elif Input.is_action_just_pressed("skip"): G.audio.voice_stop(); queue = [] if Input.is_key_pressed(KEY_SHIFT) else queue; _done()
	_t -= dt
	if _t <= 0.0: _t = 0.5; _watch()
	chat_t -= dt
	if chat_t <= 0.0 and queue.is_empty() and cur == "": chat_t = randf_range(420, 800); on("chat")
func _line(k: String) -> void:
	cur = k; var l = S.lines[k]; var d: float = G.audio.voice(k); if d <= 0.0: d = 1.4 + l.text.length() * 0.055
	G.ui.subtitle(l.who, l.text, d); get_tree().create_timer(d + 0.25, false).timeout.connect(func(): if cur == k: _done())
func _done() -> void: cur = ""; gap = 0.35 if not queue.is_empty() else 1.0; G.ui.subtitle("", "", 0.0)
func _watch() -> void:
	var p: Vector3 = G.player.global_position; var ws: PackedFloat32Array = G.world.k.weights(p.x, p.z); var b := 0
	for i in 9: if ws[i] > ws[b]: b = i
	G.world.reveal(p.x, p.z, 420.0)
	for m in G.fac.of("mast"):
		if G.fac.nodes[m].st.x == 1.0 and not G.flags.has("mast:%d" % m): G.flags["mast:%d" % m] = true; var mp: Vector3 = G.fac.nodes[m].root.position; G.world.reveal(mp.x, mp.z, 1300.0)
	if b != _biome and ws[b] > 0.6:
		_biome_t += 0.5
		if _biome_t > 1.5: _biome = b; _biome_t = 0.0; G.audio.biome(b); if not G.flags.has("biome%d" % b): G.flags["biome%d" % b] = true; G.ui.intertitle(DB.BIOMES[b], "Discovered"); G.audio.ui("discover"); on("biome%d" % b); G.seen["b:%d" % b] = true
		elif G.main.playing and G.play_time > 20.0: pass
	else: _biome_t = 0.0
	var s: Dictionary = G.main.marks.site_near(p)
	if not s.is_empty() and s.id != "pod" and not G.flags.has("site:" + s.id) and not s.id.begins_with("arch_"):
		G.flags["site:" + s.id] = true; G.ui.intertitle(s.name, DB.BIOMES[int(s.b)]); G.audio.ui("discover")
		if s.id == "fermata" and once("cut:fermata"): await cut("fermata")
		G.event.emit("site:" + s.id); G.progress_changed.emit()
	var night: bool = G.atmos.day < 0.22 or G.atmos.day > 0.79
	if night and not _was_night and G.play_time > 120.0: on("night1")
	_was_night = night
	if G.atmos.storm > 0.4: on("storm1")
	if G.hp < 32.0: on("lowhp")
	if G.player._haz > 0.4: on("haze")
	if G.room("iron_ore") == 0: on("fullpockets")
	if G.play_time > 200.0: for q in G.fac.sim.power(): if q[1] > 1.0 and q[3] < 0.4: on("nopower1"); break
	var pl: Vector3 = G.fac.sim.pulse(); RenderingServer.global_shader_parameter_set("g_cadence", pl.z); G.flags["cad"] = pl.z
	if pl.z > 0.45 and pl.x >= 4.0: on("groove")
	for bb in G.main.fauna.beasts: if is_instance_valid(bb) and bb.d.has("good"):
		var dd: float = bb.global_position.distance_to(p); if dd < {"leviathan": 900.0, "skein": 60.0, "lanternback": 45.0}.get(bb.sp, 22.0): G.seen["c:" + bb.sp] = true; on("near:" + bb.sp)
	if G.phase >= 1 and G.play_time > float(G.flags.get("ph1_t", 1e9)) + 900.0: on("act2a")
	if G.phase >= 1 and G.play_time > float(G.flags.get("ph1_t", 1e9)) + 2700.0: on("act2b")
	if G.phase >= 2 and G.play_time > float(G.flags.get("ph2_t", 1e9)) + 900.0: on("act3a")
	if G.phase >= 2 and G.play_time > float(G.flags.get("ph2_t", 1e9)) + 2400.0: on("act3b")
	if G.phase >= 3 and G.flags.has("log:L23") and G.play_time > float(G.flags.get("l23_t", 1e9)) + 500.0: on("act4a")
	if G.phase >= 3 and G.flags.has("log:L23") and G.play_time > float(G.flags.get("l23_t", 1e9)) + 2200.0: on("act4b")
	_goals()
func _masts() -> void:
	if masts() >= 8: on("masts")
func masts() -> int:
	var got := {}
	for id in G.fac.of("mast"):
		var p: Vector3 = G.fac.nodes[id].root.position; var w: PackedFloat32Array = G.world.k.weights(p.x, p.z); var b := 0
		for i in 9: if w[i] > w[b]: b = i
		if G.fac.sim.state(id).x != 4.0 and b < 8: got[b] = true
	return got.size()

# ---------------------------------------------------------------- goals
func goal() -> Dictionary: return S.goals[goal_i] if goal_i < S.goals.size() else {}
func hint(t: String) -> String:
	for a in G.KEYS: t = t.replace("[%s]" % a, "[%s]" % G.key(a))
	return t
func progress() -> String:
	var g := goal(); if g.is_empty(): return ""
	var c = g.chk
	if c.k == "count": return "%d / %d" % [mini(G.count(c.i), int(c.n)), int(c.n)]
	return ""
func _ok(c: Dictionary) -> bool:
	match c.k:
		"count": return G.count(c.i) >= int(c.n) or (c.i == "iron_ore" and G.flags.has("said:built:hub")) or (c.i == "iron_rod" and G.done.has("bench"))
		"built": return G.fac.of(c.b).size() > 0
		"powered": for id in G.fac.of(c.b): if G.fac.sim.info(id).get("recipe", "") != "" and G.fac.sim.info(id).get("sat", 0.0) > 0.1: return true
		"ms": return G.done.has(c.id)
		"phase": return G.phase >= int(c.n)
		"site": return G.flags.has("site:" + c.id)
		"log": return G.flags.has("log:" + c.id)
		"flag": return G.flags.has(c.f)
	return false
func _goals() -> void:
	var g := goal()
	if g.is_empty() or not _ok(g.chk): return
	while goal_i < S.goals.size() and _ok(S.goals[goal_i].chk): goal_i += 1
	G.flags["goal"] = goal_i; G.ui.goal_done(g.text); G.audio.ui("goal")
	var n := goal(); if not n.is_empty(): on("goal:" + n.id)
	G.progress_changed.emit()
func leads() -> Array:
	var o := []
	for l in S.leads:
		var c: String = l.need; var ok := false
		if c.begins_with("ms:"): ok = G.done.has(c.substr(3))
		elif c.begins_with("phase:"): ok = G.phase >= int(c.substr(6))
		else: ok = G.flags.has(c)
		if ok and not G.flags.has("site:" + l.site): var s: Dictionary = G.main.marks.site(l.site); o.append({"text": l.text, "pos": Vector3(s.x, G.world.h(s.x, s.z) + 6.0, s.z)})
	var want: String = {"ore": "iron_ore", "m_hands": "copper_ore", "m_moving": "limestone", "bore": "iron_ore", "m_steam": "coal"}.get(goal().get("id", ""), "")
	if want != "":
		var p: Vector3 = G.player.global_position; var bd := 1e9; var b := {}
		for i in DB.layout.nodes.size():
			var n = DB.layout.nodes[i]; if n.res != want or G.fac.used_nodes.has(i): continue
			var d := Vector2(n.x - p.x, n.z - p.z).length(); if d < bd: bd = d; b = n
		if not b.is_empty() and bd > 12.0: o.append({"text": DB.item_name(want), "pos": Vector3(b.x, G.world.h(b.x, b.z) + 3.0, b.z)})
	return o

# ---------------------------------------------------------------- logs and markers
func log_play(id: String) -> void:
	var l = S.logs[id]; G.flags["log:" + id] = true; G.seen["log:" + id] = true; if id == "L23": G.flags["l23_t"] = G.play_time
	queue = []; if cur != "": G.audio.voice_stop(); cur = ""
	G.ui.lore(l.title, "\n\n".join(l.l.map(func(k): return S.lines[k].text))); G.audio.ui("tape"); gap = 0.6; say(l.l); G.progress_changed.emit()
	if G.seen.keys().filter(func(k): return k.begins_with("log:")).size() == 9: on("handwriting")
	G.event.emit("log")
func grave(n: int) -> void:
	G.ui.lore("Marker %02d" % n, S.graves[str(n)]); G.seen["grave:%d" % n] = true; G.audio.ui("grave")
	var c := G.seen.keys().filter(func(k): return k.begins_with("grave:")).size()
	if c == 40 and once("allgraves"): G.gain_overtone(5, "All forty, read")

# ---------------------------------------------------------------- phases and endings
func _phase(n: int) -> void:
	G.flags["ph%d_t" % n] = G.play_time
	if n == 5: await finish("metronome"); return
	await cut("phase%d" % n)
	G.ui.intertitle(["", "Exposition", "Development", "Recapitulation", "Coda"][n], "Act " + ["", "II", "III", "IV", "V"][n]); G.audio.ui("act")
	on("phase:%d:after" % n)
	if n == 3: G.main.marks.open_gates(); G.flags["gates"] = true
	G.save("auto")
func at_disc() -> void:
	if can_choose(): G.ui.open_choice()
	else: G.ui.warn("The disc is warm. It is waiting for something to be finished." if G.phase < 4 else "Not yet.")
func can_choose() -> bool: return G.phase >= 4 and G.flags.has("site:fermata") and not G.flags.has("ending_%s" % "all")
func finish(e: String) -> void:
	G.flags["ending"] = e; G.flags["ending_" + e] = true; queue = []
	if e == "fermata": for id in G.fac.nodes: if DB.builds[G.fac.nodes[id].b].kind in ["machine", "miner", "gen", "well", "pump"]: G.fac.sim.set_off(id, true)
	await cut("end_" + e); await G.ui.credits(e); on("end:" + e); G.save()

# ---------------------------------------------------------------- cutscenes
func _anchor(at: String) -> Vector3:
	match at:
		"plumb": var l := G.fac.of("plumb"); if l.size() > 0: return G.fac.nodes[l[0]].root.position
		"hub": var h := G.fac.hub_id(); if h > 0: return G.fac.nodes[h].root.position
		"orbit": return Vector3(0, 5200, 0)
		"pod": var s: Dictionary = G.main.marks.site("pod"); return Vector3(s.x, G.world.h(s.x, s.z), s.z)
		"fermata", "arch_s": var s: Dictionary = G.main.marks.site(at); return Vector3(s.x, G.world.h(s.x, s.z), s.z)
	return G.player.global_position
func cut(id: String) -> void:
	if not S.cuts.has(id) or in_cut: return
	in_cut = true; skip = false; var pl: Player = G.player; pl.locked = true; G.main.builder.cancel(); G.ui.close_all(); G.ui.cinema(true); queue = []; G.audio.voice_stop(); cur = ""
	G.audio.scene("cut_" + id); var c: Camera3D = G.main.title_cam; var day0: float = G.atmos.day; var p0 := pl.global_position; var mat: ShaderMaterial = G.main.post.material
	await G.ui.fade_wait(1.0, 0.6)
	c.make_current(); G.world.cam = c; G.atmos.running = false; var fov := 50.0
	for s in S.cuts[id]:
		if skip: break
		var o := _anchor(s.at); var a := o + _v(s.a); var b := o + _v(s.b); var look := o + _v(s.look); _stage(s, o)
		c.fov = fov; c.global_position = a; c.look_at(look); G.world.focus = a
		if s.at != "orbit":
			a.y = maxf(a.y, G.world.h(a.x, a.z) + 1.6); b.y = maxf(b.y, G.world.h(b.x, b.z) + 1.6); c.global_position = a; await G.main._settle(8.0, 1.0, 1.5); G.ui.loading(-1.0, "")
		G.ui.fade(0.0, 0.7); var d: float = s.dur
		if s.line: var l = S.lines[s.line]; d = maxf(d, G.audio.voice(s.line, 0.5) + 1.3); G.ui.subtitle(l.who, l.text, d - 0.6, 0.5)
		var t := 0.0
		while t < d and not skip:
			await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; var k := smoothstep(-0.12, 1.12, t / d); c.global_position = a.lerp(b, k); c.look_at(look); c.position += Vector3(sin(t * 1.1), sin(t * 0.8), 0) * 0.02 * (30.0 if s.at == "orbit" else 1.0); _fx(s, t, d, mat)
			if Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_cancel"): skip = true
		await G.ui.fade_wait(1.0, 0.45); _unstage(mat)
	G.audio.voice_stop(); G.ui.subtitle("", "", 0.0); _unstage(mat); G.atmos.day = day0; G.atmos.running = true
	pl.cam.make_current(); G.world.cam = pl.cam; G.world.focus = p0; await G.main._settle(12.0, 1.0, 1.5); G.ui.loading(-1.0, ""); pl.global_position = p0; pl.reset_physics_interpolation(); pl.locked = false; G.ui.cinema(false); G.ui.fade(0.0, 1.2); G.audio.scene("game"); in_cut = false; gap = 0.8
func _v(a) -> Vector3: return Vector3(a[0], a[1], a[2])
var _env0: Environment
var _parts := {}
func _mi(m: Mesh, p: Vector3, s := 1.0) -> MeshInstance3D: var i := MeshInstance3D.new(); i.mesh = m; i.position = p; i.scale = Vector3.ONE * s; i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; i.set_instance_shader_parameter("st", Vector4(0, 1, 1, 1)); i.set_instance_shader_parameter("paint", Color("c8b48a")); stage.add_child(i); return i
func _trail() -> void:
	## Re-entry: a long tail of light behind the falling pod.
	var cy := CylinderMesh.new(); cy.top_radius = 1.5; cy.bottom_radius = 15.0; cy.height = 320.0; cy.radial_segments = 32; cy.rings = 12; cy.cap_top = false; cy.cap_bottom = false
	var h := Node3D.new(); stage.add_child(h); var m := MeshInstance3D.new(); m.mesh = cy; m.material_override = DB.sm("trail"); m.position = Vector3(3, 146, 0); h.add_child(m); h.rotation = Vector3(-0.24, 0, 0.06)
	var l := OmniLight3D.new(); l.light_color = Color("ff9a50"); l.light_energy = 16.0; l.omni_range = 60.0; h.add_child(l); _parts["trail"] = h
func _stage(s: Dictionary, o: Vector3) -> void:
	stage = Node3D.new(); G.main.add_child(stage); stage.global_position = o; stage.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _parts = {}
	if s.at == "orbit":
		_env0 = G.atmos.we.environment; var e := Environment.new(); e.background_mode = Environment.BG_SKY; var sk := Sky.new(); sk.sky_material = DB.sm("space", {"giant_r": 0.17 if s.fx in ["planet", "fall", "metronome"] else 0.0}); e.sky = sk; e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("1a2838"); e.ambient_light_energy = 0.5; e.tonemap_mode = Environment.TONE_MAPPER_AGX; e.glow_enabled = true; e.glow_intensity = 0.9; e.glow_bloom = 0.06; G.atmos.we.environment = e; G.atmos.space = true; G.world.visible = false; G.main.marks.visible = false
		G.atmos.sun.look_at_from_position(Vector3.ZERO, Vector3(-0.7, -0.25, 0.35)); G.atmos.sun.light_energy = 3.0; G.atmos.sun.visible = true
		var sp := SphereMesh.new(); sp.radius = 1500.0; sp.height = 3000.0; sp.radial_segments = 128; sp.rings = 64; var pm := DB.sm("planet", {"earth": 1.0 if s.fx in ["earth", "earthspin"] else 0.0})
		if s.fx in ["planet", "fall", "metronome", "rows"]: var pl := _mi(sp, Vector3(0, -1720, -300)); pl.material_override = pm; _parts["planet"] = pl
		if s.fx in ["earth", "earthspin"]: var pl := _mi(sp, Vector3(0, 0, -5200)); pl.material_override = pm; _parts["planet"] = pl
		if s.fx == "fall": _parts["pod"] = _mi(DB.meshes.wreck_pod, Vector3(0, 0, 0), 5.0); _trail()
		if s.fx in ["rows", "earth", "earthspin"]:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = DB.meshes.metronome; mm.instance_count = 720; var i := 0
			for z in 40: for x in 18: mm.set_instance_transform(i, Transform3D(Basis(), Vector3((x - 8.5) * 86.0, -40.0, -z * 130.0 + 200.0))); i += 1
			var r := MultiMeshInstance3D.new(); r.multimesh = mm; stage.add_child(r)
		if s.fx == "metronome": _parts["m"] = _mi(DB.meshes.metronome, Vector3(0, -55, 0), 1.4)
	elif s.fx in ["launch", "rise"]:
		var m := _mi(DB.item_mesh.get("keel_plate", DB.meshes.lootcrate), Vector3(0, 5, 0), 7.0); _parts["load"] = m; var l := OmniLight3D.new(); l.light_color = Color("ffc070"); l.light_energy = 14.0; l.omni_range = 70.0; m.add_child(l); if s.fx == "launch": G.audio.ui("launch_big")
	elif s.fx == "impact": G.audio.ui("impact")
	elif s.fx == "gates": G.main.marks.open_gates()
	elif s.fx == "quake": G.audio.ui("quake")
	elif s.fx == "stars": G.atmos.day = 0.93; G.atmos.cur = {}
	elif s.fx == "glow": G.atmos.day = 0.75; G.atmos.cur = {}
	elif s.fx in ["figure", "crowd"]:
		G.atmos.day = 0.27; G.atmos.cur = {}; var n := 1 if s.fx == "figure" else 260
		var cap := CapsuleMesh.new(); cap.radius = 0.24; cap.height = 1.6
		for i in n: var a := i * 2.4; var r := 0.0 if i == 0 else 3.0 + sqrt(i) * 3.2; var p := Vector3(cos(a) * r, 0, sin(a) * r); p.y = G.world.h(stage.position.x + p.x, stage.position.z + p.z) - stage.position.y + 0.8; var f := _mi(cap, p, 0.72 if i == 0 else randf_range(0.8, 1.05)); f.material_override = DB.cached("ghost", func(): return DB.sm("holo", {"col": Color(1.0, 0.82, 0.55)}))
func _fx(s: Dictionary, t: float, d: float, mat: ShaderMaterial) -> void:
	var k := t / d
	match s.fx:
		"planet", "metronome", "rows": if _parts.has("planet"): _parts.planet.rotation.y = t * 0.01
		"fall": _parts.pod.position = Vector3(0, 60, 0).lerp(Vector3(-30, -420, -120), k * k); _parts.pod.rotation = Vector3(t * 0.3, t * 0.2, 0); _parts.trail.position = _parts.pod.position; G.main.title_cam.look_at(stage.to_global(_parts.pod.position + Vector3(14, 26, 0)))
		"impact": mat.set_shader_parameter("dream", maxf(0.0, 1.0 - t)); G.main.title_cam.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * maxf(0.0, 1.2 - t) * 0.6
		"rise": _parts.load.position.y = 5.0 + 60.0 * k * k; _parts.load.rotation.y = t
		"launch": _parts.load.position.y = 5.0 + 900.0 * pow(maxf(0.0, k * 1.2 - 0.2), 3.0); _parts.load.rotation.y = t * 3.0
		"quake": G.main.title_cam.position += Vector3(randf() - 0.5, randf() - 0.5, 0) * 0.8 * (1.0 - k)
		"drain": G.atmos.exposure = G.set_.exposure * (1.0 - k * 0.75)
		"chorus": RenderingServer.global_shader_parameter_set("g_cadence", 1.0)
		"dark": G.atmos.day = lerpf(0.74, 0.86, k)
		"earthspin": _parts.planet.rotation.y = t * 0.03 + 0.15 * absf(sin(t * 2.0)) * 0.2
	if s.fx in ["glow", "figure", "crowd"]: mat.set_shader_parameter("dream", 0.35)
func _unstage(mat: ShaderMaterial) -> void:
	if stage: stage.queue_free(); stage = null
	if _env0: G.atmos.we.environment = _env0; _env0 = null; G.atmos.space = false; G.world.visible = true; G.main.marks.visible = true; G.atmos.cur = {}
	mat.set_shader_parameter("dream", 0.0); G.atmos.exposure = G.set_.exposure
