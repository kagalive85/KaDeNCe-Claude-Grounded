class_name Hud extends Control
## Everything drawn over the world while you play.
var goal_box: VBoxContainer
var toasts: VBoxContainer
var card: Control
var nums := []            # [pos, text, colour, t]
var hit_t := 0.0
var hit_good := false
var dmg := []             # [dir angle, t]
var hpv := 100.0
var warn_t := 0.0
var warn_s := ""
var crafts := {}
var _gt := 0.0
var _gk := ""
var cad_hist := 0.0
var cls: Dictionary = {}
var goal_flash := 0.0
var wave: UI.Wave
var hidden_ := false

func _init() -> void: set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func _ready() -> void:
	goal_box = UI.v(5); goal_box.position = Vector2(38, 34); goal_box.custom_minimum_size = Vector2(400, 0); add_child(goal_box)
	toasts = UI.v(6); toasts.set_anchors_and_offsets_preset(PRESET_RIGHT_WIDE); toasts.offset_left = -440; toasts.offset_right = -38; toasts.offset_top = 150; toasts.offset_bottom = -260; add_child(toasts)
	G.toast.connect(toast); G.progress_changed.connect(func(): _gk = ""); G.inv_changed.connect(func(): _gk = ""); G.damaged.connect(_hurt); G.unlocked.connect(_unlock)
func _hurt(a: float, from: Vector3) -> void:
	var d = from - G.player.global_position; dmg.append([atan2(d.x, -d.z), 1.4, a])

# ---------------------------------------------------------------- toasts
func toast(t: String, icon: String, kind: String) -> void:
	if not G.main.playing: return
	if kind == "item":
		for r in toasts.get_children():
			if r.get_meta("icon", "") == icon and r.get_meta("life") > 0.5: var n: int = r.get_meta("n") + int(t.get_slice(" ", 0)); r.set_meta("n", n); r.set_meta("life", 3.6); r.get_node("l").text = "+%d  %s" % [n, DB.item_name(icon)]; r.modulate.a = 1.0; return
	var c := {"warn": UI.RED, "overtone": UI.TEAL, "item": UI.BONE, "note": UI.MUTE}.get(kind, UI.BONE) as Color
	var r := UI.hb(10); r.alignment = BoxContainer.ALIGNMENT_END; var l := UI.shadow(UI.lbl(t, 19, c, "body", 2)); l.name = "l"; r.add_child(l)
	if icon != "": var ic := UI.icon(icon, 34); r.add_child(ic)
	else: var b := ColorRect.new(); b.color = c; b.custom_minimum_size = Vector2(3, 26); b.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(b)
	r.set_meta("icon", icon if kind == "item" else ""); r.set_meta("life", 3.6 if kind == "item" else 5.5); r.set_meta("n", int(t.get_slice(" ", 0)) if kind == "item" else 0); toasts.add_child(r); toasts.move_child(r, 0); r.modulate.a = 0.0; r.create_tween().tween_property(r, "modulate:a", 1.0, 0.15)
	if kind == "overtone": G.audio.ui("overtone")
	while toasts.get_child_count() > 9: var o := toasts.get_child(toasts.get_child_count() - 1); toasts.remove_child(o); o.queue_free()
