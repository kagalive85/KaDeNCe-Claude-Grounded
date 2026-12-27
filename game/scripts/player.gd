class_name Player extends CharacterBody3D
## You: walking, swimming, gliding, striking, sounding, and the Kestrel's eye.
var cam: Camera3D
var yaw := 0.0
var pitch := 0.0
var over := false
var over_pos := Vector3.ZERO
var over_h := 46.0
var over_t := 0.0
var bob := 0.0
var dip := 0.0
var trauma := 0.0
var tilt := 0.0
var lean := 0.0
var fuel := 1.0
var air_t := 0.0
var last_vy := 0.0
var swim := false
var crouch := 0.0
var slide := 0.0
var lamp: SpotLight3D
var hands: Node3D
var held := {}
var weapon := ""
var swing := 0.0
var recoil := 0.0
var cool := 0.0
var mag := 0
var mag_type := "rivets"
var reload_t := 0.0
var gather_t := 0.0
var prompt := {}
var ride: Node3D
var tube := {}
var hurt_t := 0.0
var step_d := 0.0
var scan_r := -1.0
var scan_at := Vector3.ZERO
var pings := []          # {pos, icon, name, t}
var dead := false
var locked := false      # cutscenes
var look_id := 0
var _cs: CollisionShape3D
var _thing: Node
var _haz := 0.0
var on_beat_t := 0.0
var dying := 0.0
var _jet: GPUParticles3D
var _mm := Vector2.ZERO
const DMG := {"mallet": 22.0, "mallet2": 46.0, "caster": 26.0, "caster2": 17.0}

func _ready() -> void:
	collision_layer = 4; collision_mask = 3; floor_max_angle = deg_to_rad(52); floor_snap_length = 0.45; safe_margin = 0.03; floor_constant_speed = true
	_cs = CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = 0.38; c.height = 1.8; _cs.shape = c; _cs.position.y = 0.9; add_child(_cs)
	cam = Camera3D.new(); cam.top_level = true; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; cam.near = 0.06; cam.far = 9000.0; cam.fov = G.set_.fov; add_child(cam); cam.make_current()
	lamp = SpotLight3D.new(); lamp.spot_range = 42.0; lamp.spot_angle = 34.0; lamp.light_energy = 9.0; lamp.light_color = Color("ffe2bd"); lamp.shadow_enabled = true; lamp.visible = false; lamp.position = Vector3(0.25, 0.15, 0); lamp.light_volumetric_fog_energy = 0.7; cam.add_child(lamp)
	hands = Node3D.new(); cam.add_child(hands)
	for t in ["fp_sounder", "fp_mallet", "fp_bell", "fp_caster", "fp_caster2", "fp_glove"]:
		if not DB.actors.has(t): continue
		var n := DB.actor(t); n.visible = false; hands.add_child(n); held[t] = n
		for m in n.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.layers = 1
	_jet = GPUParticles3D.new(); _jet.amount = 60; _jet.lifetime = 0.5; _jet.emitting = false; _jet.local_coords = false; var pm := ParticleProcessMaterial.new(); pm.direction = Vector3.DOWN; pm.spread = 14.0; pm.initial_velocity_min = 6.0; pm.initial_velocity_max = 10.0; pm.gravity = Vector3.ZERO; pm.scale_min = 0.5; _jet.process_material = pm; _jet.draw_pass_1 = G.atmos._quad(Color("ffb870"), Vector2(0.22, 0.22), 3.0); _jet.position = Vector3(0, 0.9, 0.3); add_child(_jet)
func look_yaw() -> float: return yaw
func eye() -> Vector3: return get_global_transform_interpolated().origin + Vector3(0, lerpf(1.66, 1.0, crouch), 0)
func shake(a: float) -> void: trauma = minf(1.0, trauma + a * float(G.set_.shake))
func spawn(p: Vector3, y := 0.0) -> void: global_position = p; velocity = Vector3.ZERO; yaw = y; pitch = 0.0; reset_physics_interpolation(); G.world.focus = p
func has_eq(slot: String, id: String) -> bool: return G.equip.get(slot, "") == id

