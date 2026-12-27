extends Node3D
## Boot, title flight, new game, save glue, and what happens when you press Use.
var playing := false
var world: World
var atmos: Atmos
var fac: Factory
var marks: Marks
var fauna: Fauna
var player: Player
var builder: Builder
var skimmers := []
var drops := []
var post: ColorRect
var title_cam: Camera3D
var titling := false
var _tt := 0.0
var _shot := 0
var loaded := false
const SPAWN := Vector3(-638, 0, 1668)
# title flight: from, to, look, day
const SHOTS := [[Vector3(-700, 24, 1950), Vector3(-560, 30, 1820), Vector3(-300, 20, 1400), 0.71], [Vector3(-2350, 40, 1700), Vector3(-2480, 46, 1500), Vector3(-2750, 40, 1250), 0.30], [Vector3(1500, 22, 2400), Vector3(1620, 26, 2260), Vector3(1700, 14, 2040), 0.79], [Vector3(2500, 40, 950), Vector3(2380, 44, 840), Vector3(2160, 24, 680), 0.32], [Vector3(-1500, 60, -1500), Vector3(-1420, 52, -1580), Vector3(-1200, 40, -1900), 0.9], [Vector3(350, 60, 60), Vector3(350, 80, -60), Vector3(350, 90, -600), 0.74]]

func _ready() -> void:
	G.main = self; process_mode = Node.PROCESS_MODE_ALWAYS
	apply_window()
	var ui: Node = load("res://scripts/ui.gd").new(); G.ui = ui; add_child(ui); ui.loading(0.0, "Waking")
	await get_tree().process_frame; await get_tree().process_frame
	var au: Node = load("res://scripts/audio.gd").new(); G.audio = au; add_child(au); ui.loading(0.06, "Tuning instruments"); await get_tree().process_frame
	DB.load_lib("flora"); ui.loading(0.16, "Growing reeds"); await get_tree().process_frame
	DB.load_lib("scans"); ui.loading(0.28, "Setting stones"); await get_tree().process_frame
	DB.load_machines("machines"); ui.loading(0.42, "Assembling machines"); await get_tree().process_frame
	DB.load_items(); DB.load_machines("props"); ui.loading(0.52, "Raising ruins"); await get_tree().process_frame
	DB.load_actors(); ui.loading(0.6, "Waking the fauna"); await get_tree().process_frame
	world = World.new(); world.process_mode = PROCESS_MODE_PAUSABLE; G.world = world; add_child(world); marks = Marks.new(); marks.process_mode = PROCESS_MODE_PAUSABLE; marks.load_data(); add_child(marks); await get_tree().process_frame
	world.setup(); marks.clear(world.k); ui.loading(0.78, "Reading the terrain"); await get_tree().process_frame
	atmos = Atmos.new(); atmos.process_mode = PROCESS_MODE_PAUSABLE; G.atmos = atmos; add_child(atmos)
	var cl := CanvasLayer.new(); cl.layer = 1; add_child(cl); post = ColorRect.new(); post.set_anchors_preset(Control.PRESET_FULL_RECT); post.mouse_filter = Control.MOUSE_FILTER_IGNORE; post.material = DB.sm("post"); cl.add_child(post); atmos.post = post; veil = ColorRect.new(); veil.set_anchors_preset(Control.PRESET_FULL_RECT); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; veil.color = Color(0.008, 0.012, 0.016, 1.0); cl.add_child(veil)
	title_cam = Camera3D.new(); title_cam.far = 9000.0; title_cam.near = 0.1; title_cam.fov = 58.0; title_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(title_cam)
	_title_cam(0.0); title_cam.make_current(); world.cam = title_cam; world.focus = title_cam.global_position; atmos.setup(world)
	fac = Factory.new(); fac.process_mode = PROCESS_MODE_PAUSABLE; G.fac = fac; add_child(fac); fac.setup(); marks.setup(); fauna = Fauna.new(); fauna.process_mode = PROCESS_MODE_PAUSABLE; add_child(fauna)
	var st: Node = load("res://scripts/story.gd").new(); G.story = st; st.process_mode = PROCESS_MODE_PAUSABLE; add_child(st)
	ui.loading(0.88, "Listening"); ui.build(); quality(); G.settings_changed.connect(func(): apply_window(); quality())
	await _settle(26.0, 0.88)
	loaded = true
	var a := OS.get_cmdline_user_args()
	if "--auto" in a: load("res://scripts/autotest.gd").new().run(self); return
	title()
