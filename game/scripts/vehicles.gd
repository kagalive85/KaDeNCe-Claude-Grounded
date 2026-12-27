class_name Skimmer extends Node3D
## Hover sled. Rides land, water and floors alike.
var title := "Skimmer"
var vel := Vector3.ZERO
var vis: Node3D
var on := false
var hum: AudioStreamPlayer3D
var tilt := Vector2.ZERO
var _light: SpotLight3D
func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; vis = DB.actor("skimmer"); add_child(vis)
	var b := AnimatableBody3D.new(); b.sync_to_physics = false; b.collision_layer = 2; b.collision_mask = 0; var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4.2, 1.2, 5.6); cs.shape = bx; cs.position.y = 1.0; b.add_child(cs); b.set_meta("act", {"verb": "Ride", "name": "Skimmer", "fn": enter}); add_child(b)
	_light = SpotLight3D.new(); _light.position = Vector3(0, 1.2, 2.9); _light.rotation = Vector3(-0.12, PI, 0); _light.spot_range = 70.0; _light.spot_angle = 32.0; _light.light_energy = 20.0; _light.light_color = Color("ffe0b0"); _light.visible = false; add_child(_light)
	hum = G.audio.loop3d("skim", self); hum.volume_db = -60.0
func seat() -> Vector3: return global_transform * Vector3(0, 2.35, -0.5)
func enter() -> void: on = true; G.player.ride = self; G.player.yaw = rotation.y + PI; G.player._cs.disabled = true; _light.visible = true; G.audio.at("ignite", global_position); G.event.emit("skimmer")
func leave() -> void: on = false; G.player.ride = null; G.player._cs.disabled = false; G.player.global_position = global_transform * Vector3(3.2, 1.0, 0); G.player.velocity = vel * 0.4; G.player.reset_physics_interpolation(); _light.visible = false
func _ground(p: Vector3) -> float:
	var g := maxf(G.world.h(p.x, p.z), G.world.water_level(p.x, p.z)); var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 12.0, 2); q.exclude = [get_child(1).get_rid()]; var h := get_world_3d().direct_space_state.intersect_ray(q); return maxf(g, h.position.y) if h else g
func _process(dt: float) -> void:
	if not G.main.playing: return
	var iv := Vector2.ZERO; var boost := false
	if on and not G.ui.blocking(): iv = Input.get_vector("left", "right", "fwd", "back"); boost = Input.is_action_pressed("sprint")
	var f := global_basis.z; var top := 34.0 if boost else 22.0; var hv := Vector3(vel.x, 0, vel.z)
	rotation.y -= iv.x * dt * lerpf(1.5, 0.85, clampf(hv.length() / 34.0, 0, 1)); hv = hv.lerp(f * -iv.y * top * (1.0 if iv.y < 0 else 0.4), 1.0 - exp(-dt * (1.1 if iv.y != 0 else 0.5))); hv -= global_basis.x * hv.dot(global_basis.x) * minf(1.0, dt * 2.2)
	var p := global_position; var g := maxf(_ground(p), _ground(p + hv.normalized() * minf(hv.length() * 0.18, 5.0) + Vector3(0, 0.01, 0)) - 0.3); var want := g + 1.0 + sin(Time.get_ticks_msec() * 0.002) * 0.06
	vel.y = lerpf(vel.y, clampf((want - p.y) * 5.0, -16.0, 14.0), 1.0 - exp(-dt * 7.0)); var ahead := _ground(p + hv.normalized() * 3.2)
	if ahead - p.y > 2.6: hv *= maxf(0.0, 1.0 - dt * 14.0)
	var rq := PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.UP + hv.normalized() * (3.6 + hv.length() * dt), 3); rq.exclude = [get_child(1).get_rid()]
	if hv.length() > 0.5 and get_world_3d().direct_space_state.intersect_ray(rq): if on: G.player.shake(hv.length() * 0.01); hv *= -0.25
	vel.x = hv.x; vel.z = hv.z; global_position += vel * dt; tilt = tilt.lerp(Vector2(-iv.y * 0.07 + vel.y * 0.012, iv.x * 0.22 * clampf(hv.length() / 16.0, 0, 1)), 1.0 - exp(-dt * 4.0)); vis.rotation = Vector3(-tilt.x * -1.0, 0, -tilt.y * -1.0); rotation.z = 0.0
	for i in 2: var fan = vis.find_child("fan%d" % i, true, false); if fan: fan.rotate_y(dt * (30.0 if on else 3.0))
	hum.volume_db = lerpf(hum.volume_db, -8.0 if on else -40.0, dt * 3.0); hum.pitch_scale = 0.7 + hv.length() * 0.02
	if on: G.stats["skimmed"] = float(G.stats.get("skimmed", 0.0)) + hv.length() * dt