func _unhandled_input(e: InputEvent) -> void:
	if G.main == null or not G.main.playing or G.ui.blocking() or locked: return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.0021 * G.set_.sens * (cam.fov / 78.0); yaw = wrapf(yaw - e.relative.x * s, -PI, PI); pitch = clampf(pitch - e.relative.y * s * (-1.0 if G.set_.invert else 1.0), -1.54, 1.54); _mm += e.relative
	elif e is InputEventMouseMotion and over and Input.is_action_pressed("alt"): yaw = wrapf(yaw - e.relative.x * 0.004, -PI, PI)
	elif e is InputEventMouseButton and e.pressed:
		var b: Builder = G.main.builder
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var s := 1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			if over and (b.mode == "" or e.ctrl_pressed): over_h = clampf(over_h * (0.88 if s > 0 else 1.14), 14.0, 260.0)
			elif b.mode == "place": b.wheel(s, e.alt_pressed)
			elif b.mode == "": _cycle(s)
		elif e.button_index == MOUSE_BUTTON_RIGHT and not over:
			if b.mode != "": (b.cancel() if b.start.is_empty() or b.mode == "dismantle" else b.set("start", {})); G.audio.ui("back")
		elif e.button_index == MOUSE_BUTTON_MIDDLE: b.pipette()
	elif e is InputEventKey and e.pressed and not e.echo:
		var b: Builder = G.main.builder
		if e.is_action_pressed("dismantle"): b.toggle_dismantle()
		elif e.is_action_pressed("rotate"): (b.rotate90() if b.mode == "place" else _reload())
		elif e.is_action_pressed("pipette"): b.pipette()
		elif e.is_action_pressed("light"): lamp.visible = not lamp.visible; G.audio.ui("click"); lamp.light_energy = 16.0 if G.has("x:light") else 9.0
		elif e.is_action_pressed("scan"): scan()
		elif e.is_action_pressed("over"): toggle_over()
		elif e.is_action_pressed("weapon"): _cycle(1)
		elif e.is_action_pressed("heal"): heal_item()
		elif e.is_action_pressed("save"): G.save(); G.toast.emit("Saved", "", "note")
		elif e.physical_keycode >= KEY_0 and e.physical_keycode <= KEY_9:
			var i: int = (e.physical_keycode - KEY_1) if e.physical_keycode != KEY_0 else 9; var h: String = G.hotbar[i]
			if h != "": (b.cancel() if b.sel == h else b.pick_build(h))

