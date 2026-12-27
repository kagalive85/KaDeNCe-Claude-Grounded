extends Node
## Scripted playthrough for development: `godot --path game -- --auto [steps]`. Drives real systems and writes pictures.
var main: Node
var out := ""
var fails := 0
func run(m: Node) -> void: m.add_child(self); m.get_viewport().disable_3d = OS.get_environment("FLAT") != ""; process_mode = PROCESS_MODE_ALWAYS; main = m; out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "user://"; _go()
func ok(c: bool, t: String) -> void: print(("PASS " if c else "FAIL ") + t); fails += 0 if c else 1
func wait(s: float) -> void:
	if DisplayServer.get_name() == "headless": await get_tree().create_timer(s).timeout
	else: await frames(clampi(int(s * 3.0), 2, 7) if not get_viewport().disable_3d else int(s * 25.0) + 6)
func frames(n: int) -> void: for i in n: await get_tree().process_frame
func pic(n: String) -> void:
	if DisplayServer.get_name() == "headless": return
	var flat := OS.get_environment("FLAT") == "2"
	if flat: get_viewport().disable_3d = false; await frames(3)
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.9); print("PIC ", n)
	if flat: get_viewport().disable_3d = true
func key(a: String) -> void:
	var e := InputEventKey.new(); e.physical_keycode = InputMap.action_get_events(a)[0].physical_keycode; e.keycode = e.physical_keycode; e.pressed = true; Input.parse_input_event(e); await frames(2); var r := e.duplicate(); r.pressed = false; Input.parse_input_event(r); await frames(1)
func _go() -> void:
	var want := OS.get_environment("STEPS").split(",") if OS.get_environment("STEPS") != "" else PackedStringArray(["title", "start", "ui"])
	for s in want: print("STEP %s  t=%.1fs" % [s, Time.get_ticks_msec() / 1000.0]); await call("s_" + s)
	print("DONE fails=", fails); get_tree().quit()
func s_title() -> void: main.title(); await wait(3.0); await pic("title")
func s_start() -> void:
	if OS.get_environment("FLAT") != "": get_viewport().disable_3d = true
	await main.new_game({"passive": true}); ok(main.playing, "new game starts"); await wait(2.0); if OS.get_environment("FLAT") != "2": await pic("spawn"); ok(G.player.is_on_floor(), "standing on the ground at %s" % G.player.global_position)
func s_ui() -> void:
	get_viewport().disable_3d = true; G.opts.all = true
	for i in ["iron_ore", "iron_ingot", "iron_plate", "iron_rod", "wire", "cable", "concrete"]: G.add(i, 200, true)
	for q in ["inv", "build", "goals", "codex", "map"]: await key(q); await wait(0.6); ok(G.ui.pane != null, "%s opens a screen" % q); await pic("ui_" + q); G.ui.close_all(); await frames(3)
	get_viewport().disable_3d = false
# ---------------------------------------------------------------- hands
func look(p: Vector3) -> void:
	var pl = G.player; for i in 2: var d: Vector3 = p - pl.eye(); pl.yaw = atan2(-d.x, -d.z); pl.pitch = atan2(d.y, Vector2(d.x, d.z).length()); await get_tree().physics_frame; await get_tree().process_frame
func hold(a: String, s: float) -> void: Input.action_press(a); await wait(s); Input.action_release(a); await frames(2)
func click() -> void: Input.action_press("fire"); await frames(2); Input.action_release("fire"); await frames(2)
func tp(p: Vector3) -> void: G.player.spawn(Vector3(p.x, G.world.h(p.x, p.z) + 0.3, p.z), G.player.yaw); main.world.focus = p; await wait(1.2)
func node_of(res: String, near_: Vector3) -> Dictionary:
	var b := {}; var bd := 1e9
	for i in DB.layout.nodes.size():
		var n: Dictionary = DB.layout.nodes[i]
		if n.res != res or G.fac.used_nodes.has(i): continue
		var d := Vector2(n.x - near_.x, n.z - near_.z).length()
		if d < bd: bd = d; b = n; b["i"] = i
	return b
func place(b: String, at: Vector3) -> int:
	## Aim at the ground and click, exactly as a player would.
	var bl = main.builder; var n0: Array = G.fac.nodes.keys(); bl.pick_build(b); await look(Vector3(at.x, G.world.h(at.x, at.z), at.z)); await frames(2)
	if not bl.cur.get("ok", false): print("   cannot place ", b, " because ", bl.why, " cur=", bl.cur); bl.cancel(); return 0
	await click(); bl.cancel()
	for i in G.fac.nodes: if i not in n0: return i
	return 0
func link(b: String, a: Vector3, c: Vector3) -> int:
	var bl = main.builder; var n0: Array = G.fac.nodes.keys(); bl.pick_build(b); await look(a); await frames(2); await click(); await look(c); await frames(2)
	var ok_: bool = bl.cur.get("ok", false); if not ok_: print("   link ", b, " refused: ", bl.why)
	await click(); bl.cancel()
	for i in G.fac.nodes: if i not in n0: return i
	return 0