func _unlock(ids: Array, title: String, desc: String) -> void:
	if title == "" or not G.main.playing: return
	if card and is_instance_valid(card): card.queue_free()
	var g := UI.Glass.new(26, 1.4); var b := UI.v(10); g.add_child(b); b.add_child(UI.lbl("Unlocked", 17, UI.AMBER)); b.add_child(UI.lbl(title, 34, UI.BONE, "head")); b.add_child(UI.para(desc, 20, UI.MUTE, 420, "lore"))
	var f := UI.flow(8); f.custom_minimum_size.x = 440; b.add_child(f)
	for u in ids:
		var k: String = u.get_slice(":", 0); var i: String = u.get_slice(":", 1); var ic := ""; var nm := ""
		match k:
			"b": ic = "b_" + i; nm = DB.builds[i].name if DB.builds.has(i) else Builder.VIRT.get(i, {"name": i}).name
			"r": ic = DB.recipes[i].out[0][0] if DB.recipes.has(i) else ""; nm = DB.recipes[i].name if DB.recipes.has(i) else i
			"e": ic = "e_" + i; nm = DB.c.equipment[i].name if DB.c.equipment.has(i) else "Locomotive"
			"i": nm = "+%s pocket slots" % i
			_: nm = {"x:groove": "Machines settle into cadence faster", "x:chorus": "Stronger cadence bonus", "x:tempo": "Tempo up to 250", "x:overtone": "More Overtones", "x:mine": "Safer blasting", "x:depot": "Pocket Depot", "x:quiet": "Softer steps", "x:ward": "Hush Ward", "x:codex": "Creature notes", "x:codex2": "Sounder finds Held Notes", "x:light": "Brighter lamp", "x:harvest": "Double harvest"}.get(u, u)
		var q := UI.hb(8, [UI.icon(ic, 40) if ic != "" else UI.gap(2, 40), UI.lbl(nm, 18)]); q.custom_minimum_size.x = 210; f.add_child(q)
	card = g; add_child(g); g.position = Vector2(38, size.y * 0.36); g.modulate.a = 0.0; var tw := g.create_tween(); tw.tween_property(g, "modulate:a", 1.0, 0.4); tw.parallel().tween_property(g, "position:x", 38.0, 0.5).from(-40.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_interval(8.0); tw.tween_property(g, "modulate:a", 0.0, 0.8); tw.tween_callback(g.queue_free); G.audio.ui("unlock")

# ---------------------------------------------------------------- goal tracker
func _goals() -> void:
	var m := G.milestone(G.active); var g: Dictionary = G.story.goal(); var k := "%s|%s|%s|%s" % [G.story.goal_i, G.story.progress(), G.active, str(G.paid)]
	if k == _gk: return
	_gk = k; UI.clear(goal_box)
	if not g.is_empty():
		var h := UI.hb(10, [UI.shadow(UI.lbl(g.text, 24, UI.BONE, "bold"))]); var p: String = G.story.progress(); if p != "": h.add_child(UI.shadow(UI.lbl(p, 19, UI.AMBER, "mono")))
		goal_box.add_child(h); var hint := UI.shadow(UI.para(G.story.hint(g.hint), 18, UI.MUTE.lightened(0.12), 390)); goal_box.add_child(hint)
	if not m.is_empty() and (G.done.size() > 0 or G.fac.hub_id() > 0):
		goal_box.add_child(UI.gap(0, 6)); goal_box.add_child(UI.shadow(UI.lbl(m.name, 18, UI.AMBER)))
		for c in G.cost_of(m.cost):
			var have: int = int(G.paid.get(c[0], 0)); var got: int = mini(have + G.have(c[0]), c[1]); goal_box.add_child(UI.hb(8, [UI.icon(c[0], 26), UI.shadow(UI.lbl("%d / %d" % [got, c[1]], 16, UI.TEAL if got >= c[1] else UI.BONE, "mono")), UI.shadow(UI.lbl(DB.item_name(c[0]), 17, UI.MUTE))]))

# ---------------------------------------------------------------- frame
func number(p: Vector3, n: float) -> void: nums.append([p + Vector3(randf() - 0.5, randf() * 0.4, randf() - 0.5), "%d" % int(n), UI.AMBER, 0.9])
func hitmark(good: bool) -> void: hit_t = 0.25; hit_good = good
func warn(t: String) -> void: warn_s = t; warn_t = 2.6
func _process(dt: float) -> void:
	visible = G.main.playing and G.set_.hud and not hidden_ and not G.story.in_cut
	if not visible: return
	goal_box.visible = G.ui.pane == null or G.ui.pane.glass == null or G.ui.pane.glass.global_position.x > 440.0
	_gt -= dt; if _gt <= 0.0: _gt = 0.3; _goals()
	hpv = lerpf(hpv, G.hp, 1.0 - exp(-dt * 6.0)); hit_t -= dt; warn_t -= dt; cad_hist = lerpf(cad_hist, float(G.flags.get("cad", 0.0)), dt)
	for r in toasts.get_children(): var l: float = r.get_meta("life") - dt; r.set_meta("life", l); if l < 0.5: r.modulate.a = maxf(l * 2.0, 0.0); if l <= 0.0: r.queue_free()
	for n in nums: n[3] -= dt; n[0].y += dt * 0.9
	nums = nums.filter(func(n): return n[3] > 0.0)
	for d in dmg: d[1] -= dt
	dmg = dmg.filter(func(d): return d[1] > 0.0); queue_redraw()
func txt(f: String, p: Vector2, s: String, z: int, c: Color, al := 0) -> float:
	var fo := UI.font(f); var w := fo.get_string_size(s, 0, -1, z).x; var x := p.x - (w * 0.5 if al == 1 else (w if al == 2 else 0.0)); draw_string_outline(fo, Vector2(x, p.y), s, 0, -1, z, 6, Color(0, 0, 0, 0.45 * c.a)); draw_string(fo, Vector2(x, p.y), s, 0, -1, z, c); return w
func scr(p: Vector3): var c: Camera3D = get_viewport().get_camera_3d(); return null if c == null or c.is_position_behind(p) else c.unproject_position(p)
func _draw() -> void:
	var pl: Player = G.player; var b: Builder = G.main.builder; if pl == null: return
	var W := size.x; var H := size.y; var o := size * 0.5; var beat := fposmod(G.atmos.beat, 1.0); var ui: Node = G.ui
	_compass(pl, W); _pulse(W, beat)
	for l in G.story.leads(): _mark(l.pos, l.text, UI.AMBER, pl, true)
	if G.flags.has("grave_at") and G.main.drops.size() > 0:
		var a = G.flags.grave_at; var v := Vector3(a[0], a[1] + 1.5, a[2])
		if v.distance_to(pl.global_position) < 5.0: G.flags.erase("grave_at")
		else: _mark(v, "Your things", UI.RED, pl, false)
	for p in pl.pings: _ping(p, pl)
	for n in nums: var q = scr(n[0]); if q != null: txt("bold", q, n[1], 24, Color(n[2], minf(1.0, n[3] * 2.0)), 1)
	# vitals
	var y := H - 46.0; var hk := clampf(hpv / 100.0, 0, 1); var hc := UI.BONE.lerp(UI.RED, smoothstep(0.55, 0.2, hk)); draw_rect(Rect2(38, y, 300, 5), Color(UI.BONE, 0.14)); draw_rect(Rect2(38, y, 300 * hk, 5), hc); txt("mono", Vector2(38, y - 10), "%d" % int(ceil(hpv)), 22, hc)
	if pl._haz > 0.02: draw_rect(Rect2(38, y + 9, 300 * pl._haz, 3), Color(UI.VIOLET, 0.9)); txt("body", Vector2(92, y - 10), "Spores", 17, UI.VIOLET)
	if G.equip.back == "updraft": draw_rect(Rect2(38, y + 15, 300, 3), Color(UI.BONE, 0.10)); draw_rect(Rect2(38, y + 15, 300 * pl.fuel, 3), UI.AMBER)
	if pl.weapon != "" and b.mode == "" and not pl.over:
		txt("body", Vector2(W - 38, y + 4), DB.c.equipment[pl.weapon].name, 18, UI.MUTE, 2)
		if pl.weapon.begins_with("caster"): txt("mono", Vector2(W - 38, y - 22), "..." if pl.reload_t > 0.0 else "%d" % pl.mag, 34, UI.BONE if pl.mag > 3 else UI.RED, 2); txt("body", Vector2(W - 110, y - 24), "%d clips" % G.count(pl.mag_type), 17, UI.MUTE, 2)
	_hotbar(b, W, H)
	if not pl.over: _cross(pl, b, o, beat)
	_build_info(b, W, H)
	for d in dmg: var a: float = d[0] + pl.yaw; var k := minf(1.0, d[1]); draw_arc(o, 150, a - PI / 2 - 0.32, a - PI / 2 + 0.32, 18, Color(UI.RED, k * 0.8), 7.0 * k + 1.0, true)
	if warn_t > 0.0: txt("body", Vector2(o.x, H * 0.64), warn_s, 22, Color(UI.RED.lightened(0.25), minf(1.0, warn_t * 2.0)), 1)
	if ui.craft.size() > 0: var c = ui.craft[0]; var r := Vector2(W - 70, H - 130); draw_arc(r, 24, -PI / 2, -PI / 2 + TAU * ui.craft_p, 40, UI.AMBER, 3.0, true); var t := UI.icon_tex(DB.recipes[c.r].out[0][0]); if t: draw_texture_rect(t, Rect2(r - Vector2(18, 18), Vector2(36, 36)), false); txt("mono", r + Vector2(-34, 6), "%d" % c.n, 17, UI.MUTE, 2)
	if pl.over: txt("body", Vector2(o.x, H - 128), G.story.hint("Kestrel  [fwd][left][back][right] move, wheel for height, right-drag to turn, [jump] to centre, [over] to come home"), 18, UI.MUTE, 1)
func _compass(pl: Player, W: float) -> void:
	var c := Vector2(W * 0.5, 40.0); var hw := 310.0; var span := deg_to_rad(110.0); var h := -pl.yaw
	for i in 72:
		var a := deg_to_rad(i * 5.0); var d := wrapf(a - h, -PI, PI); if absf(d) > span * 0.5: continue
		var x := c.x + d / span * 2.0 * hw; var f := 1.0 - pow(absf(d) / (span * 0.5), 3.0)
		if i % 18 == 0: txt("bold", Vector2(x, c.y + 7), ["N", "E", "S", "W"][i / 18], 21, Color(UI.BONE, f), 1)
		else: draw_line(Vector2(x, c.y - (5 if i % 9 == 0 else 2)), Vector2(x, c.y + (5 if i % 9 == 0 else 2)), Color(UI.BONE, 0.45 * f), 1.0, true)
	draw_line(Vector2(c.x, c.y + 14), Vector2(c.x, c.y + 20), UI.AMBER, 2.0)
	var dot := func(p: Vector3, col: Color, k: int):
		var d := wrapf(atan2(p.x - pl.global_position.x, -(p.z - pl.global_position.z)) - h, -PI, PI); d = clampf(d, -span * 0.5, span * 0.5); var x := c.x + d / span * 2.0 * hw; var q := Vector2(x, c.y + 25)
		if k == 0: draw_colored_polygon(PackedVector2Array([q + Vector2(0, -6), q + Vector2(5, 0), q + Vector2(0, 6), q + Vector2(-5, 0)]), col)
		elif k == 1: draw_rect(Rect2(q - Vector2(4, 4), Vector2(8, 8)), col)
		else: draw_circle(q, 3.5, col, true, -1.0, true)
	var hub := G.fac.hub_id(); if hub > 0: dot.call(G.fac.nodes[hub].root.position, UI.TEAL, 1)
	for l in G.story.leads(): dot.call(l.pos, UI.AMBER, 0)
	for s in G.main.skimmers: dot.call(s.global_position, UI.BONE, 2)
	if G.flags.has("grave_at"): var a = G.flags.grave_at; dot.call(Vector3(a[0], a[1], a[2]), UI.RED, 0)
	if G.flags.has("pin"): var a = G.flags.pin; dot.call(Vector3(a[0], 0, a[1]), UI.VIOLET, 0)
func _pulse(W: float, beat: float) -> void:
	## The factory's heartbeat: a thin waveform that straightens into a clean sine as machines fall into time.
	var p: Vector3 = G.fac.sim.pulse() if G.fac else Vector3.ZERO; if p.y < 1.0: return
	var x0 := W - 330.0; var y0 := 46.0; var pts := PackedVector2Array(); var k := cad_hist; var t := Time.get_ticks_msec() * 0.001
	for i in 97: var x := i / 96.0; var e := sin(x * PI); pts.append(Vector2(x0 + x * 292.0, y0 + e * 13.0 * (0.35 + 0.65 * p.x / maxf(p.y, 1.0)) * lerpf(sin(x * 41.0 + t * 7.0) * 0.35 + sin(x * 23.0 - t * 5.0) * 0.4, sin((x * 6.0 - G.atmos.beat) * TAU * 0.5), k) * (0.65 + 0.35 * exp(-beat * 3.0))))
	draw_polyline(pts, UI.AMBER.lerp(UI.TEAL, k), 2.0, true)
	txt("body", Vector2(W - 38, 84), "%d of %d working" % [int(p.x), int(p.y)], 17, UI.MUTE, 2); if k > 0.02: txt("body", Vector2(x0, 84), "Cadence %d%%" % int(k * 100), 17, UI.TEAL)
	var y := 108.0
	for q in G.ui.power_cache: if q[1] > 0.5 or q[2] > 0.5: var c := UI.RED if q[3] < 0.99 else UI.BONE; draw_rect(Rect2(x0, y, 292, 3), Color(UI.BONE, 0.12)); draw_rect(Rect2(x0, y, 292 * clampf(q[1] / maxf(q[2], 0.1), 0, 1), 3), c); txt("mono", Vector2(W - 38, y + 22), "%s / %s MW" % [UI.num(q[1]), UI.num(q[2])], 15, c, 2); break
func _mark(p: Vector3, t: String, c: Color, pl: Player, far: bool) -> void:
	var q = scr(p); if q == null: return
	var d := p.distance_to(pl.global_position); if d < 18.0 or not Rect2(Vector2.ZERO, size).grow(20).has_point(q): return
	var near := (q as Vector2).distance_to(size * 0.5) < 130.0; draw_colored_polygon(PackedVector2Array([q + Vector2(0, -8), q + Vector2(7, 0), q + Vector2(0, 8), q + Vector2(-7, 0)]), Color(c, 0.95 if near else 0.6))
	if near: txt("body", q + Vector2(0, -18), t, 18, c, 1); txt("mono", q + Vector2(0, 28), "%d m" % int(d), 15, UI.MUTE, 1)
func _ping(p: Dictionary, pl: Player) -> void:
	if pl.scan_r >= 0.0 and pl.scan_r < p.d: return
	var q = scr(p.pos); if q == null: return
	var a := clampf(p.t * 0.5, 0, 1); var near := (q as Vector2).distance_to(size * 0.5) < 150.0; draw_arc(q, 20, 0, TAU, 32, Color(UI.TEAL if not p.used else UI.DIM, a * 0.9), 1.5, true)
	if p.icon != "":
		var t := UI.icon_tex(p.icon)
		if t: draw_texture_rect(t, Rect2(q - Vector2(15, 15), Vector2(30, 30)), false, Color(1, 1, 1, a))
		else: draw_circle(q, 8, Color(DB.col(p.icon).lightened(0.2), a))
	else: draw_circle(q, 5, Color(UI.VIOLET, a), true, -1.0, true)
	if near: txt("body", q + Vector2(0, 42), p.name + (", in use" if p.used else ""), 17, Color(UI.BONE, a), 1)
	txt("mono", q + Vector2(0, 60 if near else 40), "%d m" % int(p.pos.distance_to(pl.global_position)), 14, Color(UI.MUTE, a), 1)
func _cross(pl: Player, b: Builder, o: Vector2, beat: float) -> void:
	if G.ui.pane: return
	var p := pl.prompt; var c := UI.BONE; var on := beat < 0.16 or beat > 0.84
	draw_circle(o, 2.0, Color(0, 0, 0, 0.5), true, -1.0, true); draw_circle(o, 1.6, c, true, -1.0, true)
	if p.get("beat", false) or pl.weapon != "" and b.mode == "" and p.is_empty():
		var r := 13.0 + 30.0 * (1.0 - beat); var al := 0.7 if p.get("beat", false) else 0.32; draw_arc(o, 13, 0, TAU, 40, Color(UI.AMBER if on else UI.BONE, al * (1.0 if on else 0.5)), 2.0 if on else 1.0, true); draw_arc(o, r, 0, TAU, 48, Color(UI.AMBER, al * beat * beat), 1.5, true)
	if pl.on_beat_t > 0.0: draw_arc(o, 13 + (0.4 - pl.on_beat_t) * 60.0, 0, TAU, 40, Color(UI.TEAL, pl.on_beat_t * 2.2), 2.5, true)
	if p.get("prog", 0.0) > 0.0: draw_arc(o, 20, -PI / 2, -PI / 2 + TAU * clampf(p.prog, 0, 1), 40, UI.BONE, 3.0, true)
	if hit_t > 0.0: var k := hit_t * 4.0; var hc := UI.TEAL if hit_good else UI.BONE; for i in 4: var d := Vector2.from_angle(PI / 4 + i * PI / 2); draw_line(o + d * (8 + 6 * (1 - k)), o + d * (16 + 6 * (1 - k)), Color(hc, k), 2.0, true)
	if not p.is_empty():
		var s := "%s  %s" % [p.verb, p.name]; var kx := G.key("use"); var w := UI.font("body").get_string_size(s, 0, -1, 21).x; var kw := UI.font("mono").get_string_size(kx, 0, -1, 16).x + 16.0; var x := o.x - (w + kw + 12) * 0.5; var y := o.y + 74.0
		draw_rect(Rect2(x, y - 19, kw, 26), Color(0.02, 0.03, 0.035, 0.7)); draw_rect(Rect2(x, y - 19, kw, 26), Color(UI.BONE, 0.45), false, 1.0); draw_string(UI.font("mono"), Vector2(x + 8, y - 0.5), kx, 0, -1, 16, UI.BONE); txt("body", Vector2(x + kw + 12, y), s, 21, UI.BONE)
		if p.has("fid"): _status(int(p.fid), o + Vector2(0, 104))
func _status(id: int, at: Vector2) -> void:
	var i: Dictionary = G.fac.sim.info(id); if not i.has("st"): return
	var s := UIText.state(i); txt("body", at, s[0], 17, s[1], 1)
	if i.get("recipe", "") != "": txt("body", at + Vector2(0, 22), DB.recipes[i.recipe].name, 17, UI.MUTE, 1)
func _hotbar(b: Builder, W: float, H: float) -> void:
	var any := false
	for h in G.hotbar: if h != "": any = true
	if not any and b.mode == "": return
	var s := 58.0; var g := 6.0; var x := (W - (s + g) * 10 + g) * 0.5; var y := H - s - 26.0
	for i in 10:
		var r := Rect2(x + i * (s + g), y, s, s); var h: String = G.hotbar[i]; var on: bool = h != "" and b.sel == h
		draw_rect(r, Color(0.03, 0.044, 0.05, 0.55)); draw_line(r.position + Vector2(0, s), r.end, UI.AMBER if on else Color(UI.BONE, 0.25), 2.0 if on else 1.0)
		if h != "": var ok := G.can_pay(b.def(h).cost); var t := UI.icon_tex("b_" + h); if t: draw_texture_rect(t, r.grow(-3), false, Color(1, 1, 1, 1.0 if ok else 0.35))
		draw_string(UI.font("mono"), r.position + Vector2(4, 13), str((i + 1) % 10), 0, -1, 12, Color(UI.BONE, 0.55))
func _build_info(b: Builder, W: float, H: float) -> void:
	if b.mode == "": return
	var y := H - 190.0
	if b.mode == "dismantle":
		txt("bold", Vector2(W * 0.5, y), "Dismantle", 26, UI.RED, 1); txt("body", Vector2(W * 0.5, y + 28), b.hint if b.hint != "" else G.story.hint("Hold to dismantle, right click to stop"), 18, UI.MUTE, 1)
		if b.hold > 0.0: draw_arc(size * 0.5, 24, -PI / 2, -PI / 2 + TAU * clampf(b.hold, 0, 1), 40, UI.RED, 4.0, true)
		return
	var d := b.def(b.sel); txt("bold", Vector2(W * 0.5, y), d.name, 26, UI.BONE, 1); var n: int = b.cur.get("units", b.cur.get("list", [0]).size()) if b.cur.has("units") or b.cur.has("list") else 1; var cs: Array = d.cost; var tw := 0.0
	for c in cs: tw += 46.0 + UI.font("mono").get_string_size("%d/%d" % [G.have(c[0]), int(c[1]) * n], 0, -1, 16).x + 14.0
	var x := W * 0.5 - tw * 0.5
	if not G.opts.freebuild:
		for c in cs:
			var need := int(c[1]) * n; var hv: int = G.have(c[0]); var t := UI.icon_tex(c[0]); if t: draw_texture_rect(t, Rect2(x, y + 12, 36, 36), false)
			x += 42.0; x += txt("mono", Vector2(x, y + 36), "%d/%d" % [hv, need], 16, UI.TEAL if hv >= need else UI.RED) + 18.0
	var s := b.why if b.why != "" else b.hint; if s == "": s = G.story.hint("Wheel turns it, [snap] for fine steps, right click to put it away") if d.kind not in Builder.PATHS and d.kind != "wire" else ""
	if s != "": txt("body", Vector2(W * 0.5, y + 74), G.story.hint(s), 18, UI.RED.lightened(0.2) if b.why != "" else UI.MUTE, 1)
