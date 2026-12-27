extends Node
## The interface: layers, screens, subtitles, fades, crafting queue.
var hud: Hud
var l_hud: CanvasLayer
var l_pane: CanvasLayer
var l_over: CanvasLayer
var l_load: CanvasLayer
var pane: Pane
var fade_r: ColorRect
var bars := [null, null]
var sub_l: RichTextLabel
var sub_bg: Control
var it: Control
var load_c: Control
var load_l: Label
var load_v := 0.0
var load_on := false
var _load_t := 0.0          # since the loading screen last heard from anyone
var tip_c: PanelContainer
var tip_at: Control
var held := {}
var held_c: Control
var craft := []           # [{r, n}]
var craft_p := 0.0
var power_cache := []
var grid_hist := [[], [], []]     # supply, demand, capacity over the last four minutes
var _gh := 0
var _pt := 0.0
var _sub_id := 0
var _blk := false
var photo: Node
var lore_c: Control
const WHO := {"t": ["Tacit", "ffb466"], "q": ["Quartermaster Vesh", "9ab4c8"], "i": ["Reed log", "b79aff"], "o": ["The Archivist", "5cf0cf"], "g": ["A child", "ffe0b0"]}

func _ready() -> void:
	l_hud = _layer(5); l_pane = _layer(10); l_over = _layer(20); l_load = _layer(30); _loader()
func _layer(n: int) -> CanvasLayer: var c := CanvasLayer.new(); c.layer = n; add_child(c); return c
func _full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
func _loader() -> void:
	load_c = _full(Control.new()); var bg := _full(ColorRect.new()); bg.color = Color(0.010, 0.014, 0.018); load_c.add_child(bg); load_c.mouse_filter = Control.MOUSE_FILTER_STOP
	var w := Mark.new(); _full(w); load_c.add_child(w); load_l = UI.lbl("", 20, UI.MUTE, "body", 1); load_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); load_l.offset_left = -400; load_l.offset_right = 400; load_l.offset_top = -190; load_l.offset_bottom = -150; load_c.add_child(load_l); l_load.add_child(load_c); load_c.visible = false
func loading(k: float, t: String) -> void:
	if k < 0.0:
		if load_on: load_on = false; var tw := load_c.create_tween(); tw.tween_property(load_c, "modulate:a", 0.0, 0.5); tw.tween_callback(func(): if not load_on: load_c.visible = false)
		return
	if not load_on: load_on = true; load_c.visible = true; load_c.modulate.a = 1.0; load_v = 0.0
	_load_t = 0.0; load_v = maxf(load_v, k); load_l.text = t; load_c.get_child(1).k = load_v
func build() -> void:
	get_window().content_scale_factor = G.set_.ui; G.settings_changed.connect(func(): get_window().content_scale_factor = G.set_.ui)
	hud = Hud.new(); l_hud.add_child(hud); fade_r = ColorRect.new(); _full(fade_r); fade_r.color = Color(0, 0, 0, 0); l_over.add_child(fade_r)
	for i in 2: var b := ColorRect.new(); b.color = Color.BLACK; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE); l_over.add_child(b); bars[i] = b
	it = _full(Control.new()); l_over.add_child(it)
	sub_l = RichTextLabel.new(); sub_l.bbcode_enabled = true; sub_l.fit_content = true; sub_l.scroll_active = false; sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; sub_l.add_theme_font_override("normal_font", UI.font("body")); sub_l.add_theme_font_override("bold_font", UI.font("bold")); sub_l.add_theme_font_size_override("normal_font_size", 25); sub_l.add_theme_font_size_override("bold_font_size", 21); sub_l.add_theme_constant_override("outline_size", 9); sub_l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7)); sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; sub_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); sub_l.offset_left = -520; sub_l.offset_right = 520; sub_l.offset_top = -250; sub_l.offset_bottom = -130; sub_l.grow_vertical = Control.GROW_DIRECTION_BEGIN; l_over.add_child(sub_l); sub_l.modulate.a = 0.0
	tip_c = UI.Glass.new(16, 0.0, Color(0.02, 0.03, 0.035, 0.93)); tip_c.mouse_filter = Control.MOUSE_FILTER_IGNORE; tip_c.visible = false; l_over.add_child(tip_c)
	held_c = UI.icon("", 58); held_c.visible = false; l_over.add_child(held_c)