func port(id: int, out_: bool, kind := "belt") -> Vector3:
	for q in G.fac.ports(id, kind): if q.out == out_ and not q.get("used", false): return q.pos
	return G.fac.nodes[id].root.position
func rich() -> void:
	for i in ["iron_plate", "iron_rod", "wire", "cable", "concrete", "reinforced_plate", "iron_ingot", "copper_ingot", "screw"]: G.add(i, 400, true)
func sim(s: float) -> void:
	for i in int(s * 20.0): G.fac.sim.tick(0.05)
# ---------------------------------------------------------------- the first hour
func s_ore() -> void:
	var n := node_of("iron_ore", G.player.global_position); ok(not n.is_empty(), "an iron deposit exists, %d m from the pod" % Vector2(n.x + 638, n.z - 1668).length())
	await tp(Vector3(n.x + 5, 0, n.z + 4)); await look(Vector3(n.x, G.world.h(n.x, n.z) + 0.4, n.z)); await frames(3); print("   prompt: ", G.player.prompt); await hold("use", 5.0); ok(G.count("iron_ore") > 0, "mined %d ore by hand" % G.count("iron_ore"))
func s_hub() -> void:
	G.unlocks["b:hub"] = true; var p: Vector3 = G.player.global_position; var id := 0
	for q in [Vector3(14, 0, 0), Vector3(-14, 0, 6), Vector3(0, 0, 16), Vector3(4, 0, -16), Vector3(18, 0, 18)]: if id == 0: id = await place("hub", p + q)
	ok(id > 0, "Hub placed"); await wait(1.0); await pic("hub")
func s_craft() -> void:
	G.add("iron_ore", 60, true); G.ui.queue_craft("iron_ingot", 6); for i in 40: await wait(0.25); if G.count("iron_ingot") >= 6: break
	ok(G.count("iron_ingot") >= 6, "hand-crafted %d ingots" % G.count("iron_ingot"))
func s_tier0() -> void:
	for m in DB.c.milestones:
		if m.tier > 0: continue
		G.set_active(m.id); var a: bool = G.active == m.id
		for c in G.cost_of(m.cost): G.add(c[0], int(c[1]), true); G.deliver(c[0], int(c[1]))
		var r: bool = G.ready_to_ship(); G.finish_milestone(); await frames(3); if not (a and r and G.done.has(m.id)): ok(false, "milestone " + m.id)
	ok(G.done.size() >= 6, "tier 0 finished")
func s_line() -> void:
	## bore -> crucible -> fabricator -> crate, powered from the Hub
	rich(); var hub: int = G.fac.hub_id(); var n := node_of("iron_ore", G.player.global_position); await tp(Vector3(n.x + 7, 0, n.z + 7)); var np := Vector3(n.x, 0, n.z)
	var bore := await place("bore1", np); ok(bore > 0, "Bore sits on the deposit"); if bore == 0: return
	var o := port(bore, true); var dir: Vector3 = (o - G.fac.nodes[bore].root.position); dir.y = 0; dir = dir.normalized(); print("   bore out ", o, " dir ", dir)
	var side := Vector3(-dir.z, 0, dir.x); G.player.yaw = 0.0
	var yaw := atan2(-dir.x, -dir.z); var cp := o + dir * 9.0; var ids := []
	for b in ["crucible", "fabricator", "crate"]:
		await tp(cp + side * 9.0); main.builder.yaw_off = 0.0; main.builder.pick_build(b); await look(Vector3(cp.x, G.world.h(cp.x, cp.z), cp.z)); await frames(2)
		var want: float = yaw; var got: float = main.builder.cur.get("yaw", 0.0); main.builder.yaw_off += want - got; await frames(2); var c: Dictionary = main.builder.cur
		if not c.get("ok", false): print("   ", b, " refused: ", main.builder.why)
		var before: Array = G.fac.nodes.keys(); await click(); main.builder.cancel(); for i in G.fac.nodes: if i not in before: ids.append(i)
		cp += dir * 13.0
	ok(ids.size() == 3, "Crucible, Fabricator and Crate placed: %s" % [ids]); if ids.size() < 3: return
	var chain := [bore] + ids
	for i in 3:
		var a := port(chain[i], true); var b := port(chain[i + 1], false); await tp((a + b) * 0.5 + side * 7.0); var l := await link("belt1", a, b); ok(l > 0, "belt %d: %s to %s" % [i, G.fac.nodes[chain[i]].b, G.fac.nodes[chain[i + 1]].b])
	G.fac.sim.set_recipe(ids[0], "iron_ingot"); G.fac.sim.set_recipe(ids[1], "iron_plate")
	var hp: Vector3 = G.fac.nodes[hub].root.position; var prev := hub
	for k in chain.slice(0, 3):
		var t: Vector3 = G.fac.nodes[k].root.position
		while G.fac.wire_point(prev).distance_to(G.fac.wire_point(k)) > 28.0:
			var a2: Vector3 = G.fac.nodes[prev].root.position; var d2 := (t - a2); d2.y = 0; var pp := a2 + d2.normalized() * 22.0 + side * 3.0; await tp(pp + side * 5.0); var pole := await place("pole1", pp); if pole == 0: break
			ok(G.fac.wire(prev, pole), "wire to pole"); prev = pole
		ok(G.fac.wire(prev, k), "wire to %s" % G.fac.nodes[k].b)
		if G.fac.wire_cap(k) > 1: prev = k
	sim(150); print("   power ", G.fac.sim.power(), " crate ", G.fac.sim.contents(ids[2]), " states ", chain.map(func(q): return G.fac.sim.state(q)), " info ", G.fac.sim.info(ids[1]))
	ok(G.fac.sim.contents(ids[2]).size() > 0, "iron plates reach the crate"); await tp((port(ids[0], true) + side * 14.0)); await look(G.fac.nodes[ids[0]].root.position + Vector3.UP * 2.0); await wait(0.5); G.player.yaw += 0.0; await pic("line"); await tp(G.fac.nodes[ids[1]].root.position + side * 26.0 - dir * 30.0); await look(G.fac.nodes[ids[1]].root.position + Vector3.UP * 3.0); await pic("line2")
