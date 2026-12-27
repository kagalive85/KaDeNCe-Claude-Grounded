class_name PhotoMode extends Node
## Free camera with the hands put away. Saves to the pictures folder.
var cam: Camera3D
var cap := true
var yaw := 0.0
var pitch := 0.0
var roll := 0.0
var l: Label
var att: CameraAttributesPractical
var layer: CanvasLayer
func _ready() -> void:
	var c: Camera3D = G.player.cam; cam = Camera3D.new(); cam.near = 0.05; cam.far = 9000.0; cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(cam); cam.global_transform = c.global_transform; cam.fov = c.fov; yaw = G.player.yaw; pitch = G.player.pitch; cam.make_current(); att = CameraAttributesPractical.new(); att.dof_blur_far_distance = 40.0; att.dof_blur_far_transition = 60.0; att.dof_blur_near_distance = 0.6; att.dof_blur_near_transition = 0.5; att.dof_blur_amount = 0.06; cam.attributes = att; G.atmos.running = false
	layer = CanvasLayer.new(); layer.layer = 9; add_child(layer); l = UI.shadow(UI.lbl("", 18, UI.MUTE, "body", 1)); l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE); l.offset_top = -60; l.offset_bottom = -30; layer.add_child(l); l.text = "WASD, Space and Ctrl to fly.  Wheel zooms, Q and E roll, [ and ] change the hour, B blurs the distance.  Enter takes the picture, Escape leaves."
func _exit_tree() -> void: G.atmos.running = true
func _input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: yaw -= e.relative.x * 0.0018 * cam.fov / 70.0; pitch = clampf(pitch - e.relative.y * 0.0018 * cam.fov / 70.0, -1.55, 1.55)
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == 4: cam.fov = maxf(8.0, cam.fov * 0.93)
		elif e.button_index == 5: cam.fov = minf(120.0, cam.fov * 1.07)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_B: att.dof_blur_far_enabled = not att.dof_blur_far_enabled
		elif e.keycode == KEY_ENTER: _shoot()
func _shoot() -> void:
	layer.visible = false; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var d := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES); if d == "": d = OS.get_user_data_dir()
	d += "/KaDeNCe"; DirAccess.make_dir_recursive_absolute(d); var f := d + "/" + Time.get_datetime_string_from_system().replace(":", "-") + ".png"; im.save_png(f); layer.visible = true; G.audio.ui("shutter"); l.text = "Saved to " + f
func _process(dt: float) -> void:
	var v := Input.get_vector("left", "right", "fwd", "back"); var u := (1.0 if Input.is_physical_key_pressed(KEY_SPACE) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_CTRL) else 0.0); roll += ((1.0 if Input.is_physical_key_pressed(KEY_Q) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_E) else 0.0)) * dt * 0.6; G.atmos.day = fposmod(G.atmos.day + ((1.0 if Input.is_physical_key_pressed(KEY_BRACKETRIGHT) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_BRACKETLEFT) else 0.0)) * dt * 0.04, 1.0); cam.basis = Basis.from_euler(Vector3(pitch, yaw, roll)); cam.position += (cam.basis * Vector3(v.x, 0, v.y) + Vector3.UP * u) * dt * (40.0 if Input.is_physical_key_pressed(KEY_SHIFT) else 9.0); var o: Vector3 = cam.position - G.player.global_position; if o.length() > 160.0: cam.position = G.player.global_position + o.normalized() * 160.0
	cam.position.y = maxf(cam.position.y, G.world.h(cam.position.x, cam.position.z) + 0.3)