# ---------------------------------------------------------------- state
func blocking() -> bool: return pane != null or photo != null or _blk or G.main.titling or G.story.in_cut
func _mouse() -> void:
	var cap: bool = G.main.playing and not blocking() and G.player and not G.player.over and get_window().has_focus()
	var m := Input.MOUSE_MODE_CAPTURED if cap or photo != null and photo.cap else Input.MOUSE_MODE_VISIBLE
	if G.story.in_cut: m = Input.MOUSE_MODE_HIDDEN
	if Input.mouse_mode != m: Input.mouse_mode = m
func show_pane(p: Pane) -> void:
	if pane: pane.queue_free()
	tip(null); pane = p; l_pane.add_child(p); get_tree().paused = p.pauses
func close_all() -> void:
	tip(null)
	if pane: pane.queue_free(); pane = null; G.audio.ui("back")
	if not held.is_empty(): G.give_or_drop(held.i, int(held.n)); held = {}
	if photo: photo.queue_free(); photo = null; G.player.cam.make_current(); hud.hidden_ = false
	get_tree().paused = false
func enter_game() -> void: _blk = false; close_all(); loading(-1.0, ""); fade(0.0, 1.4); craft = []; G.inv_changed.emit(); G.progress_changed.emit()
func title() -> void: loading(-1.0, ""); fade(0.0, 2.0); hud.visible = false; subtitle("", "", 0.0); show_pane(PaneMenu.new("title")); pane.closable = false
func warn(t: String) -> void: hud.warn(t); G.audio.ui("deny")
func hitmark(g: bool) -> void: hud.hitmark(g)
func number(p: Vector3, n: float) -> void: hud.number(p, n)
func _toggle(c: Callable, id: String) -> void:
	if pane and pane.get_meta("id", "") == id: close_all()
	else: G.audio.ui("open"); var p: Pane = c.call(); p.set_meta("id", id); show_pane(p)
func _input(e: InputEvent) -> void:
	if not (e is InputEventKey) or not e.pressed or e.echo or G.main == null or G.story == null: return
	if G.story.in_cut or not G.main.loaded: return
	var f := get_viewport().gui_get_focus_owner()
	if f is LineEdit:
		if e.keycode == KEY_ESCAPE: f.release_focus(); get_viewport().set_input_as_handled()
		return
	if lore_c and is_instance_valid(lore_c) and (e.is_action("use") or e.keycode == KEY_ESCAPE): _lore_off(); get_viewport().set_input_as_handled(); return
	if pane and pane.key(e): get_viewport().set_input_as_handled(); return
	var ok := true
	if e.keycode == KEY_ESCAPE:
		if photo or pane and pane.closable: close_all()
		elif pane: pass
		elif G.main.playing and G.main.builder.mode != "": G.main.builder.cancel(); G.audio.ui("back")
		elif G.main.playing and G.player.over: G.player.toggle_over()
		elif G.main.playing and not G.player.dead: _toggle(func(): return PaneMenu.new("pause"), "pause")
	elif not G.main.playing or G.player.dead or photo: ok = false
	elif e.is_action("inv"): (close_all() if pane else _toggle(func(): return PanePockets.new(), "inv"))
	elif e.is_action("build"): _toggle(func(): return PaneBuild.new(), "build")
	elif e.is_action("map"): _toggle(func(): return PaneMap.new(), "map")
	elif e.is_action("codex"): _toggle(func(): return PaneCodex.new(), "codex")
	elif e.is_action("goals"): _toggle(func(): return PaneHub.new(0), "goals")
	elif e.is_action("photo") and pane == null: photo = PhotoMode.new(); add_child(photo); hud.hidden_ = true
	elif e.is_action("use") and pane: close_all()
	else: ok = false
	if ok: get_viewport().set_input_as_handled()
func open_building(id: int) -> void:
	var k := G.fac.kind(G.fac.nodes[id].b); var p: Pane
	match k:
		"hub": p = PaneHub.new(id)
		"plumb": p = PanePlumb.new(id)
		"desk": p = PaneDesk.new()
		"workshop": p = PaneWorkshop.new()
		"bench": p = PanePockets.new(true)
		_: p = PaneMachine.new(id)
	p.set_meta("id", "b%d" % id); show_pane(p)