# ---------------------------------------------------------------- everything else
func s_panes() -> void:
	G.opts.all = true; var x := 0; var o: Vector3 = G.player.global_position
	for b in DB.builds:
		var k: String = DB.builds[b].kind
		if k in ["belt", "pipe", "rail", "slip"]: continue
		var p := o + Vector3((x % 9 - 4) * 26.0, 0, -30.0 - (x / 9) * 26.0); p.y = G.world.h(p.x, p.z); x += 1
		var id: int = G.fac.add(b, p, 0.4, G.main.marks.node_at(Vector3.ZERO, 0.0)); await frames(1)
		G.ui.open_building(id); await wait(0.12); if G.ui.pane: G.ui.pane.beat()
		if k == "machine": var rs := DB.recipes.keys().filter(func(r): return DB.recipes[r].machine == b); G.fac.sim.set_recipe(id, rs[0]); G.ui.pane.beat(); await frames(2)
		G.ui.close_all(); await frames(1)
	ok(true, "opened %d kinds of building" % x); sim(3)
	for m in G.fac.nodes.keys(): G.fac.remove(m)
	ok(G.fac.nodes.is_empty(), "all removed")
func s_tiers() -> void:
	for m in DB.c.milestones:
		if not G.tier_open(int(m.tier)):
			while not G.tier_open(int(m.tier)) and G.phase < 5:
				for c in G.cost_of(G.phase_def().parts):
					var left := int(c[1]); var guard := 0
					while left > 0 and guard < 200: G.add(c[0], 200, true); left -= G.deliver_phase(c[0], left); guard += 1
				if not G.phase_ready(): ok(false, "phase %d will not complete" % (G.phase + 1)); return
				G.finish_phase(); await wait(0.3)
		G.set_active(m.id); G.inv.fill(null)
		for c in G.cost_of(m.cost):
			var left := int(c[1]); var guard := 0
			while left > 0 and guard < 200: G.add(c[0], 200, true); left -= G.deliver(c[0], left); guard += 1
		if not G.ready_to_ship(): ok(false, "%s cannot ship" % m.id); return
		G.finish_milestone(); await frames(1)
	ok(G.done.size() == DB.c.milestones.size(), "%d milestones done, phase %d" % [G.done.size(), G.phase])
	var ub := []; for b in DB.builds: if not G.has("b:" + b): ub.append(b)
	var ur := []; for r in DB.recipes: if not G.recipe_known(r) and not DB.recipes[r].alt: ur.append(r)
	var ue := []; for e in DB.c.equipment: if not G.has("e:" + e): ue.append(e)
	print("   still locked after milestones: buildings ", ub, " recipes ", ur, " equipment ", ue); var n := 0
	for pass_ in 6:
		for r in DB.c.research:
			if G.research.has(r.id) or not (r.pre == null or G.research.has(r.pre)): continue
			G.inv.fill(null); G.overtones = 99; G.researching = {}
			for c in G.cost_of(r.cost): G.add(c[0], int(c[1]), true)
			G.start_research(r.id); if G.researching.is_empty(): ok(false, "research %s refused" % r.id); continue
			G.researching.t = 0.01; await wait(0.06); n += 1
	ok(G.research.size() == DB.c.research.size(), "%d of %d studies" % [G.research.size(), DB.c.research.size()])
	ub = []; for b in DB.builds: if not G.has("b:" + b): ub.append(b)
	ur = []; for r in DB.recipes: if not G.recipe_known(r) and not DB.recipes[r].alt: ur.append(r)
	ue = []; for e in DB.c.equipment: if not G.has("e:" + e): ue.append(e)
	ok(ub.is_empty() and ur.is_empty() and ue.is_empty(), "everything is reachable; left: %s %s %s" % [ub, ur, ue])