## Waits for the ground around the camera to finish streaming. after: seconds before the loading screen may show, negative for never.
## Whoever lets it show must close it again with loading(-1).
func _settle(limit: float, from: float, after := 0.0) -> void:
	var t0 := Time.get_ticks_msec(); var calm := 0
	while calm < 8 and Time.get_ticks_msec() - t0 < limit * 1000.0:
		world._t = 0.0; await get_tree().process_frame; calm = calm + 1 if world.pending <= 0 else 0
		if after >= 0.0 and Time.get_ticks_msec() - t0 >= after * 1000.0: G.ui.loading(lerpf(from, 1.0, world.ready_ratio()), "Listening")
func title() -> void:
	titling = true; playing = false; _tt = 0.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; title_cam.make_current(); world.cam = title_cam; atmos.running = false; atmos.day = SHOTS[_shot][3]; atmos.storm_to = 0.0; veil.color.a = 1.0; _unveil(); G.ui.title(); G.audio.scene("title")
func _title_cam(t: float) -> void:
	var s = SHOTS[_shot]; var p: Vector3 = s[0].lerp(s[1], t); p.y += maxf(world.h(p.x, p.z), world.water_level(p.x, p.z)) if world else 0.0; var l: Vector3 = s[2]; l.y += maxf(world.h(l.x, l.z), 0.0) if world else 0.0; title_cam.global_position = p; title_cam.look_at(l)
## Holds the frame rate by moving the 3D render scale in coarse steps, measured on the graphics card.
var _hold_t := 0.0
var _gpu := 0.0
var _slow := 0.0
var res_k := 1.0
func _hold(dt: float) -> void:
	var goal := float(G.set_.hold); var vp := get_viewport(); var rid := vp.get_viewport_rid(); if goal <= 0.0 or OS.get_environment("KDN_FAST") != "": return
	var ms := RenderingServer.viewport_get_measured_render_time_gpu(rid); _hold_t += dt; if ms <= 0.0: return
	_gpu = lerpf(_gpu, ms, 0.06) if _gpu > 0.0 else ms; var want := 1000.0 / goal; _slow = _slow + dt if _gpu > want * 0.96 else 0.0
	var k := res_k
	if _slow > 0.8 and _hold_t > 1.5: k = maxf(0.5 / maxf(G.set_.scale, 0.5), res_k - (0.18 if _gpu > want * 1.35 else 0.09))
	elif _gpu < want * 0.66 and _hold_t > 7.0: k = minf(1.0, res_k + 0.09)
	if absf(k - res_k) > 0.01: res_k = k; _hold_t = 0.0; _slow = 0.0; _gpu = 0.0; vp.scaling_3d_scale = G.set_.scale * k
func _process(dt: float) -> void:
	_hold(dt)
	if titling:
		_tt += dt / 34.0; _title_cam(smoothstep(-0.2, 1.2, _tt))
		if _tt >= 1.0: _tt = 0.0; _shot = (_shot + 1) % SHOTS.size(); atmos.day = SHOTS[_shot][3]; atmos.cur = {}; _title_cam(0.0); _unveil()
		veil.color.a = 1.0 if _veiled else move_toward(veil.color.a, 1.0 if _tt > 0.96 else 0.0, dt / 1.3)
	elif veil: veil.color.a = 0.0
	if playing:
		for d in drops.duplicate():
			if not is_instance_valid(d.n): drops.erase(d); continue
			d.n.rotate_y(dt); d.t += dt
			if d.t > 0.8 and d.auto and d.n.global_position.distance_to(player.global_position + Vector3.UP * 0.5) < 2.6: _grab(d)
## The backdrop changes behind the menu: only the picture goes dark, never the menu, and never a loading screen.
var veil: ColorRect
var _veiled := false
func _unveil() -> void: _veiled = true; await _settle(9.0, 1.0, -1.0); _veiled = false