func open_train(id: int) -> void: show_pane(PaneTrain.new(id))
func open_choice() -> void: show_pane(PaneChoice.new())

# ---------------------------------------------------------------- frame
func _process(dt: float) -> void:
	if hud == null: return
	if load_on and G.main.loaded:     # a safety net: no loading screen may outlive the work it stands for
		_load_t += minf(dt, 0.1); if _load_t > 12.0: push_error("Loading screen left open: " + load_l.text); loading(-1.0, ""); fade(0.0, 0.5)
	_mouse(); _pt -= dt; it.visible = pane == null and not hud.hidden_
	var low: bool = G.story and G.story.in_cut or pane != null
	sub_l.offset_bottom = lerpf(sub_l.offset_bottom, -22.0 if low else -170.0, 1.0 - exp(-dt * 14.0)); sub_l.offset_top = sub_l.offset_bottom - 80.0
	if G.main.playing and _pt <= 0.0: _pt = 0.5; power_cache = G.fac.sim.power(); power_cache.sort_custom(func(a, b): return a[2] > b[2]); _hist()
	if tip_c.visible:
		if tip_at == null or not is_instance_valid(tip_at) or not tip_at.is_visible_in_tree(): tip_c.visible = false
		else: tip_c.reset_size(); var m := tip_c.get_global_mouse_position() + Vector2(22, 18); var s := get_viewport().get_visible_rect().size; tip_c.position = Vector2(minf(m.x, s.x - tip_c.size.x - 12), minf(m.y, s.y - tip_c.size.y - 12))
	held_c.visible = not held.is_empty()
	if held_c.visible: held_c.id = held.i; held_c.position = held_c.get_global_mouse_position() - Vector2(29, 29); held_c.size = Vector2(58, 58)
	_craft(dt)
func _hist() -> void:
	_gh += 1
	if _gh % 4 != 0: return
	var a := [0.0, 0.0, 0.0]
	for q in power_cache: a[0] += q[0]; a[1] += q[1]; a[2] += q[2]
	for i in 3:
		grid_hist[i].append(a[i])
		if grid_hist[i].size() > 120: grid_hist[i].pop_front()
func _craft(dt: float) -> void:
	if craft.is_empty() or not G.main.playing or get_tree().paused: return
	var c = craft[0]; var r = DB.recipes[c.r]; var bench := false
	if pane is PanePockets: bench = pane.bench
	if craft_p <= 0.0:
		if not G.can_pay(r.inp): craft.pop_front(); return
	var typing := get_viewport().gui_get_focus_owner() is LineEdit
	if pane is PanePockets and Input.is_action_just_pressed("jump") and not typing:
		if G.player.beat_ok(): craft_p += 0.34; G.audio.ui("craft_hit"); pane.flash = 1.0
		else: craft_p += 0.06; G.audio.ui("tick")
	craft_p += dt / (0.55 + float(r.time) * 0.30) * (2.0 if bench else 1.0)
	if craft_p >= 1.0:
		craft_p = 0.0
		if G.pay(r.inp): for o in r.out: G.give_or_drop(o[0], int(o[1]))
		G.stats.crafted += 1; G.audio.ui("craft"); c.n -= 1; G.event.emit("item:" + r.out[0][0])
		if c.n <= 0: craft.pop_front()
func queue_craft(r: String, n: int) -> void:
	for c in craft: if c.r == r: c.n += n; return
	craft.append({"r": r, "n": n})

# ---------------------------------------------------------------- overlays
var _ftw: Tween
func fade(to: float, secs: float) -> void:
	if _ftw: _ftw.kill()
	_ftw = fade_r.create_tween(); _ftw.tween_property(fade_r, "color:a", to, secs)
func unreadable() -> void:
	loading(-1.0, ""); fade(0.0, 0.3); get_tree().paused = pane != null and pane.pauses
	if pane is PaneMenu: pane.unreadable()
	else: warn("That save could not be read")
