class_name Fauna extends Node3D
## Creatures. Terrain-following movers with procedural gaits; hostile ones guard, circle, strike and go home.
const SP := {
	"mumbler": {"hp": 60, "v": 1.6, "run": 5.0, "size": 1.3, "h": 1.5, "good": true, "drop": [["reedpulp", 6]]}, "lanternback": {"hp": 400, "v": 1.1, "run": 2.4, "size": 3.4, "h": 3.4, "good": true, "drop": [["glowsac", 4]]},
	"skein": {"hp": 14, "v": 7.0, "run": 11.0, "size": 0.9, "h": 0.4, "good": true, "fly": 26.0, "drop": []}, "thimblewick": {"hp": 8, "v": 1.8, "run": 6.0, "size": 0.5, "h": 0.5, "good": true, "drop": [["marrowfruit", 1]]},
	"glasshound": {"hp": 70, "v": 2.4, "run": 9.4, "size": 1.0, "h": 1.1, "dmg": 12, "see": 34.0, "reach": 2.6, "cd": 1.6, "drop": [["carapace", 2], ["raw_quartz", 4]]}, "spitter": {"hp": 95, "v": 1.3, "run": 3.4, "size": 1.3, "h": 1.2, "dmg": 15, "see": 48.0, "reach": 34.0, "cd": 2.8, "drop": [["carapace", 3], ["sulfur", 6]]},
	"warden": {"hp": 320, "v": 1.5, "run": 5.2, "size": 2.0, "h": 5.8, "dmg": 30, "see": 38.0, "reach": 6.4, "cd": 2.6, "drop": [["carapace", 6], ["glowsac", 3], ["mycel", 8]]}, "rimewalker": {"hp": 240, "v": 1.8, "run": 7.2, "size": 2.2, "h": 3.0, "dmg": 25, "see": 46.0, "reach": 5.0, "cd": 2.2, "drop": [["carapace", 6], ["quartz_crystal", 6]]},
	"unstrung": {"hp": 2600, "v": 2.4, "run": 8.0, "size": 2.6, "h": 7.4, "dmg": 34, "see": 90.0, "reach": 8.0, "cd": 2.0, "drop": [["resonator", 4], ["cantite", 60]]}, "leviathan": {"hp": 1e9, "v": 14.0, "run": 14.0, "size": 14.0, "h": 0.0, "good": true, "fly": 260.0, "drop": []}}
var beasts := []
var nests := {}        # index -> [Beast]
var shots := []
var _t := 0.0
var alarm := 0.0

func around(p: Vector3, r: float) -> Array:
	var o := []
	for b in beasts: if is_instance_valid(b) and b.hp > 0.0 and (b.mid() - p).length() < r + b.d.size * 0.6: o.append(b)
	return o
func _process(dt: float) -> void:
	if G.main == null or not G.main.playing or G.player == null: return
	alarm = maxf(0.0, alarm - dt)
	_t -= dt
	if _t <= 0.0: _t = 0.7; _stream()
	for s in shots.duplicate():
		s.v.y -= 9.0 * dt; s.n.position += s.v * dt; s.t -= dt; var p: Vector3 = s.n.position; var hit: bool = p.distance_to(G.player.global_position + Vector3.UP) < 1.5
		if hit or s.t < 0.0 or p.y < G.world.h(p.x, p.z):
			if p.distance_to(G.player.global_position + Vector3.UP) < 3.0: G.player.hurt(s.d * (1.0 if hit else 0.5), p)
			G.main.builder.spark(p, Color("ff7a30"), 34, 8.0); G.audio.at("burst", p); s.n.queue_free(); shots.erase(s)
func _stream() -> void:
	var f: Vector3 = G.world.focus; var L: Array = G.main.marks.data.get("nests", [])
	for i in L.size():
		var n = L[i]; var far := 260.0 if n.sp not in ["skein", "leviathan", "lanternback"] else (420.0 if n.sp != "leviathan" else 9999.0); var d := Vector2(n.x - f.x, n.z - f.z).length()
		if not nests.has(i) and d < far:
			if n.sp == "leviathan" and G.phase < (1 if i % 2 == 0 else 0): continue
			var key := "nest%d" % i
			if G.flags.has(key) and (n.sp == "unstrung" or G.play_time - float(G.flags[key]) < 2400.0 or _settled(n)): continue
			if G.opts.passive and n.sp == "unstrung": continue
			nests[i] = []
			for q in int(n.n): var b := Beast.new(); b.fauna = self; b.sp = n.sp; b.nest = i; b.home = Vector3(n.x, 0, n.z); b.ter = n.r; add_child(b); b.place(Vector3(n.x + randf_range(-1, 1) * n.r * 0.5, 0, n.z + randf_range(-1, 1) * n.r * 0.5)); nests[i].append(b); beasts.append(b)
		elif nests.has(i) and d > far + 90.0:
			for b in nests[i]: if is_instance_valid(b): b.queue_free(); beasts.erase(b)
			nests.erase(i)
	beasts = beasts.filter(func(b): return is_instance_valid(b))