# ---------------------------------------------------------------- body
func _physics_process(dt: float) -> void:
	if G.main == null or not G.main.playing or dead: return
	if ride: global_position = ride.global_position + Vector3(0, 0.6, 0); velocity = Vector3.ZERO; return
	if not tube.is_empty(): _tube(dt); return
	var w := G.world; var p := global_position; var lvl := w.water_level(p.x, p.z); swim = p.y < lvl - 1.15; var free: bool = not G.ui.blocking() and not over and not locked
	var iv := Input.get_vector("left", "right", "fwd", "back") if free else Vector2.ZERO; var dir := Basis(Vector3.UP, yaw) * Vector3(iv.x, 0, iv.y); var spring := has_eq("legs", "spring")
	var run := free and Input.is_action_pressed("sprint") and iv.y < 0.1; var sp := (10.2 if spring else 8.4) if run else 5.2
	var on := is_on_floor(); var cr := free and Input.is_action_pressed("crouch")
	crouch = move_toward(crouch, 1.0 if cr or slide > 0.0 else 0.0, dt * 6.0)
	if swim:
		var up := (1.0 if Input.is_action_pressed("jump") else 0.0) - (1.0 if cr else 0.0) if free else 0.0; var d3 := (cam.global_basis * Vector3(iv.x, 0, iv.y)) * (5.0 if run else 3.4) + Vector3(0, up * 3.4, 0); var fl := clampf((lvl - 1.0 - p.y) * 1.6, -1.0, 1.4) if absf(up) < 0.1 and pitch > -0.3 else 0.0
		velocity = velocity.lerp(d3 + Vector3(0, fl, 0), 1.0 - exp(-dt * 3.0)); air_t = 0.0; last_vy = 0.0
		if Input.is_action_just_pressed("jump") and free and p.y > lvl - 1.7: velocity.y = 7.0
		if w.liquid_at(p.x, p.z) == "lava": hurt(60.0 * dt, p, true)
	else:
		if on and cr and run and velocity.length() > 6.0 and slide <= 0.0: slide = 0.75; velocity += dir * 3.5; G.audio.at("slide", p)
		slide = maxf(0.0, slide - dt)
		if cr and slide <= 0.0: sp = 2.8
		var acc := (11.0 if on else 2.6) if slide <= 0.0 else 1.2; var t := dir * sp
		if on: t += _belt_push()
		velocity.x = lerpf(velocity.x, t.x, 1.0 - exp(-dt * acc)); velocity.z = lerpf(velocity.z, t.z, 1.0 - exp(-dt * acc))
		if on:
			air_t = 0.0; fuel = minf(1.0, fuel + dt * 0.35)
			if free and Input.is_action_just_pressed("jump"): velocity.y = 8.6 if spring else 6.6; G.audio.at("jump", p); floor_snap_length = 0.0
		else:
			air_t += dt; velocity.y -= 16.0 * dt; floor_snap_length = 0.45 if velocity.y <= 0.0 else 0.0
			if free and has_eq("back", "updraft") and Input.is_action_pressed("jump") and air_t > 0.22 and fuel > 0.0:
				velocity.y = minf(velocity.y + 34.0 * dt, 9.0); fuel -= dt / 4.5; _jet.emitting = true; velocity += dir * 5.0 * dt
				if fuel <= 0.0:
					for c in ["can_bright", "can_fuel"]: if G.count(c) > 0 and G.take(c, 1): fuel = 1.0; break
			elif free and _ladder(): velocity.y = 4.0 if iv.y < 0 else (-3.0 if cr else 0.0)
			else: _jet.emitting = false
	if on or swim: _jet.emitting = false
	var ov := velocity.y; move_and_slide()
	if is_on_floor() and not on and ov < -7.0:
		dip = clampf(-ov * 0.025, 0.05, 0.5); G.audio.at("land", p); var lim := -26.0 if spring else -18.0
		if ov < lim: hurt((lim - ov) * 7.0, p + Vector3.UP, true)
	global_position.x = clampf(global_position.x, -4060, 4060); global_position.z = clampf(global_position.z, -4060, 4060)
	var gh := w.h(global_position.x, global_position.z)
	if global_position.y < gh - 3.0: global_position.y = gh + 1.0; velocity.y = 0.0
	var hs := Vector2(velocity.x, velocity.z).length(); G.stats.walked += hs * dt
	if on and hs > 1.0: step_d += hs * dt; if step_d > (2.5 if run else 1.9): step_d = 0.0; G.audio.step(self, run)
	_hazard(dt)
func _belt_push() -> Vector3:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i); var o = c.get_collider()
		if o == null or not o.has_meta("fid"): continue
		var n = G.fac.nodes.get(int(o.get_meta("fid")))
		if n and n.has("pts") and G.fac.kind(n.b) == "belt":
			var pts: PackedVector3Array = n.pts; var bd := 1e9; var d := Vector3.ZERO
			for q in range(1, pts.size()): var dd := pts[q].distance_squared_to(global_position); if dd < bd: bd = dd; d = (pts[q] - pts[q - 1]).normalized()
			return d * (float(DB.builds[n.b].param) / 60.0 * 1.4)
	return Vector3.ZERO
func _ladder() -> bool:
	for i in get_slide_collision_count(): var o = get_slide_collision(i).get_collider(); if o and o.has_meta("fid"): var n = G.fac.nodes.get(int(o.get_meta("fid"))); if n and n.b == "ladder": return true
	return false
func _hazard(dt: float) -> void:
	if G.opts.passive: _haz = 0.0; return
	var p := global_position; var ws := G.world.k.weights(p.x, p.z); var bad: float = maxf(ws[3], ws[6]) if p.y - G.world.h(p.x, p.z) < 26.0 else 0.0; var masked: bool = G.equip.head == "mask"
	_haz = move_toward(_haz, 1.0 if bad > 0.72 and not masked else 0.0, dt * 0.07)
	if _haz >= 1.0: hurt(2.2 * dt, p, true)
	hurt_t += dt
	if hurt_t > 7.0 and G.hp < 100.0: G.hp = minf(100.0, G.hp + dt * (7.0 if G.equip.body == "weave" else 3.0))
