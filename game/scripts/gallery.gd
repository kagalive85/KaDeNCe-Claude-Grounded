extends Node3D
## Model sheet: gallery.tscn -- lib,out.jpg,name[:dist],name...
func _ready() -> void:
	var ww := int(OS.get_environment("W")) if OS.get_environment("W") != "" else 480
	get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(ww, ww * 9 / 16); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var env := Environment.new(); var sky := Sky.new(); var psm := ProceduralSkyMaterial.new(); psm.sky_top_color = Color("2a4a5a"); psm.sky_horizon_color = Color("c0987a"); psm.ground_horizon_color = Color("705a50"); psm.ground_bottom_color = Color("302a28"); sky.sky_material = psm
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.ssao_enabled = true; env.glow_enabled = true; env.ambient_light_energy = 0.9
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-42, 35, 0); sun.light_energy = 2.4; sun.light_color = Color("ffe0c0"); sun.shadow_enabled = true; add_child(sun)
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(600, 600); g.mesh = pm; var gm := StandardMaterial3D.new(); gm.albedo_color = Color("6a5a4e"); g.material_override = gm; add_child(g)
	var cam := Camera3D.new(); cam.fov = 40; add_child(cam); cam.make_current()
	for a in OS.get_cmdline_user_args():
		var p := a.split(","); if p[0] == "actors": DB.load_actors()
		elif p[0] == "items": DB.load_items()
		else: DB.load_machines(p[0])
		var sheet: Image; var n := p.size() - 2; var cols := int(ceil(sqrt(n))); var rows := int(ceil(float(n) / cols)); var W := ww; var H := ww * 9 / 16
		sheet = Image.create(cols * W, rows * H, false, Image.FORMAT_RGB8)
		for i in n:
			var nm := p[i + 2].split(":"); if not (DB.meshes.has(nm[0]) or DB.actors.has(nm[0]) or DB.item_mesh.has(nm[0])): print("no mesh ", nm[0]); continue
			var mi: Node3D; var bb: AABB
			if p[0] == "actors":
				mi = DB.actor(nm[0]); add_child(mi)
				for q in mi.find_children("*", "MeshInstance3D", true, false): var b2: AABB = q.global_transform * q.mesh.get_aabb(); bb = b2 if bb.size == Vector3.ZERO else bb.merge(b2); q.set_instance_shader_parameter("st", Vector4(0.3, 1, 1, 0.6))
			else:
				mi = MeshInstance3D.new(); mi.mesh = DB.item_mesh.get(nm[0], DB.meshes.get(nm[0])); add_child(mi); bb = mi.mesh.get_aabb()
				if nm.size() > 2:
					var om := DB.ore_mats(nm[2]); for q in mi.mesh.get_surface_count(): var sl := DB._slot(nm[0], q); if om.has(sl): mi.set_surface_override_material(q, om[sl])
			var r := bb.size.length() * 0.5; var c := bb.get_center()
			if mi is MeshInstance3D: mi.set_instance_shader_parameter("st", Vector4(0.3 + i * 0.37, 1, 1, 0.6)); mi.set_instance_shader_parameter("paint", Color(["d0702a", "3a7a86", "c8a050", "7a4a6a", "5a7a4a"][i % 5]))
			var yaw := deg_to_rad(float(nm[1]) if nm.size() > 1 else 35.0); cam.near = r * 0.02; g.position.y = minf(bb.position.y, 0.0); cam.position = c + Vector3(sin(yaw), 0.42, cos(yaw)).normalized() * r * 2.0; cam.look_at(c)
			for f in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGB8); sheet.blit_rect(im, Rect2i(0, 0, W, H), Vector2i((i % cols) * W, (i / cols) * H)); mi.queue_free()
		sheet.save_jpg(p[1], 0.88); print("SHEET ", p[1])
	get_tree().quit()
