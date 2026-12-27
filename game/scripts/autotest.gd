extends Node
## Scripted playthrough for development: `godot --path game -- --auto [steps]`. Drives real systems and writes pictures.
var main: Node
var out := ""
var fails := 0
func run(m: Node) -> void: m.add_child(self); process_mode = PROCESS_MODE_ALWAYS; main = m; out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "user://"; _go()
func ok(c: bool, t: String) -> void: print(("PASS " if c else "FAIL ") + t); fails += 0 if c else 1
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func frames(n: int) -> void: for i in n: await get_tree().process_frame
func pic(n: String) -> void: await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.9); print("PIC ", n)
func key(a: String) -> void:
	var e := InputEventKey.new(); e.physical_keycode = InputMap.action_get_events(a)[0].physical_keycode; e.keycode = e.physical_keycode; e.pressed = true; Input.parse_input_event(e); await frames(2); var r := e.duplicate(); r.pressed = false; Input.parse_input_event(r); await frames(1)
func _go() -> void:
	var want := OS.get_environment("STEPS").split(",") if OS.get_environment("STEPS") != "" else PackedStringArray(["title", "start", "ui"])
	for s in want: print("STEP ", s); await call("s_" + s)
	print("DONE fails=", fails); get_tree().quit()
func s_title() -> void: main.title(); await wait(3.0); await pic("title")
func s_start() -> void:
	await main.new_game({"passive": true}); ok(main.playing, "new game starts"); await wait(2.0); await pic("spawn"); ok(G.player.is_on_floor(), "standing on the ground at %s" % G.player.global_position)
func s_ui() -> void:
	G.opts.all = true
	for i in ["iron_ore", "iron_ingot", "iron_plate", "iron_rod", "wire", "cable", "concrete"]: G.add(i, 200, true)
	for q in ["inv", "build", "goals", "codex", "map"]: await key(q); await wait(0.6); await pic("ui_" + q); G.ui.close_all(); await frames(3)