func hurt(d: float, from: Vector3, soft := false) -> void:
	if dead or locked: return
	if G.equip.body in ["plate", "weave"]: d *= 0.55
	G.hp -= d; hurt_t = 0.0
	if not soft: G.damaged.emit(d, from); shake(clampf(d * 0.02, 0.1, 0.6)); G.audio.ui("hurt"); lean = signf((global_basis * Vector3.RIGHT).dot(from - global_position)) * 0.06
	if G.hp <= 0.0: G.hp = 0.0; dead = true; G.main.die()
func heal_item() -> void:
	if G.hp < 99.0 and G.take("poultice", 1): G.hp = minf(100.0, G.hp + 55.0); G.audio.ui("heal"); G.toast.emit("Marrow Poultice", "poultice", "item")
	elif G.hp < 99.0 and G.take("marrowfruit", 1): G.hp = minf(100.0, G.hp + 15.0); G.audio.ui("heal")

# slip tubes
func enter_tube(id: int) -> void:
	var f = G.fac.nodes[id]; var at: Vector3 = f.root.position + f.root.basis * Vector3(0, 2.7, -2.2); var pts := PackedVector3Array(); var used := {}
	for hop in 60:
		var got := false
		for q in G.fac.nodes:
			var n = G.fac.nodes[q]
			if used.has(q) or not n.has("pts") or G.fac.kind(n.b) != "slip": continue
			var pp: PackedVector3Array = n.pts.duplicate()
			if pp[pp.size() - 1].distance_to(at) < 0.9: pp.reverse()
			elif pp[0].distance_to(at) >= 0.9: continue
			pts.append_array(pp); at = pp[pp.size() - 1]; used[q] = true; got = true; break
		if not got: break
	if pts.size() < 2: G.ui.warn("No Slipway attached"); return
	tube = {"pts": pts, "s": 0.0, "v": 6.0}; G.audio.ui("tube")
func _tube(dt: float) -> void:
	tube.v = minf(tube.v + dt * 14.0, 34.0); tube.s += tube.v * dt; var s: float = tube.s; var pts: PackedVector3Array = tube.pts
	for i in range(1, pts.size()):
		var l := pts[i].distance_to(pts[i - 1])
		if s <= l: global_position = pts[i - 1].lerp(pts[i], s / maxf(l, 0.001)) - Vector3.UP * 1.2; var d := (pts[i] - pts[i - 1]).normalized(); yaw = lerp_angle(yaw, atan2(-d.x, -d.z), dt * 5.0); pitch = lerpf(pitch, asin(clampf(d.y, -1, 1)) * 0.7, dt * 4.0); return
		s -= l
	var d := (pts[pts.size() - 1] - pts[pts.size() - 2]).normalized(); global_position = pts[pts.size() - 1] + d * 1.2 - Vector3.UP; velocity = d * tube.v * 0.7; tube = {}

# ---------------------------------------------------------------- camera and hands
func toggle_over() -> void:
	if not G.has("e:kestrel") or not G.owned.has("kestrel"): G.ui.warn("The Kestrel has to be built at a Workshop first"); return
	over = not over; over_pos = global_position; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if over else Input.MOUSE_MODE_CAPTURED; G.audio.ui("kestrel"); G.event.emit("kestrel")