# ---------------------------------------------------------------- starting
func _begin(p: Vector3, y: float) -> void:
	titling = false; world.cam = null
	if player == null: player = Player.new(); player.process_mode = PROCESS_MODE_PAUSABLE; G.player = player; add_child(player); builder = Builder.new(); builder.process_mode = PROCESS_MODE_PAUSABLE; add_child(builder)
	if is_instance_valid(player.ride): player.ride.leave()
	player.ride = null; player.tube = {}; player._cs.disabled = false
	player.dead = false; player.over = false; player.weapon = G.equip.weapon; player.spawn(p, y); world.cam = player.cam; world.focus = p; player.cam.global_position = p + Vector3.UP * 1.6; player.cam.make_current(); player.cam.fov = G.set_.fov; atmos.running = true
	G.ui.loading(0.3, "Finding the ground"); await _settle(24.0, 0.3)
	var gy := maxf(world.h(p.x, p.z), world.water_level(p.x, p.z)); if p.y < gy + 0.2 or G.new_game: p.y = gy + 0.3; player.spawn(p, y)
	G.apply_perks()
func new_game(o: Dictionary) -> void:
	wipe(); G.reset(); _marks(); world.seen_reset(); G.opts.merge(o, true); G.slot = "save_" + str(int(Time.get_unix_time_from_system())); atmos.day = 0.29; atmos.storm = 0.0; atmos.storm_to = 0.0; atmos.cur = {}
	var p := SPAWN; p.y = world.h(p.x, p.z) + 0.3
	await _begin(p, 2.35); playing = true; G.new_game = true; G.ui.enter_game(); G.audio.scene("game"); G.story.start(true)
func load_game(id: String) -> bool:
	var d := G.read_save(id)
	if d.is_empty(): G.ui.unreadable(); return false
	wipe(); G.reset(); G.apply_save(d); _marks(); world.seen_reset(d.main.get("seen", "")); var m: Dictionary = d.main; atmos.day = m.day; atmos.cur = {}; world.removed = m.get("removed", {}); fac.load_state(d.fac)
	for s in m.get("skim", []): _add_skimmer(_v(s))
	for q in m.get("drops", []): drop_items(_v(q[0]), q[1], int(q[2]), q[3])
	for q in m.get("clear", []): world.k.add_clear(q[0], q[1], q[2])
	await _begin(_v(m.pos), m.yaw); playing = true; G.ui.enter_game(); G.audio.scene("game"); G.story.start(false); return true
func _v(a) -> Vector3: return Vector3(a[0], a[1], a[2]) if a is Array else str_to_var("Vector3" + str(a))
func wipe() -> void:
	playing = false; fauna.wipe()
	for id in fac.nodes.keys(): fac.nodes[id].root.queue_free()
	for w in fac.wires.values(): w.queue_free()
	for d in fac.drones.values(): d.queue_free()
	for t in fac.trains.values(): for c in t: c.queue_free()
	for s in skimmers: s.queue_free()
	for d in drops: if is_instance_valid(d.n): d.n.queue_free()
	for m in marks.get_children(): if m is Area3D: m.queue_free()
	skimmers = []; drops = []; world.removed = {}
	if player: player.ride = null; player.tube = {}; player._cs.disabled = false; builder.cancel()
	fac.queue_free(); fac = Factory.new(); fac.process_mode = PROCESS_MODE_PAUSABLE; G.fac = fac; add_child(fac); fac.setup()
func _marks() -> void: remove_child(marks); marks.queue_free(); marks = Marks.new(); marks.process_mode = PROCESS_MODE_PAUSABLE; marks.load_data(); add_child(marks); marks.setup()
func to_title() -> void: get_tree().paused = false; wipe(); G.ui.close_all(); title()
func save_state() -> Dictionary:
	var p := player.global_position; var a := func(v): return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]
	var cl := []
	for id in fac.nodes: var n = fac.nodes[id]; if not n.has("pts"): var s = DB.builds[n.b].size; cl.append([n.root.position.x, n.root.position.z, maxf(s[0], s[1]) * 0.62])
	return {"pos": a.call(p), "yaw": player.yaw, "day": atmos.day, "removed": world.removed, "skim": skimmers.map(func(s): return a.call(s.global_position)), "drops": drops.filter(func(d): return is_instance_valid(d.n)).map(func(d): return [a.call(d.n.global_position), d.i, d.c, d.auto]), "clear": cl, "seen": world.seen_save()}

