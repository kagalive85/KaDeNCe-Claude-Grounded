extends Node3D
## Bakes item, building and equipment icons: res://icons.tscn
func _ready() -> void:
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(320, 240)
	DB.load_items(); DB.load_machines("machines"); DB.load_machines("gear"); DB.load_actors()
	var S := 128; var vp := SubViewport.new(); vp.size = Vector2i(S * 2, S * 2); vp.transparent_bg = true; vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var env := Environment.new(); var sky := Sky.new(); var psm := ProceduralSkyMaterial.new(); psm.sky_top_color = Color("6a8a9a"); psm.sky_horizon_color = Color("f0d8c0"); psm.ground_horizon_color = Color("a08a80"); psm.ground_bottom_color = Color("302a28"); sky.sky_material = psm
	env.background_mode = Environment.BG_CLEAR_COLOR; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.35
	var we := WorldEnvironment.new(); we.environment = env; vp.add_child(we)
	for l in [[Vector3(-40, 35, 0), 2.6, "fff0dc"], [Vector3(-10, -130, 0), 1.6, "8ad8e8"], [Vector3(30, 170, 0), 0.7, "ffb080"]]: var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_energy = l[1]; d.light_color = Color(l[2]); vp.add_child(d)
	var cam := Camera3D.new(); cam.fov = 24; vp.add_child(cam)
	var list := []
	for id in DB.item_mesh: list.append([id, DB.item_mesh[id], 32.0])
	for id in DB.builds: if DB.meshes.has(id): list.append(["b_" + id, DB.meshes[id], 215.0 if DB.builds[id].kind in ["miner"] else 32.0])
	for e in [["mallet", "fp_mallet"], ["mallet2", "fp_bell"], ["caster", "fp_caster"], ["caster2", "fp_caster2"], ["kestrel", "kestrel"], ["sounder2", "fp_sounder"], ["skimmer", "skimmer"], ["engine", "engine"]]: list.append(["e_" + e[0], DB.actors[e[1]], 60.0])
	for g in ["mask", "spring", "updraft", "plate", "weave"]: list.append(["e_" + g, DB.meshes["g_" + g], 155.0])
	for c in ["mumbler", "lanternback", "skein", "thimblewick", "leviathan", "glasshound", "spitter", "warden", "rimewalker", "unstrung"]: list.append(["c_" + c, DB.actors[c], 35.0])
	var cols := 20; var rows := int(ceil(list.size() / float(cols))); var sheet := Image.create(cols * S, rows * S, false, Image.FORMAT_RGBA8); var map := {}
	for i in list.size():
		var n: Node3D
		if list[i][1] is Mesh: n = MeshInstance3D.new(); n.mesh = list[i][1]
		else: n = Node3D.new(); n.add_child(list[i][1].duplicate())
		vp.add_child(n); var bb := AABB()
		for q in ([n] if n is MeshInstance3D else n.find_children("*", "MeshInstance3D", true, false)): var b2: AABB = q.global_transform * q.mesh.get_aabb(); bb = b2 if bb.size == Vector3.ZERO else bb.merge(b2); q.set_instance_shader_parameter("st", Vector4(0.2, 1, 1, 0.6)); q.set_instance_shader_parameter("paint", Color("c8743a"))
		var c := bb.get_center(); var r := bb.size.length() * 0.5; var y := deg_to_rad(list[i][2]); cam.near = r * 0.05; cam.far = r * 20.0; cam.position = c + Vector3(sin(y), 0.55, cos(y)).normalized() * r * 4.7; cam.look_at(c)
		await get_tree().process_frame; await get_tree().process_frame; await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(S, S, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(0, 0, S, S), Vector2i((i % cols) * S, (i / cols) * S)); map[list[i][0]] = i; n.queue_free()
	sheet.save_png("res://assets/icons_atlas.png"); var f := FileAccess.open("res://data/icons.json", FileAccess.WRITE); f.store_string(JSON.stringify(map)); print("SHEET icons ", list.size()); get_tree().quit()