func fade_wait(to: float, secs: float) -> void: fade(to, secs); await get_tree().create_timer(secs).timeout
func cinema(on: bool) -> void: for i in 2: var b: ColorRect = bars[i]; var tw := b.create_tween(); var h := get_viewport().get_visible_rect().size.y * 0.115 if on else 0.0; tw.tween_property(b, "offset_bottom" if i == 0 else "offset_top", h if i == 0 else -h, 0.7).set_trans(Tween.TRANS_CUBIC)
func subtitle(who: String, t: String, d: float, delay := 0.0) -> void:
	_sub_id += 1; var id := _sub_id
	if t == "" or not G.set_.subs: if sub_l: sub_l.create_tween().tween_property(sub_l, "modulate:a", 0.0, 0.25); return
	if delay > 0.0: await get_tree().create_timer(delay).timeout
	if id != _sub_id: return
	var w: Array = WHO.get(who, ["", "ffffff"]); sub_l.text = "[center][b][color=#%s]%s[/color][/b]\n%s[/center]" % [w[1], w[0], t.replace("[", "(")]; sub_l.create_tween().tween_property(sub_l, "modulate:a", 1.0, 0.2)
	await get_tree().create_timer(d + 0.3).timeout
	if id == _sub_id: sub_l.create_tween().tween_property(sub_l, "modulate:a", 0.0, 0.4)
func intertitle(t: String, s: String) -> void:
	UI.clear(it); var v := UI.v(2, [UI.shadow(UI.lbl(s, 22, UI.AMBER, "body", 1)), UI.shadow(UI.lbl(t, 58, UI.BONE, "head", 1))]); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); v.offset_left = -700; v.offset_right = 700; v.offset_top = 190; it.add_child(v); v.modulate.a = 0.0
	var tw := v.create_tween(); tw.tween_property(v, "modulate:a", 1.0, 0.9); tw.tween_interval(3.0); tw.tween_property(v, "modulate:a", 0.0, 1.4); tw.tween_callback(v.queue_free)
func goal_done(t: String) -> void: hud.toast("Done: " + t, "", "note"); hud.goal_flash = 1.0
func lore(t: String, s: String) -> void:
	if lore_c and is_instance_valid(lore_c): lore_c.queue_free()
	var g := UI.Glass.new(30, 0.8); g.set_anchors_preset(Control.PRESET_CENTER_RIGHT); var b := UI.v(14, [UI.lbl(t, 27, UI.BONE, "head"), UI.para(s, 25, UI.BONE.darkened(0.08), 460, "lore"), UI.lbl(G.story.hint("[use] to put it away"), 16, UI.MUTE)]); g.add_child(b); g.mouse_filter = Control.MOUSE_FILTER_IGNORE; lore_c = g; l_hud.add_child(g); await get_tree().process_frame
	if not is_instance_valid(g): return
	var s2 := get_viewport().get_visible_rect().size; g.position = Vector2(s2.x - g.size.x - 40, (s2.y - g.size.y) * 0.5); g.modulate.a = 0.0; g.create_tween().tween_property(g, "modulate:a", 1.0, 0.4); await get_tree().create_timer(45.0).timeout; if lore_c == g and is_instance_valid(g): _lore_off()
func _lore_off() -> void: var g := lore_c; lore_c = null; var tw := g.create_tween(); tw.tween_property(g, "modulate:a", 0.0, 0.25); tw.tween_callback(g.queue_free)
func recast(n: int) -> void:
	_blk = true; UI.clear(it); var w := UI.Wave.new(520, 90); w.k = 0.0; var l1 := UI.lbl("Pattern held", 44, UI.BONE, "head", 1); var l2 := UI.lbl("Casting Tuner Forty-One" + (", again" if n > 1 else ""), 21, UI.MUTE, "body", 1); var v := UI.v(18, [l1, w, l2]); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.offset_left = -400; v.offset_right = 400; v.offset_top = -120; v.alignment = BoxContainer.ALIGNMENT_CENTER; w.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; it.add_child(v); v.modulate.a = 0.0; var tw := v.create_tween(); tw.tween_property(v, "modulate:a", 1.0, 0.6); tw.parallel().tween_property(w, "k", 1.0, 3.4); tw.tween_property(v, "modulate:a", 0.0, 0.5); await tw.finished; UI.clear(it); _blk = false