func s_save() -> void:
	G.add("wire", 33, true); G.flags["testflag"] = 7; G.fac.add("crate", G.player.global_position + Vector3(6, 0, 0), 0.3); var n: int = G.fac.nodes.size(); var p: Vector3 = G.player.global_position; var w := G.count("wire"); var u: int = G.unlocks.size(); var st: int = str(G.fac.sim.save()).length()
	G.save(); var id: String = G.slot; ok(G.saves().size() > 0, "a save exists"); main.to_title(); await wait(1.0); var good: bool = await main.load_game(id); await wait(1.0)
	ok(good, "save loads"); ok(G.fac.nodes.size() == n, "%d of %d buildings came back" % [G.fac.nodes.size(), n]); ok(G.count("wire") == w, "pockets came back"); ok(G.flags.has("testflag") and G.unlocks.size() == u, "progress came back"); ok(G.player.global_position.distance_to(p) < 2.0, "same place: %s and %s" % [p, G.player.global_position]); print("   sim bytes ", st); sim(10); DirAccess.remove_absolute(G.SAVE_DIR + id + ".kdn")
func s_story() -> void:
	var bad := 0
	for t in G.story.S.trig: G.story.on(t); await frames(1); G.story.queue.clear(); G.story.cur = ""
	for l in G.story.S.logs: G.story.log_play(l if l is String else l.id); await frames(2)
	for g in range(1, 41): G.story.grave(g); await frames(1)
	for q in G.story.S.goals: if q.chk.k == "": bad += 1
	ok(bad == 0, "story data runs"); G.story.leads(); G.story.masts()
func s_cuts() -> void:
	Engine.time_scale = 4.0
	for c in G.story.S.cuts:
		G.story.skip = false; var t0 := Time.get_ticks_msec(); await G.story.cut(c); print("   cut ", c, " ran ", (Time.get_ticks_msec() - t0) / 1000.0, " s"); ok(not G.story.in_cut, "cut %s ends" % c); await wait(0.3)
	Engine.time_scale = 1.0
func s_ends() -> void:
	G.phase = 4; G.flags["site:fermata"] = true; ok(G.story.can_choose(), "the choice opens"); G.ui.open_choice(); await wait(0.5); G.ui.close_all(); G.story.finish("fermata"); await wait(2.0); G.story.skip = true
func s_fauna() -> void:
	G.opts.passive = false; var L: Array = G.main.marks.data.nests; var seen := {}
	for n in L:
		if seen.has(n.sp) or (n.sp == "leviathan"): continue
		seen[n.sp] = true; main.fauna.wipe(); G.hp = 1000.0; await tp(Vector3(n.x + 14, 0, n.z)); await wait(3.0); var k: Array = main.fauna.beasts.filter(func(b): return b.sp == n.sp); var h0: float = G.hp
		if k.is_empty(): var ix := L.find(n); print("   nest ", ix, " ", n, " tracked ", main.fauna.nests.has(ix), " flag ", G.flags.get("nest%d" % ix), " t ", G.play_time, " player ", G.player.global_position, " focus ", G.world.focus, " settled ", main.fauna._settled(n)); ok(false, "%s did not appear" % n.sp); continue
		await wait(5.0); print("   %s: %d here, mood %s, %.0f m away, player lost %.0f" % [n.sp, k.size(), k[0].mood if is_instance_valid(k[0]) else "?", k[0].global_position.distance_to(G.player.global_position) if is_instance_valid(k[0]) else 0.0, h0 - G.hp])
		for b in k: if is_instance_valid(b): for i in 90: if is_instance_valid(b) and b.gone == 0.0: b.hit(40.0, G.player.global_position, false)
		await wait(2.0); ok(k.filter(func(b): return is_instance_valid(b)).is_empty(), "%s can be beaten" % n.sp)
	ok(seen.size() >= 9, "%d species met" % seen.size())
func s_die() -> void:
	while G.story.in_cut: G.story.skip = true; await wait(0.2)
	G.opts.passive = false; G.player.hurt(999.0, Vector3.ZERO); await wait(9.0); ok(G.hp > 0.0 and not G.player.locked, "you wake again, hp %.0f" % G.hp)
func s_ride() -> void:
	G.opts.all = true; for e in DB.c.equipment: G.unlocks["e:" + e] = true; G.owned[e] = true
	main._add_skimmer(G.player.global_position + Vector3(4, 2, 0)); await frames(5); main.skimmers[0].enter(); Input.action_press("fwd"); await wait(3.0); Input.action_release("fwd"); print("   skimmer speed ", main.skimmers[0].vel.length()); ok(main.skimmers[0].vel.length() > 3.0, "skimmer drives"); G.player.hurt(999.0, Vector3.ZERO); await wait(9.0); ok(G.player.ride == null and not G.player.dead and not G.player._cs.disabled, "dying on the skimmer sets you back on foot")
	G.player.toggle_over(); await wait(1.5); ok(G.player.over, "Kestrel flies"); await pic("over"); G.player.toggle_over(); await wait(1.0); G.player.scan(); await wait(2.0); print("   pings ", G.player.pings.size())
	for e in ["updraft", "spring"]: G.equip["back"] = e
func s_warden() -> void:
	G.opts.passive = false; G.phase = 3; var L: Array = main.marks.data.nests
	for sp in ["warden", "unstrung"]:
		for i in L.size():
			var n = L[i]
			if n.sp != sp: continue
			G.hp = 100.0; await tp(Vector3(n.x + 25, 0, n.z)); await wait(3.0); var k: Array = main.fauna.beasts.filter(func(b): return b.sp == sp); print("   ", sp, " nest ", n, " tracked ", main.fauna.nests.has(i), " flag ", G.flags.get("nest%d" % i), " seen ", k.size(), " settled ", main.fauna._settled(n)); break