func _process(dt: float) -> void:
	if G.main == null or not G.main.playing or cam == null: return
	if locked: return
	trauma = maxf(0.0, trauma - dt * 1.6); dip = lerpf(dip, 0.0, 1.0 - exp(-dt * 7.0)); lean = lerpf(lean, 0.0, 1.0 - exp(-dt * 5.0))
	var hs := Vector2(velocity.x, velocity.z).length(); var on := is_on_floor()
	bob += dt * hs * 1.65 * (1.0 if on else 0.2); var k: float = G.set_.bob * clampf(hs / 8.0, 0.0, 1.0) * (1.0 if on else 0.0) * (1.0 - clampf(slide, 0, 1))
	var iv := Input.get_axis("left", "right") if not G.ui.blocking() else 0.0; tilt = lerpf(tilt, -iv * 0.012 + (0.05 if slide > 0.0 else 0.0), 1.0 - exp(-dt * 6.0))
	var tt := Time.get_ticks_msec() * 0.001; var sh := trauma * trauma; var off := Vector3(sin(tt * 47.0), cos(tt * 53.0), 0) * sh * 0.14
	var first := Transform3D(Basis.from_euler(Vector3(pitch - dip * 0.12 + sin(bob * 2.0) * 0.003 * k + sin(tt * 61.0) * sh * 0.03, yaw + sin(tt * 43.0) * sh * 0.03, tilt + lean + cos(bob) * 0.004 * k)), eye() + Vector3(0, -dip - absf(sin(bob)) * 0.055 * k + 0.02, 0) + Basis(Vector3.UP, yaw) * Vector3(cos(bob) * 0.03 * k, 0, 0) + off)
	if ride: first.origin = ride.seat() ; first.basis = Basis.from_euler(Vector3(pitch, yaw, ride.rotation.z * 0.4))
	over_t = move_toward(over_t, 1.0 if over else 0.0, dt * 1.1)
	if over_t > 0.0:
		if over and not G.ui.blocking():
			var v := Input.get_vector("left", "right", "fwd", "back"); over_pos += Basis(Vector3.UP, yaw) * Vector3(v.x, 0, v.y) * dt * over_h * (2.2 if Input.is_action_pressed("sprint") else 1.0); var lim := 900.0; var od := over_pos - global_position; od.y = 0.0
			if od.length() > lim: over_pos = global_position + od.normalized() * lim
			if Input.is_action_just_pressed("jump"): over_pos = global_position
		var g := maxf(G.world.h(over_pos.x, over_pos.z), 0.0); over_pos.y = lerpf(over_pos.y, g, 1.0 - exp(-dt * 3.0)); var bk := Basis(Vector3.UP, yaw) * Vector3(0, 0, 1); var o := over_pos + Vector3.UP * over_h + bk * over_h * 0.55; o += Vector3(sin(tt * 0.7), sin(tt * 0.9), cos(tt * 0.6)) * 0.12
		var top := Transform3D(Basis.looking_at(over_pos - o, Vector3.UP), o); var s := smoothstep(0.0, 1.0, over_t); first = first.interpolate_with(top, s); G.audio.duck_music(0.0)
	cam.global_transform = first; var ft: float = G.set_.fov + (7.0 if hs > 7.6 and not ride else 0.0) + (12.0 if not tube.is_empty() else 0.0) + (6.0 if ride else 0.0); cam.fov = lerpf(cam.fov, ft, 1.0 - exp(-dt * 5.0))
	G.atmos.under = 1.0 if cam.global_position.y < G.world.water_level(cam.global_position.x, cam.global_position.z) - 0.05 else 0.0
	_hands(dt, hs, on); _scan(dt); _aim(dt)
	_attack(dt)