func _settled(n: Dictionary) -> bool:
	for id in G.fac.nodes: var p: Vector3 = G.fac.nodes[id].root.position; if absf(p.x - n.x) < 70.0 and absf(p.z - n.z) < 70.0: return true
	return false
func died(b: Beast) -> void:
	beasts.erase(b); G.stats.slain += 0 if b.d.has("good") else 1
	if nests.has(b.nest): nests[b.nest].erase(b); if nests[b.nest].is_empty(): G.flags["nest%d" % b.nest] = G.play_time; nests.erase(b.nest); if not b.d.has("good"): G.event.emit("cleared:" + b.sp)
	for q in b.d.drop: G.main.drop_items(b.global_position + Vector3(randf() - 0.5, 0.6, randf() - 0.5), q[0], q[1], false)
	G.event.emit("slain:" + b.sp)
func warded(p: Vector3) -> bool:
	for id in G.fac.of("ward"): var n = G.fac.nodes[id]; if n.root.position.distance_to(p) < (110.0 if G.has("x:ward") else 70.0) and n.st.x != 4.0: return true
	return false
func wipe() -> void:
	for b in beasts: if is_instance_valid(b): b.queue_free()
	beasts = []; nests = {}; for s in shots: s.n.queue_free()
	shots = []

class Beast extends Node3D:
	var fauna: Fauna; var sp := ""; var nest := 0; var home := Vector3.ZERO; var ter := 50.0; var d := {}; var hp := 1.0; var vis: Node3D; var body: Node3D; var parts := {}; var goal := Vector3.ZERO; var vel := Vector3.ZERO; var mood := "graze"; var tm := 0.0; var cd := 1.0; var ph := randf() * 9.0; var act := 0.0; var atk := 0.0; var struck := 0.0; var gone := 0.0; var ab: AnimatableBody3D; var mis := []; var angry := 0.0; var sign_ := 1.0 if randf() < 0.5 else -1.0; var y_off := 0.0; var seed_ := randf(); var voice := randf_range(4, 14); var slowt := 0.0
	func _ready() -> void:
		d = Fauna.SP[sp]; hp = d.hp; vis = DB.actor(sp); add_child(vis); body = vis.get_child(0); physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		for n in body.find_children("*", "Node3D", true, false): parts[String(n.name).get_slice(".", 1) if "." in String(n.name) else String(n.name)] = n
		for n in [body] + body.find_children("*", "MeshInstance3D", true, false): if n is MeshInstance3D: mis.append(n)
		var s := randf_range(0.88, 1.12) if sp != "leviathan" else 1.0; vis.scale = Vector3.ONE * s; goal = global_position; mood = "graze"
		if sp != "leviathan":
			ab = AnimatableBody3D.new(); ab.sync_to_physics = false; ab.collision_layer = 8; ab.collision_mask = 0; ab.set_meta("beast", self); var cs := CollisionShape3D.new(); var cp := CapsuleShape3D.new(); cp.radius = d.size * 0.55; cp.height = maxf(d.h * 1.15, d.size * 1.15); cs.shape = cp; cs.position.y = maxf(d.h * 0.62, d.size * 0.5); ab.add_child(cs); add_child(ab)
		if sp in ["lanternback", "unstrung", "warden"]: var l := OmniLight3D.new(); l.light_color = Color(DB.HIDE[sp][4]); l.omni_range = 16.0; l.light_energy = 2.4; l.position.y = d.h; l.distance_fade_enabled = true; l.distance_fade_begin = 120.0; l.light_volumetric_fog_energy = 2.5; add_child(l)
		for m in mis: m.visibility_range_end = 380.0 if sp != "leviathan" else 5200.0
	func place(p: Vector3) -> void: global_position = Vector3(p.x, G.world.h(p.x, p.z) + (d.get("fly", 0.0) if d.has("fly") else 0.0), p.z); goal = global_position; rotation.y = randf() * TAU
	func mid() -> Vector3: return global_position + Vector3.UP * maxf(d.h * 0.6, 0.3)
	func hostile() -> bool: return not d.has("good") and not G.opts.passive
	func hit(n: float, from: Vector3, melee: bool) -> void:
		if hp <= 0.0: return
		hp -= n; struck = 1.0; angry = 14.0; G.audio.at("hit", mid(), 0.0, 1.0 if d.size > 1.5 else 1.4); G.ui.number(mid(), n)
		if melee and d.size < 2.0: vel += (global_position - from).normalized() * 6.0
		if sp == "unstrung" and randf() < 0.1: G.event.emit("boss_hit")
		if nest in fauna.nests: for b in fauna.nests[nest]: if is_instance_valid(b) and not d.has("good"): b.angry = 14.0
		if hp <= 0.0:
			gone = 0.001; fauna.died(self)
			if ab: ab.queue_free(); ab = null
			G.audio.at("shatter" if sp in ["glasshound", "rimewalker", "unstrung"] else "fall", mid())
		elif d.has("good"): mood = "flee"; tm = 5.0; goal = global_position + (global_position - from).normalized() * 30.0
	func _process(dt: float) -> void:
		if gone > 0.0:
			gone += dt / 1.6; for m in mis: m.set_instance_shader_parameter("dissolve", clampf(gone, 0.0, 1.0))
			vis.position.y -= dt * 0.3 * d.size; vis.rotation.z = lerpf(vis.rotation.z, 0.7, dt * 2.0)
			if gone >= 1.0: queue_free()
			return
		if not G.main.playing or G.player == null: return
		var pp: Vector3 = G.player.global_position; var to := pp - global_position; var dist := to.length()
		if d.has("fly"): _fly(dt, dist); return
		slowt -= dt; tm -= dt; cd -= dt; angry -= dt; voice -= dt; struck = maxf(0.0, struck - dt * 4.0); atk = maxf(0.0, atk - dt * 1.7)
		if voice < 0.0: voice = randf_range(6, 18); if dist < 70.0: G.audio.at("voice_" + sp, mid(), 0.0, randf_range(0.9, 1.1))
		if slowt <= 0.0: slowt = 0.25; _think(pp, dist)
		var dir := goal - global_position; dir.y = 0.0; var L := dir.length(); var sp_: float = d.run if mood in ["hunt", "flee", "home"] else d.v
		var want := dir / maxf(L, 0.01) * sp_ * clampf(L / 1.5, 0.0, 1.0) if L > 0.6 else Vector3.ZERO
		if atk > 0.35: want *= 0.15
		vel = vel.lerp(want, 1.0 - exp(-dt * 4.0)); var np := global_position + vel * dt; var gh: float = G.world.h(np.x, np.z)
		if G.world.water_level(np.x, np.z) > gh + 0.9 and sp not in ["warden", "lanternback"]: goal = home; np = global_position; gh = G.world.h(np.x, np.z); vel *= 0.5
		elif gh - global_position.y > 2.2 * dt * 14.0 + 0.6: np = global_position; gh = global_position.y; goal = home + Vector3(randf() - 0.5, 0, randf() - 0.5) * ter
		for b in fauna.beasts: if b != self and is_instance_valid(b) and not b.d.has("fly"): var s: Vector3 = np - b.global_position; s.y = 0; var l := s.length(); var m: float = (d.size + b.d.size) * 0.75; if l < m and l > 0.01: np += s / l * (m - l) * dt * 4.0
		global_position = Vector3(np.x, lerpf(global_position.y, gh, 1.0 - exp(-dt * 12.0)), np.z)
		var hs := Vector2(vel.x, vel.z).length(); var face := vel if hs > 0.4 else (to if mood == "hunt" else Vector3.ZERO)
		if face.length() > 0.1: rotation.y = lerp_angle(rotation.y, atan2(face.x, face.z), 1.0 - exp(-dt * (6.0 if mood == "hunt" else 2.5)))
		if dist < 170.0: _anim(dt, hs, to, dist)
	func _think(pp: Vector3, dist: float) -> void:
		if d.has("good"):
			if mood == "flee" and tm > 0.0: return
			if sp == "thimblewick" and dist < 6.0: mood = "flee"; tm = 2.0; goal = global_position + (global_position - pp).normalized() * 12.0; return
			if sp == "mumbler" and dist < 14.0 and dist > 4.0 and G.player.velocity.length() < 3.0 and seed_ > 0.4: mood = "curious"; goal = pp + (global_position - pp).normalized() * 4.0; return
			if tm <= 0.0 or mood == "flee": mood = "graze"; tm = randf_range(4, 12); goal = home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * ter if randf() < 0.6 else global_position
			return
		var see: float = d.see * (0.5 if G.has("x:quiet") else 1.0) * (1.35 if G.atmos.day < 0.24 or G.atmos.day > 0.76 else 1.0) * (0.55 if G.player.crouch > 0.5 else 1.0); var hd := Vector2(global_position.x - home.x, global_position.z - home.z).length()
		if hostile() and not G.player.dead and not G.player.over and (dist < see or angry > 0.0) and hd < ter + 55.0 and not fauna.warded(pp):
			if mood != "hunt": mood = "hunt"; G.audio.at("alert_" + sp if false else "alert", mid(), 0.0, 1.2 if d.size < 1.5 else 0.7); G.event.emit("met:" + sp); for b in fauna.nests.get(nest, []): if is_instance_valid(b): b.angry = maxf(b.angry, 6.0)
			fauna.alarm = 8.0; var side := Vector3(-(pp - global_position).z, 0, (pp - global_position).x).normalized() * sign_
			if d.reach > 20.0: goal = pp + (global_position - pp).normalized() * 20.0 + side * 6.0
			elif cd > 0.35 and d.size < 1.5: goal = pp + (global_position - pp).normalized().rotated(Vector3.UP, 0.7 * sign_) * 6.0
			else: goal = pp
			if cd <= 0.0 and dist < d.reach + d.size: _strike(pp)
		else:
			if mood == "hunt": mood = "home"; goal = home; tm = 6.0
			if tm <= 0.0: mood = "graze"; tm = randf_range(3, 9); goal = home + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * ter * 0.6
	func _strike(pp: Vector3) -> void:
		cd = d.cd * randf_range(0.85, 1.25); atk = 1.0; sign_ *= -1.0 if randf() < 0.4 else 1.0; G.audio.at("strike", mid(), 0.0, 1.3 if d.size < 1.5 else 0.8)
		if sp == "spitter" or (sp == "unstrung" and global_position.distance_to(pp) > 14.0):
			for i in 1 if sp == "spitter" else 3:
				var o := mid() + global_basis.z * 0.8 + Vector3.UP * 0.6; var t: Vector3 = pp + Vector3.UP + G.player.velocity * 0.5 - o; var tf := t.length() / 20.0; var m := MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 0.22; s.height = 0.44; m.mesh = s; m.material_override = DB.hide_mat("spitter", "ember") if sp == "spitter" else DB.hide_mat("unstrung", "bio"); fauna.add_child(m); m.position = o; m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var l := OmniLight3D.new(); l.light_color = Color("ff7a30") if sp == "spitter" else Color("50ffe0"); l.omni_range = 8.0; l.light_energy = 3.0; m.add_child(l); fauna.shots.append({"n": m, "v": t / tf + Vector3.UP * 4.5 * tf + Vector3(randf() - 0.5, 0, randf() - 0.5) * (0.5 + i * 3.0), "t": 5.0, "d": d.dmg})
			return
		if d.size < 1.5: vel = (pp - global_position).normalized() * 13.0
		await get_tree().create_timer(0.32 if d.size < 1.5 else 0.55).timeout
		if not is_inside_tree() or hp <= 0.0: return
		var dd := global_position.distance_to(G.player.global_position)
		if dd < d.reach + d.size * 0.7: G.player.hurt(d.dmg, mid()); G.player.velocity += (G.player.global_position - global_position).normalized() * (4.0 + d.size * 3.0) + Vector3.UP * d.size * 1.4
		if d.size >= 2.0: G.main.builder.spark(global_position + global_basis.z * d.reach * 0.7, Color("a09070"), 30, 7.0); if dd < 30.0: G.player.shake(0.4)
	func _anim(dt: float, hs: float, to: Vector3, dist: float) -> void:
		act = lerpf(act, clampf(hs / d.v, 0.0, 1.6), 1.0 - exp(-dt * 6.0)); ph += dt * (0.6 + hs * (2.6 / maxf(d.size, 0.4))); var t := Time.get_ticks_msec() * 0.001 + seed_ * 20.0; var amp := 0.5 * clampf(act, 0.0, 1.0) * (0.7 if d.size > 2.5 else 1.0); var n := 0
		var bt := exp(-fposmod(G.atmos.beat, 1.0) * 3.0)
		for k in parts:
			var p: Node3D = parts[k]
			if k.begins_with("leg"): var i := int(k.substr(3)); var o := (0.0 if (i + i / 2) % 2 == 0 else PI); p.rotation.x = sin(ph + o) * amp
			elif k.begins_with("shin"): var i := int(k.substr(4)); var o := (0.0 if (i + i / 2) % 2 == 0 else PI); p.rotation.x = -maxf(0.0, cos(ph + o)) * amp * 1.2
			elif k.begins_with("tail"): p.rotation.y = sin(t * 1.7) * 0.3; p.rotation.x = sin(t * 1.1) * 0.12
			elif k == "head":
				var l = global_transform.affine_inverse() * (G.player.global_position + Vector3.UP * 1.4) - body.position; var see = dist < 24.0 and l.z > 0.0
				p.rotation.y = lerp_angle(p.rotation.y, clampf(atan2(l.x, l.z), -0.8, 0.8) if see else sin(t * 0.5) * 0.4, dt * 4.0); p.rotation.x = lerpf(p.rotation.x, (0.35 + 0.2 * sin(t * 0.9) if mood == "graze" and hs < 0.4 else -atk * 0.7 * sin(atk * PI)), dt * 6.0)
			elif k.begins_with("arm"): var s := 1.0 if k.ends_with("0") else -1.0; p.rotation.x = sin(ph * 0.5 + s) * 0.3 * amp - sin(atk * PI) * 1.9; p.rotation.z = s * 0.15
			elif k.begins_with("fore"): p.rotation.x = -0.3 - sin(atk * PI) * 0.6
			elif k == "halo": p.rotation.z += dt * (0.4 + angry * 0.05)
		vis.position.y = absf(sin(ph)) * 0.06 * d.size * act + (0.03 * d.size * sin(t * 1.3)) + bt * 0.02 * d.size; vis.rotation.x = -sin(atk * PI) * 0.18 if d.size < 1.5 else 0.0
		var g: Vector3 = Vector3(G.world.h(global_position.x - 1, global_position.z) - G.world.h(global_position.x + 1, global_position.z), 2.0, G.world.h(global_position.x, global_position.z - 1) - G.world.h(global_position.x, global_position.z + 1)).normalized()
		if d.size < 2.5: var lf := global_basis.inverse() * g; vis.rotation.x += lerpf(0.0, atan2(lf.z, lf.y), 0.7); vis.rotation.z = -atan2(lf.x, lf.y) * 0.6
		for m in mis: m.set_instance_shader_parameter("hurt", struck); m.set_instance_shader_parameter("excite", clampf(bt * 0.6 + (0.6 if mood == "hunt" else 0.0), 0.0, 1.2))
	func _fly(dt: float, dist: float) -> void:
		var t := Time.get_ticks_msec() * 0.001 * (0.05 if sp == "leviathan" else 0.16) + seed_ * (0.6 if sp == "skein" else 0.0) + (nest % 7) * 0.9; var r: float = ter * (0.6 + 0.3 * sin(t * 2.3 + seed_ * 4.0)); var gh: float = maxf(G.world.h(home.x, home.z), 0.0)
		var p := home + Vector3(cos(t) * r + sin(seed_ * 60.0) * 5.0, 0, sin(t * 1.3) * r + cos(seed_ * 40.0) * 5.0); p.y = gh + d.fly + sin(t * 3.1 + seed_ * 6.0) * d.fly * 0.25
		if sp == "skein" and hp > 0.0: p.y = maxf(p.y, G.world.h(p.x, p.z) + 9.0)
		var v := (p - global_position); vel = vel.lerp(v.limit_length(d.v * (1.6 if v.length() > 20 else 1.0)), 1.0 - exp(-dt * 1.5)); global_position += vel * dt; struck = maxf(0.0, struck - dt * 4.0)
		if vel.length() > 0.2: rotation.y = lerp_angle(rotation.y, atan2(vel.x, vel.z), dt * (2.0 if sp == "skein" else 0.3)); vis.rotation.x = lerpf(vis.rotation.x, -clampf(vel.y / vel.length(), -0.5, 0.5), dt)
		var f := Time.get_ticks_msec() * 0.001 * (7.0 if sp == "skein" else 0.5) + seed_ * 9.0
		if parts.has("wingl"): parts.wingl.rotation.z = sin(f) * 0.6; parts.wingr.rotation.z = -sin(f) * 0.6
		if parts.has("finl"): parts.finl.rotation.z = sin(f) * 0.22; parts.finr.rotation.z = -sin(f) * 0.22; parts.tail.rotation.x = sin(f - 1.0) * 0.18
		if sp == "leviathan": voice -= dt; if voice < 0.0: voice = randf_range(40, 90); if dist < 1800.0: G.audio.at("voice_leviathan", global_position, 6.0)
