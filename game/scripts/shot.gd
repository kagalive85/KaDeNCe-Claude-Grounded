extends Node3D
## Headless art check: godot --path game res://shot.tscn -- x,z,up,yaw,pitch,day,out [x,z,...]
func _ready() -> void:
	var ww := int(OS.get_environment("W")) if OS.get_environment("W") != "" else 960; get_window().mode = Window.MODE_WINDOWED; get_window().size = Vector2i(ww, ww * 9 / 16); get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	DB.load_lib("flora"); DB.load_lib("scans")
	var w := World.new(); add_child(w); w.setup()
	var a := OS.get_cmdline_user_args(); var cam := Camera3D.new(); cam.fov = 72; cam.far = 9000; cam.near = 0.1; add_child(cam); cam.make_current(); w.cam = cam
	var at := Atmos.new(); add_child(at); 
	var cl := CanvasLayer.new(); add_child(cl); var pr := ColorRect.new(); pr.set_anchors_preset(Control.PRESET_FULL_RECT); pr.material = DB.sm("post"); cl.add_child(pr); at.post = pr
	var first := true
	for s in a:
		var p := s.split(","); var x := float(p[0]); var z := float(p[1])
		cam.position = Vector3(x, maxf(w.h(x, z), w.water_level(x, z)) + float(p[2]), z); cam.rotation = Vector3(deg_to_rad(float(p[4])), deg_to_rad(float(p[3])), 0); w.focus = cam.position
		if first: at.setup(w); first = false
		at.running = false; at.day = float(p[5]); at.cur = {}; at.storm_to = 0.0; at.storm = 0.0
		var t0 := Time.get_ticks_msec(); var calm := 0
		at.env.sdfgi_enabled = OS.get_environment("GI") == "1"; w._t = 0.0
		if OS.get_environment("HQ") == "": at.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; at.env.ssil_enabled = false; at.env.ssr_enabled = false; RenderingServer.directional_shadow_atlas_set_size(1536, true)
		get_viewport().disable_3d = true
		while calm < 12 and Time.get_ticks_msec() - t0 < 60000:
			await get_tree().process_frame; w._t = 0.0; calm = calm + 1 if w.pending <= 0 else 0
		get_viewport().disable_3d = false
		for i in int(OS.get_environment("FR")) if OS.get_environment("FR") != "" else 6: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(p[6], 0.9); print("SHOT ", p[6], " chunks ", w.chunks.size(), " load ", Time.get_ticks_msec() - t0, "ms prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