func _hands(dt: float, hs: float, on: bool) -> void:
	hands.visible = over_t < 0.05 and ride == null and tube.is_empty() and G.set_.hud
	var building: bool = G.main.builder.mode != ""; var show := {}
	show["fp_sounder"] = true
	if building: show["fp_glove"] = true
	elif weapon != "": show[{"mallet": "fp_mallet", "mallet2": "fp_bell", "caster": "fp_caster", "caster2": "fp_caster2"}[weapon]] = true
	_mm = _mm.lerp(Vector2.ZERO, 1.0 - exp(-dt * 10.0)); swing = maxf(0.0, swing - dt * 2.8); recoil = lerpf(recoil, 0.0, 1.0 - exp(-dt * 12.0))
	var sway := Vector3(-_mm.x, _mm.y, 0) * 0.00035; var b := Vector3(cos(bob) * 0.012, -absf(sin(bob)) * 0.014, 0) * clampf(hs / 7.0, 0, 1) * (1.0 if on else 0.3); var br := sin(Time.get_ticks_msec() * 0.0016) * 0.003
	for t in held:
		var n: Node3D = held[t]; n.visible = show.has(t)
		if not n.visible: continue
		n.scale = Vector3.ONE * 0.9
		if t == "fp_sounder": var up := 1.0 if scan_r >= 0.0 else 0.0; n.position = n.position.lerp(Vector3(-0.27, -0.25 + br + up * 0.07, -0.44) + sway + b, 1.0 - exp(-dt * 14.0)); n.rotation = Vector3(0.35, PI - 0.25, 0.12)
		else:
			var s := swing; var sw := sin(minf(1.0, (1.0 - s) * 1.6) * PI) if s > 0.0 else 0.0; var low := 0.0 if reload_t <= 0.0 else sin(clampf(reload_t / 1.2, 0, 1) * PI) * 0.16
			n.position = n.position.lerp(Vector3(0.25 - sw * 0.12, -0.23 + br + sw * 0.05 - low, -0.42 - sw * 0.16 + recoil * 0.09) + sway + b, 1.0 - exp(-dt * 18.0))
			n.rotation = Vector3(-0.1 + sw * 1.3 - recoil * 0.25 + low * 2.0, PI + 0.06, -0.12 - sw * 0.5) if weapon.begins_with("mallet") or t == "fp_glove" else Vector3(-recoil * 0.3 + low * 2.0, PI + 0.03, 0)
			if weapon.begins_with("mallet") and t != "fp_glove": n.rotation.x = -(0.15 - sw * 1.3)
func _cycle(s: int) -> void:
	var o := [""]
	for w in ["mallet", "mallet2", "caster", "caster2"]: if G.owned.has(w): o.append(w)
	var i := (o.find(weapon) + s + o.size()) % o.size(); weapon = o[i]; G.equip.weapon = weapon; mag = 0 if weapon.begins_with("caster") else 0; reload_t = 0.0; G.audio.ui("click")
	if weapon.begins_with("caster"): _reload()

# ---------------------------------------------------------------- sounder
func scan() -> void:
	if scan_r >= 0.0: return
	scan_r = 0.0; scan_at = global_position; G.audio.ui("scan"); G.event.emit("scan")
	var R := 600.0 if G.owned.has("sounder2") else 320.0; pings = []
	for i in DB.layout.nodes.size():
		var n = DB.layout.nodes[i]; var d := Vector2(n.x - scan_at.x, n.z - scan_at.z).length()
		if d < R: G.flags["node%d" % i] = true; pings.append({"pos": Vector3(n.x, G.world.h(n.x, n.z) + 3.0, n.z), "icon": {"geyser": "b_vent", "crude": "crude", "nitrogen": "nitrogen", "murmur": "murmur"}.get(n.res, n.res), "name": "%s, %s" % [G.main.res_name(n.res), ["poor", "good", "rich"][int(n.p)]], "t": 26.0, "d": d, "used": G.fac.used_nodes.has(i)})
	for l in G.main.marks.secrets(scan_at, R * 0.6): pings.append({"pos": l[0], "icon": "", "name": l[1], "t": 26.0, "d": l[0].distance_to(scan_at), "used": false})
	pings.sort_custom(func(a, b): return a.d < b.d)
	if pings.size() > 14: pings.resize(14)
func _scan(dt: float) -> void:
	if scan_r >= 0.0:
		scan_r += dt * (80.0 + scan_r * 0.9); RenderingServer.global_shader_parameter_set("g_pulse", Vector4(scan_at.x, scan_at.y, scan_at.z, scan_r))
		if scan_r > 900.0: scan_r = -1.0; RenderingServer.global_shader_parameter_set("g_pulse", Vector4(0, 0, 0, -1))
	for p in pings: p.t -= dt
	if pings.size() > 0 and pings[0].t <= 0.0: pings = []