# ---------------------------------------------------------------- dying
func die() -> void:
	G.deaths += 1; G.audio.scene("death"); player.locked = true; builder.cancel(); G.ui.close_all()
	var tw := create_tween(); tw.set_parallel(); tw.tween_method(func(v): post.material.set_shader_parameter("dream", v), 0.0, 1.0, 1.6); tw.tween_property(player.cam, "rotation:z", 0.9, 1.4).set_trans(Tween.TRANS_CUBIC); tw.tween_property(player.cam, "position:y", player.cam.position.y - 1.2, 1.2)
	G.ui.fade(1.0, 2.2); await get_tree().create_timer(2.4).timeout
	if not G.opts.passive:
		var lost := []
		for s in G.inv.size(): if G.inv[s]: lost.append([G.inv[s].i, G.inv[s].n]); G.inv[s] = null
		var at := player.global_position; at.y = maxf(world.h(at.x, at.z), world.water_level(at.x, at.z))
		if lost.size() > 0: drop_bag(at, lost)
		G.inv_changed.emit()
	await G.ui.recast(G.deaths)
	post.material.set_shader_parameter("dream", 0.0); G.hp = 100.0; var hub := fac.hub_id(); var p: Vector3 = (fac.nodes[hub].root.position + fac.nodes[hub].root.basis * Vector3(0, 0.5, 9.0)) if hub > 0 else SPAWN; player.locked = false; world.focus = p
	await _begin(p, 0.0 if hub == 0 else fac.nodes[hub].yaw); G.ui.loading(-1.0, ""); G.ui.fade(0.0, 2.0); G.audio.scene("game"); G.event.emit("death")

# ---------------------------------------------------------------- loose things
func drop_items(p: Vector3, i: String, n: int, manual := true) -> void:
	var nd := Node3D.new(); nd.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var m := MeshInstance3D.new(); m.mesh = DB.item_mesh.get(i, DB.meshes.lootcrate); m.scale = Vector3.ONE * 1.3; m.position.y = 0.4; nd.add_child(m); add_child(nd); p.y = maxf(world.h(p.x, p.z), p.y - 1.2 if manual else 0.0); nd.global_position = p
	var d := {"n": nd, "i": i, "c": n, "t": 0.0, "auto": not manual}; var a := Area3D.new(); a.collision_layer = 16; var cs := CollisionShape3D.new(); var s := SphereShape3D.new(); s.radius = 0.7; cs.shape = s; cs.position.y = 0.5; a.add_child(cs); a.set_meta("act", {"verb": "Take", "name": "%d %s" % [n, DB.item_name(i)], "icon": i, "fn": func(): _grab(d)}); nd.add_child(a); drops.append(d)
	if drops.size() > 160: var o = drops.pop_front(); if is_instance_valid(o.n): o.n.queue_free()
func _grab(d: Dictionary) -> void:
	var left := G.add(d.i, d.c)
	if left <= 0: d.n.queue_free(); drops.erase(d); G.audio.ui("pickup")
	else: d.c = left
func drop_bag(p: Vector3, l: Array) -> void:
	for i in l.size(): var a := i * 0.7; drop_items(p + Vector3(cos(a), 0, sin(a)) * (0.6 + i * 0.16) + Vector3.UP * 1.2, l[i][0], l[i][1])
	G.flags["grave_at"] = [p.x, p.y, p.z]

# ---------------------------------------------------------------- using things
const VERBS := {"hub": "Open", "bench": "Craft at", "workshop": "Open", "desk": "Study at", "plumb": "Load", "sink": "Open", "mast": "Listen at", "conductor": "Conduct", "machine": "Open", "miner": "Open", "pump": "Open", "well": "Open", "gen": "Open", "geo": "Open", "battery": "Open", "switch": "Flip", "splitter": "", "smart": "Set", "container": "Open", "depot": "Open", "tank": "Open", "drone": "Open", "station": "Open", "platform": "Open", "fplatform": "Open", "jump": "Aim", "tube": "Enter", "dock": "Use", "sign": "Write on", "ward": "Open"}
func verb_of(id: int) -> String: return VERBS.get(fac.kind(fac.nodes[id].b), "") if fac.nodes.has(id) else ""
func use(id: int) -> void:
	var n = fac.nodes[id]; var k := fac.kind(n.b); G.audio.ui("open")
	match k:
		"switch": var on: bool = fac.sim.info(id).get("on", true); fac.sim.set_off(id, on); n.mi.set_instance_shader_parameter("st", Vector4(0, 1, 0 if on else 1, 0)); G.toast.emit("Switch %s" % ("off" if on else "on"), "b_switch", "note")
		"tube": player.enter_tube(id)
		"jump": _launch(id)
		"dock":
			if skimmers.size() < 3: _add_skimmer(n.root.position + Vector3.UP * 1.6, n.yaw + PI); G.toast.emit("Skimmer ready", "e_skimmer", "note")
			else: var s = skimmers[0]; s.global_position = n.root.position + Vector3.UP * 1.6; s.vel = Vector3.ZERO; s.rotation.y = n.yaw + PI; G.toast.emit("Skimmer recalled", "e_skimmer", "note")
		_: G.ui.open_building(id)