func credits(e: String) -> void:
	_blk = true; UI.clear(it); fade(1.0, 0.2); var T: String = {"metronome": "Metronome", "dacapo": "Da Capo", "fermata": "Fermata"}[e]
	var lines := [[T, 72, "head", UI.BONE], ["", 40, "body", UI.MUTE], ["KaDeNCe", 34, "head", UI.AMBER], ["A world tuned by hand", 21, "body", UI.MUTE], ["", 40, "body", UI.MUTE], ["Time on Sarabande  %s" % UI.time(G.play_time), 23, "body", UI.BONE], ["Machines built  %d" % G.stats.built, 23, "body", UI.BONE], ["Walked  %.1f km" % (G.stats.walked / 1000.0), 23, "body", UI.BONE], ["Castings  %d" % (G.deaths + 1), 23, "body", UI.BONE], ["", 40, "body", UI.MUTE], ["Scans, plants and surfaces from Poly Haven, CC0", 19, "body", UI.MUTE], ["Typefaces Syne, Barlow, Cormorant Garamond, IBM Plex Mono, OFL", 19, "body", UI.MUTE], ["Instruments sampled by the University of Iowa Electronic Music Studios and FreePats", 19, "body", UI.MUTE], ["Voices rendered with Kokoro, Apache 2.0", 19, "body", UI.MUTE], ["Godot Engine, godot-rust and Blender", 19, "body", UI.MUTE], ["", 60, "body", UI.MUTE], ["Thank you for keeping time", 34, "lore", UI.BONE]]
	var v := UI.v(10); for l in lines: v.add_child(UI.lbl(l[0], l[1], l[3], l[2], 1))
	v.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE); it.add_child(v); var H := get_viewport().get_visible_rect().size.y; v.position.y = H; G.audio.scene("credits"); var y := H
	while y > -v.size.y + H * 0.35 and not Input.is_action_pressed("ui_cancel"): await get_tree().process_frame; y -= get_process_delta_time() * 62.0; v.position.y = y
	await get_tree().create_timer(2.0).timeout; v.create_tween().tween_property(v, "modulate:a", 0.0, 1.0); await get_tree().create_timer(1.1).timeout; UI.clear(it); _blk = false; G.audio.scene("game"); fade(0.0, 2.0)

# ---------------------------------------------------------------- tooltips
func tip(c) -> void:
	tip_at = c
	if tip_c == null: return
	tip_c.visible = false
	if c == null: return
	UI.clear(tip_c); var v := UI.v(5); tip_c.add_child(v)
	if c is UI.Slot and c.tip == "" and DB.items.has(c.id):
		var i = DB.items[c.id]; v.add_child(UI.lbl(i.name, 22, UI.BONE, "bold")); v.add_child(UI.para(i.desc, 20, UI.MUTE, 300, "lore")); var h: int = G.have(c.id); if h > 0: v.add_child(UI.lbl("%d in your pockets" % h, 16, UI.MUTE))
		if i.sink > 0 and G.has("b:sink"): v.add_child(UI.lbl("Offertory value %d" % int(i.sink), 16, UI.TEAL))
	else:
		var t: String = c.tip if c is UI.Slot else str(c.get_meta("tip", "")); if t == "": return
		v.add_child(UI.para(t, 18, UI.BONE, 280))
	tip_c.visible = true

class Mark extends Control:
	## KDNC in Morse, pulsing, with the wordmark. The vowels are quiet.
	var k := 0.0
	const M := [["K", "-.-"], ["D", "-.."], ["N", "-."], ["C", "-.-."]]
	func _init() -> void: mouse_filter = MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void: if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var o := size * 0.5; UIWord.word(self, o + Vector2(0, -6), 118, 1.0); var t := Time.get_ticks_msec() * 0.001; var x := o.x - 170.0; var y := o.y + 62.0; var n := 0
		for m in M:
			for ch in m[1]: var w := 24.0 if ch == "-" else 7.0; var on := exp(-fposmod(t * 1.4 - n * 0.11, 2.2) * 2.6); draw_rect(Rect2(x, y, w, 3), Color(UI.AMBER, 0.22 + 0.78 * on)); x += w + 8.0; n += 1
			x += 22.0
		draw_rect(Rect2(o.x - 170, size.y - 140, 340, 2), Color(UI.BONE, 0.12)); draw_rect(Rect2(o.x - 170, size.y - 140, 340 * k, 2), UI.AMBER)