# ---------------------------------------------------------------- use and gather
func beat_ok() -> bool: var f := fposmod(G.atmos.beat, 1.0); return f < 0.16 or f > 0.84
func _aim(dt: float) -> void:
	prompt = {}; look_id = 0
	if G.ui.blocking() or over or G.main.builder.mode != "" or not tube.is_empty(): gather_t = 0.0; return
	if ride: prompt = {"verb": "Leave", "name": ride.title}; if Input.is_action_just_pressed("use"): ride.leave()
	if ride: return
	var o := cam.global_position; var d := -cam.global_basis.z; var q := PhysicsRayQueryParameters3D.create(o, o + d * 5.5, 1 | 2 | 8 | 16 | 32, [get_rid()]); q.collide_with_areas = true; var h := get_world_3d().direct_space_state.intersect_ray(q); var use := Input.is_action_pressed("use"); var jp := Input.is_action_just_pressed("use")
	if h and h.collider.has_meta("act"):
		var a: Dictionary = h.collider.get_meta("act"); prompt = {"verb": a.verb, "name": a.name, "icon": a.get("icon", "")}
		if a.get("hold", 0.0) > 0.0: gather_t = gather_t + dt / a.hold if use else 0.0; prompt["prog"] = gather_t; if gather_t >= 1.0: gather_t = 0.0; a.fn.call()
		elif jp: a.fn.call()
		return
	if h and int(h.collider.get_meta("fid", 0)) > 0:
		var id := int(h.collider.get_meta("fid")); look_id = id; var n = G.fac.nodes.get(id)
		if n:
			var v: String = G.main.verb_of(id)
			if v != "": prompt = {"verb": v, "name": DB.builds[n.b].name, "fid": id}; if jp: G.main.use(id)
			if v != "": return
	if h and h.collider.has_meta("train"): prompt = {"verb": "Board", "name": "Train"}; if jp: G.main.use_train(int(h.collider.get_meta("train")))
	if not prompt.is_empty(): return
	# ore by hand
	var foot: Vector3 = h.position if h else o + d * 4.0; var ni: int = G.main.marks.node_at(foot, 6.5)
	if ni >= 0 and DB.c.nodes[DB.layout.nodes[ni].res] == "miner":
		var res: String = DB.layout.nodes[ni].res; prompt = {"verb": "Mine", "name": DB.item_name(res), "icon": res, "prog": gather_t, "beat": true}
		if use or jp: _mine(dt, res, foot, jp)
		else: gather_t = maxf(0.0, gather_t - dt * 0.6)
		return
	var pk := G.world.pick(o, d, 4.2)
	if not pk.is_empty():
		prompt = {"verb": "Gather", "name": DB.item_name(pk.item), "icon": pk.item, "prog": gather_t}
		if use:
			gather_t += dt / (0.35 if pk.set < 2 else 0.9)
			if gather_t >= 1.0: gather_t = 0.0; G.world.harvest(pk); var n: int = pk.n * (2 if G.has("x:harvest") else 1); G.add(pk.item, n); G.stats.gathered += n; swing = 1.0; G.audio.at("rustle" if pk.item in ["reedpulp", "marrowfruit"] else "chop", pk.pos); G.event.emit("gathered:" + pk.item)
		else: gather_t = 0.0
func _mine(dt: float, res: String, at: Vector3, tap: bool) -> void:
	## Holding digs steadily. Tapping on the beat lands early and brings double.
	var r := 1.0 if weapon.begins_with("mallet") else 0.7
	gather_t += dt * r / 0.55
	var good := tap and beat_ok() and gather_t > 0.2
	if gather_t >= 1.0 or good:
		gather_t = 0.0 if not good else 0.21; swing = 1.0; var n := 2 if good else 1
		if weapon == "mallet2": n += 1
		G.add(res, n); G.stats.gathered += n; G.main.builder.spark(at, DB.col(res, "b"), 14 if good else 6, 5.0); G.audio.at("mine_beat" if good else "mine", at); shake(0.08); G.event.emit("mined:" + res)
		if good: on_beat_t = 0.4

# ---------------------------------------------------------------- striking
func _attack(dt: float) -> void:
	cool -= dt; on_beat_t -= dt
	if reload_t > 0.0: reload_t -= dt; if reload_t <= 0.0: _loaded()
	if weapon == "" or G.main.builder.mode != "" or G.ui.blocking() or over or ride or not Input.is_action_pressed("fire") or cool > 0.0 or reload_t > 0.0: return
	if weapon.begins_with("mallet") and Input.is_action_just_pressed("fire"): _melee()
	elif weapon == "caster" and Input.is_action_just_pressed("fire") or weapon == "caster2": _shoot()