func s_wide() -> void:
	G.ui.l_hud.visible = true; await wait(1.0); await pic("wide")
func s_ft() -> void:
	for i in 6: var t := Time.get_ticks_msec(); await get_tree().process_frame; print("   frame ", Time.get_ticks_msec() - t, " ms, draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func s_ui2() -> void:
	## every machine-type panel, the hub, the desk, the workshop, the plumb, trains, menus
	get_viewport().disable_3d = true; G.opts.all = true; var x := 0; var o: Vector3 = G.player.global_position
	for i in ["iron_ore", "iron_ingot", "iron_plate", "iron_rod", "wire", "cable", "concrete", "raw_quartz", "reinforced_plate", "motor"]: G.add(i, 120, true); G.seen["i:" + i] = true
	for b in (OS.get_environment("PB").split(",") if OS.get_environment("PB") != "" else PackedStringArray(["hub", "desk", "workshop", "plumb", "conductor", "droneport", "station", "depot", "sink", "battery", "bench"])):
		var p := o + Vector3((x % 9 - 4) * 26.0, 0, -30.0 - (x / 9) * 26.0); p.y = G.world.h(p.x, p.z); x += 1; var id: int = G.fac.add(b, p, 0.4)
		if DB.builds[b].kind == "machine": var rs := DB.recipes.keys().filter(func(r): return DB.recipes[r].machine == b); G.fac.sim.set_recipe(id, rs[0])
		G.fac.sim.insert(id, "iron_ore", 40); G.ui.open_building(id); await wait(0.6); await pic("p_" + b); G.ui.close_all(); await frames(2)
	G.ui.show_pane(PaneMenu.new("pause")); await wait(0.6); await pic("p_menu"); G.ui.close_all(); G.ui.open_choice(); await wait(0.6); await pic("p_choice"); G.ui.close_all(); await frames(2); get_viewport().disable_3d = false

# ---------------------------------------------------------------- long-distance logistics
func s_net() -> void:
	for i in G.inv.size(): G.inv[i] = null
	G.opts.all = true; for i in ["steel_beam", "steel_pipe", "computer", "iridine_lens", "rubber", "motor", "copper_sheet", "circuit", "aluminium_sheet", "battery_cell", "concrete"]: G.add(i, 200, true)
	rich(); var f := G.fac; var o := Vector3(-120, 0, 2250); await tp(o); var y: float = G.world.h(o.x, o.z) + 0.3
	var hub: int = f.add("hub", o + Vector3(0, y - o.y, 60), 0.0); var pw := []
	for i in 20: var b: int = f.add("burner", Vector3(o.x + 70 + i * 10, y, o.z + 70), 0.0); f.sim.insert(b, "coal", 100); f.wire(hub if i == 0 else pw[-1], b); pw.append(b)
	# drones
	var a: int = f.add("droneport", Vector3(o.x - 60, y, o.z), 0.0); var b2: int = f.add("droneport", Vector3(o.x + 60, y, o.z - 60), 0.0); f.wire(hub, a); f.wire(hub, b2)
	f.sim.set_pair(a, b2); f.sim.insert(a, "iron_plate", 200); f.sim.insert(a, "battery_cell", 40); f.sim.insert(b2, "battery_cell", 40); sim(90); print("   port A ", f.sim.info(a), "   port B ", f.sim.info(b2)); ok(str(f.sim.contents(b2)).contains("iron_plate"), "a drone carries plates across")
	# trains: two stations, each with a freight platform behind, joined by a real curve of rail
	var st := []; var fr := []
	for k in 2:
		var p := Vector3(o.x - 60 + k * 40, y, o.z - 100 - k * 130); st.append(f.add("station", p, 0.0)); fr.append(f.add("freight", p + Vector3(0, 0, 20), 0.0)); f.wire(hub, st[k]); f.wire(st[k], fr[k]); f.sim.set_tag(st[k], "S%d" % k)
	var bl = main.builder; bl.pick_build("rail"); await frames(2); bl.cancel()
	var p0: Vector3 = f.nodes[st[0]].root.position; var p1: Vector3 = f.nodes[st[1]].root.position; await tp((p0 + p1) * 0.5 + Vector3(0, 0, 10))
	var r1 := await link("rail", p0 + Vector3(0, 0.5, -10), p1 + Vector3(0, 0.5, 30)); ok(r1 > 0, "rail joins both platforms"); if r1 > 0: print("   rail ", f.nodes[r1].pts[0], f.nodes[r1].pts[-1], p0, p1, f.nodes[r1].pts.size(), " points, ", f.path_units(f.nodes[r1].pts))
	var t: int = f.sim.add_train(st[0], "Runner"); ok(t > 0, "locomotive placed"); f.sim.train_car(t, false)
	f.sim.insert(fr[0], "iron_plate", 400); f.sim.set_unload(fr[1], true); f.sim.train_set(t, "Runner", PackedInt32Array([st[0], st[1]]), true)
	for i in 6: sim(20); var q = f.sim.trains()[0]; print("   train v ", snappedf(q.v, 0.1), " cur ", q.cur, " lost ", q.lost, " cars ", q.cars, " at ", q.pose[0].round(), " A ", f.sim.contents(fr[0]), " B ", f.sim.contents(fr[1]))
	print("   modes ", f.sim.info(fr[0]), f.sim.info(fr[1]))
	ok(f.sim.contents(fr[1]).size() > 0, "a train delivers plates")
	# fluids: pump on the lake, pipe, tank
	var lk := Vector3(260, 0, 1890); await tp(Vector3(lk.x - 175, 0, lk.z)); var e := Vector3.ZERO
	for i in 60: e = Vector3(lk.x - 168 + i, 0, lk.z); if G.world.h(e.x, e.z) < 33.5: break
	var pm: int = f.add("pump", Vector3(e.x + 6, 36 - 0.2, e.z), PI / 2.0); var tk: int = f.add("tank", Vector3(e.x - 34, G.world.h(e.x - 34, e.z), e.z), PI / 2.0); f.wire(hub, pm); await tp(Vector3(e.x - 14, 0, e.z + 9))
	var pi := await link("pipe1", port(pm, true, "pipe"), f.ports(tk, "pipe")[0].pos); ok(pi > 0, "pipe joins pump and tank"); sim(60); print("   pump ", f.sim.info(pm), " tank ", f.sim.info(tk)); ok(float(f.sim.info(tk).get("vol", 0.0)) > 1.0, "water reaches the tank")
	# conductor, depot, sink
	var cd: int = f.add("conductor", Vector3(o.x + 20, y, o.z + 20), 0.0); var dp: int = f.add("depot", Vector3(o.x + 40, y, o.z + 20), 0.0); f.wire(hub, cd); f.wire(hub, dp); f.sim.insert(dp, "wire", 100); sim(30); print("   conductor ", f.sim.info(cd), " depot ", f.sim.depot(), " ", f.sim.info(dp))
	ok(f.sim.depot().size() > 0, "depot stores")
	# slip tube
	var t1: int = f.add("tube", Vector3(o.x - 20, y, o.z - 20), 0.0); var t2: int = f.add("tube", Vector3(o.x - 20, y, o.z - 70), PI); f.wire(hub, t1); f.wire(hub, t2); await tp(Vector3(o.x - 10, 0, o.z - 45))
	var sl := await link("slip", f.nodes[t1].root.position + Vector3(0, 2.7, -2.2), f.nodes[t2].root.position + Vector3(0, 2.7, 2.2)); ok(sl > 0, "slip tube joined"); sim(1); await tp(Vector3(o.x - 20, 0, o.z - 14)); main.use(t1); await wait(4.0); print("   rider at ", G.player.global_position.round(), " of ", f.nodes[t2].root.position.round(), " in tube ", G.player.tube); ok(G.player.global_position.distance_to(f.nodes[t2].root.position) < 14.0, "slip tube carries you")
	await tp(Vector3(o.x - 95, 0, o.z - 80)); await look(Vector3(o.x - 60, y + 4, o.z - 100)); await wait(1.0); await pic("net")

# ---------------------------------------------------------------- pictures of a saved game
func s_keep() -> void:
	G.slot = "shots"; G.save(); for i in G.fac.nodes: var n = G.fac.nodes[i]; if n.b in ["hub", "bore1", "crate", "station", "droneport", "pump", "conductor"]: print("   ", n.b, " ", n.root.position.round())
func s_views() -> void:
	## VIEWS="x,z,up,yaw,pitch,day,name;..."  (up is above ground, angles in degrees)
	main.load_game("shots"); await wait(2.0); G.ui.l_hud.visible = OS.get_environment("HUD") != ""
	for v in OS.get_environment("VIEWS").split(";"):
		var a := v.split(","); var p := Vector3(float(a[0]), 0, float(a[1])); p.y = G.world.h(p.x, p.z) + float(a[2]); await tp(p); main.atmos.running = false; main.atmos.day = float(a[5]); main.atmos.cur = {}
		for i in 40: await get_tree().process_frame; if G.world.pending <= 0 and i > 8: break
		var c := Camera3D.new(); add_child(c); c.fov = 74; c.far = 9000; c.global_position = p; c.rotation = Vector3(deg_to_rad(float(a[4])), deg_to_rad(float(a[3])), 0); c.make_current(); await pic(a[6]); c.queue_free(); G.player.cam.make_current()
func s_stills() -> void:
	## CUTS="intro:0:0.5;..." one frame out of a cutscene shot
	main.load_game("shots"); await wait(1.5); G.ui.l_hud.visible = false
	if G.fac.of("plumb").is_empty(): G.fac.add("plumb", Vector3(180, G.world.h(180, 1380), 1380), 0.4)
	for q in OS.get_environment("CUTS").split(";"):
		var a := q.split(":"); var s: Dictionary = G.story.S.cuts[a[0]][int(a[1])]; var k := float(a[2]); var o: Vector3 = G.story._anchor(s.at); var c: Camera3D = main.title_cam
		G.story._stage(s, o); var p: Vector3 = o + G.story._v(s.a).lerp(G.story._v(s.b), k); if s.at != "orbit": p.y = maxf(p.y, G.world.h(p.x, p.z) + 1.6)
		c.make_current(); G.world.cam = c; main.world.focus = p; main.atmos.running = false; c.fov = 50.0; c.global_position = p; c.look_at(o + G.story._v(s.look))
		if s.at != "orbit":
			for i in 60: await get_tree().process_frame; if G.world.pending <= 0 and i > 8: break
		c.look_at(o + G.story._v(s.look)); G.story._fx(s, s.dur * k, s.dur, main.post.material); await pic("a_%s%s" % [a[0], a[1]]); G.story._unstage(main.post.material)
func s_zoo() -> void:
	## ZOO="warden,skein,..." a portrait of each at home
	main.load_game("shots"); await wait(1.5); G.ui.l_hud.visible = false; G.opts.passive = true; G.phase = 3; main.atmos.running = false
	for sp in OS.get_environment("ZOO").split(","):
		for i in main.marks.data.nests.size():
			var n = main.marks.data.nests[i]; if n.sp != sp: continue
			main.atmos.day = 0.36; main.atmos.cur = {}; await tp(Vector3(n.x + 14, 0, n.z)); await wait(3.0); var k: Array = main.fauna.beasts.filter(func(b): return is_instance_valid(b) and b.sp == sp)
			if k.is_empty(): print("   no ", sp); break
			var b: Node3D = k[0]; var sz: float = b.get_meta("size", 0.0); if sz <= 0.0: sz = {"warden": 9.0, "unstrung": 11.0, "lanternback": 5.0, "rimewalker": 4.0, "skein": 2.5}.get(sp, 2.2)
			var c := Camera3D.new(); add_child(c); c.fov = 52; c.far = 6000; var f := b.global_basis.z; var at := b.global_position + (f * 1.5 + b.global_basis.x).normalized() * sz * 1.7; at.y = maxf(b.global_position.y + sz * 0.6, G.world.h(at.x, at.z) + 2.1); c.global_position = at; c.look_at(b.global_position + Vector3.UP * sz * 0.35); c.make_current(); get_tree().paused = true; print("   ", sp, " mood ", b.mood, " above ground ", snappedf(b.global_position.y - G.world.h(b.global_position.x, b.global_position.z), 0.01), " hp ", b.hp); await pic("a_" + sp); get_tree().paused = false; c.queue_free(); G.player.cam.make_current(); break
func _btns(n: Node) -> Array: return n.find_children("*", "", true, false).filter(func(b): return b is UI.Btn and b.is_visible_in_tree())
func _tap(n: Node, t: String) -> bool:
	for b in _btns(n): if b.text == t and not b.off: b.pressed.emit(); await frames(2); return true
	return false
func s_menu() -> void:
	## A person at the title: sits there through every backdrop, tries every setting, opens a damaged save.
	main.title(); await wait(1.0); var ui = G.ui; var stuck := 0; var dark := 0; Engine.time_scale = 7.0; var shots := {}; var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 36000: await get_tree().process_frame; stuck += 1 if ui.load_on else 0; dark += 1 if ui.fade_r.color.a > 0.05 and Time.get_ticks_msec() - t0 > 2000 else 0; shots[main._shot] = true
	Engine.time_scale = 1.0; ok(shots.size() >= 5, "saw %d backdrops" % shots.size()); ok(stuck == 0, "no loading screen over the menu (%d frames)" % stuck); ok(dark == 0, "the menu never goes dark (%d frames)" % dark); ok(ui.pane is PaneMenu, "the menu is still there")
	var keep: Dictionary = G.set_.duplicate(true); var n := 0; ok(await _tap(ui.pane, "Settings"), "settings open")
	for tab in ["Picture", "Sound", "Controls", "Play"]:
		await _tap(ui.pane.box, tab)
		for i in _btns(ui.pane.box).size():
			var L := _btns(ui.pane.box); if i >= L.size() or L[i].text in ["Picture", "Sound", "Controls", "Play", "Put them back"]: continue
			L[i].pressed.emit(); n += 1; await frames(1)
			if ui.pane._bind != "": var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.physical_keycode = KEY_ESCAPE; e.pressed = true; ui.pane.key(e); await frames(1)
		for s in ui.pane.box.find_children("*", "HSlider", true, false): s.value = s.min_value; await frames(1); s.value = s.max_value; n += 1
	for k in keep: G.set_[k] = keep[k]
	G.bind_keys(); G.save_settings(); G.settings_changed.emit(); await frames(3); ok(n > 60 and not ui.load_on and main.titling, "%d settings tried, menu still fine" % n)
	DirAccess.make_dir_recursive_absolute(G.SAVE_DIR)
	for bad in ["", "not a save\n", "{\"n\":99}\nxxxx"]: var f := FileAccess.open(G.SAVE_DIR + "broken.kdn", FileAccess.WRITE); f.store_string(bad); f.close(); ui.pane._load("broken"); await wait(2.0); ok(not ui.load_on and main.titling and ui.pane is PaneMenu, "a damaged save (%d bytes) leaves you in the menu" % bad.length())
	DirAccess.remove_absolute(G.SAVE_DIR + "broken.kdn")
func _until(f: Callable, secs: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		if f.call(): return true
		await get_tree().process_frame
	return f.call()
func _free() -> bool: return main.playing and not G.ui.load_on and G.ui.pane == null and not G.player.locked and not G.story.in_cut and G.ui.fade_r.color.a < 0.05 and not get_tree().paused
func _freed(what: String) -> void:
	var t1 := Time.get_ticks_msec(); var tl := t1
	while not _free() and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
		if Time.get_ticks_msec() - tl > 4000: tl = Time.get_ticks_msec(); print("   %.1fs playing %s load %s '%s' pane %s locked %s cut %s fade %.2f paused %s pending %s titling %s at %s slot %s" % [(tl - t1) / 1000.0, main.playing, G.ui.load_on, G.ui.load_l.text, G.ui.pane, G.player.locked, G.story.in_cut, G.ui.fade_r.color.a, get_tree().paused, G.world.pending, main.titling, G.player.global_position, G.slot])
	ok(_free(), "%s (%.1f s)" % [what, (Time.get_ticks_msec() - t1) / 1000.0])
func s_flow() -> void:
	## The whole way round, by button: new game with its opening, pause, settings, save and leave, sit in the menu, continue, load.
	var ui = G.ui; main.title(); await wait(0.5); await _tap(ui.pane, "New game"); ok(await _tap(ui.pane, "Begin"), "Begin pressed")
	ok(await _until(func(): return G.story.in_cut, 25.0), "the opening plays"); var seen := 0; var hid := 0; var t2 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 14000: await get_tree().process_frame; seen += 1 if ui.fade_r.color.a < 0.05 else 0; hid += 1 if ui.load_on else 0
	ok(seen > 100 and hid == 0, "the opening can be seen (%d clear frames, %d behind a loading screen)" % [seen, hid])
	G.story.skip = true; await _freed("you can walk after it"); var p0: Vector3 = G.player.global_position
	Input.action_press("fwd"); await wait(1.5); Input.action_release("fwd"); ok(G.player.global_position.distance_to(p0) > 2.0, "walked %.1f m" % G.player.global_position.distance_to(p0))
	for a in ["inv", "build", "map", "codex", "goals"]:
		await key(a); await wait(0.3); var up: bool = ui.pane != null; await key(a); await wait(0.3); if ui.pane: ui.close_all(); await wait(0.2)
		ok(up and await _until(_free, 2.0), "%s opens and closes" % a)
	ui.show_pane(PaneMenu.new("pause")); await frames(3); ok(get_tree().paused, "paused"); await _tap(ui.pane, "Settings"); await _tap(ui.pane, "Carry on"); ok(await _until(_free, 3.0), "carry on")
	ui.show_pane(PaneMenu.new("pause")); await frames(3); var at: Vector3 = G.player.global_position; ok(await _tap(ui.pane, "Save and leave"), "save and leave"); await wait(1.0); ok(main.titling and ui.pane is PaneMenu and not ui.load_on, "back at the menu")
	Engine.time_scale = 8.0; await _until(func(): return main._tt > 0.99, 8.0); Engine.time_scale = 1.0; await _tap(ui.pane, "Continue")      # pressed in the middle of a backdrop change
	await _freed("continue works, even mid-change")
	ui.show_pane(PaneMenu.new("pause")); await frames(3); await _tap(ui.pane, "Load game"); var l := _btns(ui.pane.box); ok(l.size() > 0, "%d buttons in the load list" % l.size()); l[0].pressed.emit(); await wait(1.0); await _freed("loading from the pause menu works")
func s_turn() -> void:
	## Pictures of the backdrop changing behind an open settings page.
	main.title(); await wait(2.0); await _tap(G.ui.pane, "Settings"); await pic("turn1"); main._tt = 0.975; await wait(0.7); await pic("turn2"); main._tt = 1.0; await frames(30); await wait(4.0); await pic("turn3"); print("   version ", G.VERSION, " loading ", G.ui.load_on)
func s_soak() -> void:
	## Left alone in the world for a few days: storms, nights, autosaves, creatures.
	var bad := 0; var days := {}; var hi := 0.0; Engine.time_scale = 12.0; G.set_.auto = 5; var t0 := Time.get_ticks_msec(); var pt: float = G.play_time; var wet := false; var n0 := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	while Time.get_ticks_msec() - t0 < 50000: await get_tree().process_frame; bad += 0 if _free() or G.story.in_cut else 1; days[int(main.atmos.day * 8.0)] = true; hi = maxf(hi, main.atmos.storm)
	Engine.time_scale = 1.0; print("   %.0f minutes of play, storm up to %.2f, nodes %d to %d, objects %d, memory %.0f MB" % [(G.play_time - pt) / 60.0, hi, n0, Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1e6])
	ok(bad == 0, "never locked out (%d frames)" % bad); ok(FileAccess.file_exists(G.SAVE_DIR + "auto.kdn"), "autosaved")