func _launch(id: int) -> void:
	var n = fac.nodes[id]
	if n.st.x == 4.0: G.ui.warn("No power"); return
	var f: Vector3 = -player.cam.global_basis.z; f.y = 0.0; player.global_position = n.root.position + Vector3.UP * 1.5; player.velocity = f.normalized() * 24.0 + Vector3.UP * 22.0; player.floor_snap_length = 0.0; player.air_t = 1.0; player.shake(0.3); G.audio.at("launch", player.global_position)
func use_train(id: int) -> void: G.audio.ui("open"); G.ui.open_train(id)
func ride_train(id: int) -> void: var r := TrainRide.new(); r.train = id; add_child(r); player.ride = r; player._cs.disabled = true; G.ui.close_all()
func _add_skimmer(p: Vector3, y := 0.0) -> void: var s := Skimmer.new(); add_child(s); s.global_position = p; s.rotation.y = y; skimmers.append(s)
func res_name(r: String) -> String: return {"geyser": "Geyser", "crude": "Crude Seep"}.get(r, DB.item_name(r))

# ---------------------------------------------------------------- picture quality
func apply_window() -> void:
	var s: Dictionary = G.set_
	if DisplayServer.get_name() == "headless" or OS.get_environment("KDN_WINDOW") != "": return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if s.full else DisplayServer.WINDOW_MODE_WINDOWED); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if s.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps = int(s.fps)
func quality() -> void:
	var s: Dictionary = G.set_; var q := int(s.quality); var vp := get_viewport(); var e := atmos.env
	vp.scaling_3d_mode = [Viewport.SCALING_3D_MODE_BILINEAR, Viewport.SCALING_3D_MODE_FSR2][int(s.fsr)]; res_k = 1.0; RenderingServer.viewport_set_measure_render_time(vp.get_viewport_rid(), int(s.hold) > 0); vp.scaling_3d_scale = s.scale; vp.use_taa = int(s.fsr) == 0; vp.msaa_3d = Viewport.MSAA_DISABLED; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED; vp.mesh_lod_threshold = [3.0, 2.0, 1.2, 0.8][q]; vp.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 8192][q], q < 2); e.sdfgi_enabled = s.gi and q > 0; e.sdfgi_cascades = [4, 4, 5, 6][q]; e.ssil_enabled = q >= 2; e.ssr_enabled = q >= 1; e.ssr_max_steps = [16, 24, 40, 64][q]; e.ssao_enabled = true; e.volumetric_fog_enabled = q > 0 or true
	RenderingServer.environment_set_volumetric_fog_volume_size([48, 64, 96, 128][q], [48, 64, 96, 128][q]); RenderingServer.environment_set_ssao_quality([0, 1, 2, 3][q], q < 3, 0.5, 2, 50, 300); atmos.sun.directional_shadow_max_distance = [180.0, 260.0, 400.0, 520.0][q]; atmos.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	world.foliage_scale = [0.55, 0.8, 1.0, 1.25][q]; world.detail_scale = [0.75, 0.9, 1.05, 1.25][q]; atmos.exposure = s.exposure
	if player: player.cam.fov = s.fov
	G.audio.volumes()
	if OS.get_environment("KDN_FAST") != "":   # development only: cheap frames for software rendering
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = float(OS.get_environment("KDN_FAST")); vp.use_taa = false; e.volumetric_fog_enabled = false; e.sdfgi_enabled = false; e.ssao_enabled = false; e.ssil_enabled = false; e.ssr_enabled = false; atmos.sun.shadow_enabled = OS.get_environment("KDN_SH") != ""; world.foliage_scale = 0.4; world.detail_scale = 0.6