func _melee() -> void:
	cool = 0.42; swing = 1.0; var good := beat_ok(); G.audio.at("swing", cam.global_position)
	await get_tree().create_timer(0.12).timeout
	var o := cam.global_position; var d := -cam.global_basis.z; var hit := false
	for c in G.main.fauna.around(o + d * 1.8, 2.4):
		c.hit(DMG[weapon] * (1.6 if good else 1.0), o, true); hit = true
	var q := PhysicsRayQueryParameters3D.create(o, o + d * 3.4, 1 | 2 | 16, [get_rid()]); q.collide_with_areas = true; var h := get_world_3d().direct_space_state.intersect_ray(q)
	if h and not hit:
		G.main.builder.spark(h.position, Color("ffd090") if h.collider.has_meta("fid") else Color("a0907a"), 8, 4.0); G.audio.at("ring" if h.collider.has_meta("fid") or h.collider.has_meta("ruin") else "thud", h.position); shake(0.12)
		if h.collider.has_meta("ruin"): G.main.marks.struck(h.collider, good)
	if good: on_beat_t = 0.4; G.event.emit("onbeat")
func _reload() -> void:
	if not weapon.begins_with("caster"): return
	for a in ["shard_clip", "burst_clip", "rivets"] if mag_type != "rivets" else ["rivets", "burst_clip", "shard_clip"]:
		if G.count(a) > 0 and reload_t <= 0.0: mag_type = a; reload_t = 1.2 if weapon == "caster" else 1.7; G.audio.ui("reload"); return
	G.ui.warn("Out of clips. Rivet Clips come from the Fabricator or your pockets")
func _loaded() -> void: if G.take(mag_type, 1): mag = 12 if weapon == "caster" else 30
func _shoot() -> void:
	if mag <= 0: _reload(); cool = 0.4; return
	mag -= 1; var good := beat_ok(); cool = 0.24 if weapon == "caster" else 0.105; recoil = 1.0; shake(0.10); pitch += 0.006; G.audio.at("shot", cam.global_position)
	var o := cam.global_position; var d := (-cam.global_basis.z + Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * (0.004 if weapon == "caster" else 0.022)).normalized(); var q := PhysicsRayQueryParameters3D.create(o, o + d * 260.0, 1 | 2 | 8, [get_rid()]); var h := get_world_3d().direct_space_state.intersect_ray(q); var e: Vector3 = h.position if h else o + d * 260.0
	var dm: float = DMG[weapon] * {"rivets": 1.0, "shard_clip": 1.9, "burst_clip": 1.1}[mag_type] * (1.5 if good else 1.0)
	if h and h.collider.has_meta("beast"): h.collider.get_meta("beast").hit(dm, o, false); G.ui.hitmark(good)
	if h and mag_type == "burst_clip": for c in G.main.fauna.around(h.position, 4.0): c.hit(dm * 0.8, h.position, false)
	if h: G.main.builder.spark(h.position, Color("7affe0") if mag_type == "shard_clip" else Color("ffb060"), 30 if mag_type == "burst_clip" else 8, 9.0 if mag_type == "burst_clip" else 5.0)
	if good: on_beat_t = 0.4
	_tracer(cam.global_transform * Vector3(0.22, -0.16, -0.7), e, Color("8affea") if mag_type == "shard_clip" else Color("ffc070"))
func _tracer(a: Vector3, b: Vector3, c: Color) -> void:
	var m := MeshInstance3D.new(); var bx := BoxMesh.new(); var l := minf(a.distance_to(b), 60.0); bx.size = Vector3(0.02, 0.02, l); m.mesh = bx; var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = c * 4.0; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.material_override = mt; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; G.main.add_child(m); m.global_position = a.lerp(b, 0.5) if l < 60.0 else a + (b - a).normalized() * 30.0
	if a.distance_to(b) > 0.2: m.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	var tw := m.create_tween(); tw.tween_property(mt, "albedo_color", Color(0, 0, 0, 0), 0.12); tw.tween_callback(m.queue_free)
