class_name PaneMenu extends Pane
## Title, pause, new game, load, settings.
var where := "title"
var side: VBoxContainer
var box: Control
var word: Control
var _bind := ""
func _init(w := "title") -> void: super(); where = w; pauses = w == "pause"; closable = w == "pause"
static func style_edit(e: LineEdit) -> void:
	e.add_theme_font_override("font", UI.font("body")); e.add_theme_font_size_override("font_size", 20); e.add_theme_color_override("font_color", UI.BONE); e.add_theme_color_override("font_placeholder_color", UI.DIM); var s := StyleBoxFlat.new(); s.bg_color = Color(UI.BONE, 0.06); s.border_width_bottom = 1; s.border_color = Color(UI.BONE, 0.3); s.content_margin_left = 12; s.content_margin_right = 12; e.add_theme_stylebox_override("normal", s); var f := s.duplicate(); f.border_color = UI.AMBER; e.add_theme_stylebox_override("focus", f); e.caret_blink = true
func open() -> void:
	var sh := ColorRect.new(); sh.set_anchors_preset(PRESET_FULL_RECT); sh.mouse_filter = MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = Shader.new(); m.shader.code = "shader_type canvas_item; uniform float k = 0.72; void fragment(){ COLOR = vec4(0.008, 0.012, 0.016, smoothstep(0.62, 0.0, UV.x) * k + smoothstep(0.75, 1.0, UV.y) * 0.35 + (k > 0.8 ? 0.35 : 0.0)); }"; m.set_shader_parameter("k", 0.72 if where == "title" else 0.85); sh.material = m; add_child(sh)
	word = Control.new(); word.set_anchors_preset(PRESET_FULL_RECT); word.mouse_filter = MOUSE_FILTER_IGNORE; word.draw.connect(func(): UIWord.word(word, Vector2(118 + UIWord.width(104 if where == "title" else 60) * 0.5, 210 if where == "title" else 150), 104 if where == "title" else 60, 1.0)); add_child(word)
	side = UI.v(4); side.position = Vector2(112, 340 if where == "title" else 230); add_child(side); box = Control.new(); box.set_anchors_preset(PRESET_FULL_RECT); box.mouse_filter = MOUSE_FILTER_IGNORE; add_child(box); var ver := UI.lbl("Version " + G.VERSION, 16, UI.DIM); ver.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT); ver.offset_left = 118; ver.offset_top = -56; ver.offset_bottom = -30; add_child(ver); _main()
func _process(dt: float) -> void:
	super(dt); word.queue_redraw(); var over: bool = box.get_child_count() > 0 and box.get_child(-1).position.x < 130.0 + UIWord.width(104 if where == "title" else 60)
	word.modulate.a = lerpf(word.modulate.a, 0.0 if over else 1.0, 1.0 - exp(-dt * 12.0))          # the name steps aside for a panel
func _b(t: String, cb: Callable, off := false) -> void: var b := UI.Btn.new(t, 28, cb); b.al = 0; b.quiet = true; b.fnt = "body"; b.off = off; b.custom_minimum_size = Vector2(330, 54); side.add_child(b)
func _main() -> void:
	UI.clear(side); UI.clear(box); var sv := G.saves()
	if where == "title":
		if sv.size() > 0: _b("Continue", func(): _load(sv[0].id))
		_b("New game", _new); _b("Load game", _saves, sv.is_empty()); _b("Settings", _settings); _b("Quit", func(): get_tree().quit())
	else: _b("Carry on", func(): G.ui.close_all()); _b("Save", func(): G.save(); G.toast.emit("Saved", "", "note"); G.ui.close_all()); _b("Load game", _saves, sv.is_empty()); _b("Settings", _settings); _b("Save and leave", func(): G.save(); G.main.to_title()); _b("Quit to desktop", func(): G.save(); get_tree().quit())
func _panel(t: String, s: Vector2) -> VBoxContainer: UI.clear(box); var g := UI.Glass.new(28, 1.0); g.custom_minimum_size = s; box.add_child(g); var vr := get_viewport().get_visible_rect().size; g.position = Vector2(clampf(vr.x * 0.31, 460.0, maxf(460.0, vr.x - s.x - 40.0)), maxf(60, (vr.y - s.y) * 0.5)); var v := UI.v(12, [UI.gap(0, 2), UI.lbl(t, 32, UI.BONE, "head")]); g.add_child(v); g.modulate.a = 0.0; g.create_tween().tween_property(g, "modulate:a", 1.0, 0.18); return v
func _load(id: String) -> void: get_tree().paused = false; G.ui.fade(1.0, 0.4); await get_tree().create_timer(0.45).timeout; G.ui.loading(0.02, "Remembering"); G.ui.fade(0.0, 0.1); G.main.load_game(id)
func _new() -> void:
	var v := _panel("New game", Vector2(900, 640)); var o := {"passive": false, "pace": 1, "freebuild": false, "nopower": false, "all": false}
	_opt(v, "Creatures", "Some guard rich ground, ruins and the night. Your factory is left alone.", [["They defend their ground", false], ["They leave me be", true]], o, "passive"); _opt(v, "Pace", "How much each milestone and phase asks for.", [["Brisk", 0], ["Standard", 1], ["Long haul", 2]], o, "pace"); _opt(v, "Building", "Free building costs nothing and refunds nothing.", [["Costs materials", false], ["Free", true]], o, "freebuild"); _opt(v, "Power", "", [["Machines need it", false], ["Not needed", true]], o, "nopower"); _opt(v, "Unlocks", "Everything open from the start is for people who just want to build.", [["Earned", false], ["Everything open", true]], o, "all")
	v.add_child(UI.fill(UI.gap())); var b := UI.Btn.new("Begin", 28, func(): get_tree().paused = false; G.ui.fade(1.0, 0.8); G.audio.ui("ship"); await get_tree().create_timer(0.9).timeout; G.ui.loading(0.02, "Falling"); G.ui.fade(0.0, 0.1); G.main.new_game(o)); b.custom_minimum_size.y = 64; v.add_child(b)
func _chose(o: Dictionary, k: String, val, bs: Array, b: UI.Btn, cb) -> void:
	o[k] = val
	for x in bs: x.on = x == b
	if cb is Callable: cb.call()
func _opt(v: VBoxContainer, t: String, d: String, l: Array, o: Dictionary, k: String, cb = null) -> void:
	var h := UI.hb(8); var bs := []; for q in l: var b := UI.Btn.new(q[0], 19); b.on = typeof(o[k]) == typeof(q[1]) and o[k] == q[1] or (typeof(o[k]) in [2, 3] and typeof(q[1]) in [2, 3] and is_equal_approx(o[k], q[1])); bs.append(b); h.add_child(b); b.pressed.connect(func(): _chose(o, k, q[1], bs, b, cb))
	var lb := UI.lbl(t, 21); lb.custom_minimum_size.x = 250; v.add_child(UI.v(3, [UI.hb(16, [lb, h])] + ([UI.lbl(d, 16, UI.DIM)] if d != "" else [])))
func _saves() -> void:
	var v := _panel("Load game", Vector2(860, 660)); var l := UI.v(6); v.add_child(UI.fill(UI.scroll(l)))
	for s in G.saves(): var x := UI.Btn.new("Remove", 16); var b := UI.Btn.new("%s  %s" % [s.when, UI.time(s.time)], 21, func(): _load(s.id)); b.al = 0; b.sub = "Tier %d, %d of 5 phases%s" % [int(s.tier), int(s.phase), ", passive" if s.passive else ""]; b.tag = {"auto": "Autosave", "before_ending": "Before the end"}.get(s.id, ""); b.custom_minimum_size = Vector2(640, 64); x.pressed.connect(func(): _remove(x, s.id)); l.add_child(UI.hb(8, [UI.grow(b), x]))
func unreadable() -> void: _saves(); var g := box.get_child(-1); g.get_child(0).add_child(UI.lbl("That save is damaged and could not be opened. The others are untouched.", 19, UI.RED)); G.audio.ui("deny")
func _remove(x: UI.Btn, id: String) -> void:
	if x.text != "Sure?": x.text = "Sure?"; return
	DirAccess.remove_absolute(G.SAVE_DIR + id + ".kdn"); _saves()
static var stab := 0
func _settings() -> void:
	var v := _panel("Settings", Vector2(980, 780)); var hh := UI.hb(6); v.add_child(hh); var i := 0
	for t in ["Picture", "Sound", "Controls", "Play"]: var n := i; var b := UI.Btn.new(t, 20, func(): stab = n; _settings()); b.on = i == stab; hh.add_child(b); i += 1
	var l := UI.v(10); v.add_child(UI.fill(UI.scroll(l))); var S := G.set_; var ap := func(): G.save_settings()
	match stab:
		0:
			_opt(l, "Quality", "", [["Low", 0], ["Medium", 1], ["High", 2], ["Extreme", 3]], S, "quality", ap); _opt(l, "Global light", "Bounced light in real time. The largest single cost.", [["Off", false], ["On", true]], S, "gi", ap); _opt(l, "Upscaling", "", [["TAA", 0], ["FSR 2", 1]], S, "fsr", ap); _opt(l, "Hold a smooth frame rate", "Lowers the render scale by itself when the picture gets heavy.", [["Off", 0], ["30", 30], ["45", 45], ["60", 60]], S, "hold", ap); _opt(l, "Render scale", "The sharpest it may go. Lower this first if the picture is slow.", [["50%", 0.5], ["67%", 0.67], ["77%", 0.77], ["100%", 1.0]], S, "scale", ap); _opt(l, "Window", "", [["Full screen", true], ["Windowed", false]], S, "full", ap); _opt(l, "Vertical sync", "", [["Off", false], ["On", true]], S, "vsync", ap); _opt(l, "Frame limit", "", [["30", 30], ["45", 45], ["60", 60], ["120", 120], ["None", 0]], S, "fps", ap); _slide(l, "Field of view", "fov", 60, 110, 1); _slide(l, "Brightness", "exposure", 0.6, 1.6, 0.02); _opt(l, "Interface size", "", [["80%", 0.8], ["90%", 0.9], ["100%", 1.0], ["115%", 1.15], ["130%", 1.3]], S, "ui", ap)
		1: for q in [["Everything", "master"], ["Music", "music"], ["Effects", "sfx"], ["Voices", "voice"], ["Weather and places", "amb"]]: _slide(l, q[0], q[1], 0.0, 1.0, 0.01)
		2:
			_slide(l, "Mouse speed", "sens", 0.2, 3.0, 0.02); _opt(l, "Invert look", "", [["Off", false], ["On", true]], S, "invert", ap); l.add_child(UI.rule())
			var g := UI.grid(2, 10); l.add_child(g); for k in G.KEYS: var b := UI.Btn.new(G.key(k), 18); b.custom_minimum_size.x = 130; var lb := UI.lbl(G.KEYS[k][1], 18, UI.MUTE); lb.custom_minimum_size.x = 260; g.add_child(UI.hb(10, [lb, b])); b.pressed.connect(func(): _bind = k; b.text = "Press a key")
			l.add_child(UI.Btn.new("Put them back", 18, func(): S.keys = {}; G.bind_keys(); G.save_settings(); _settings()))
		3: _opt(l, "Subtitles", "", [["Off", false], ["On", true]], S, "subs", ap); _slide(l, "Head movement", "bob", 0.0, 1.0, 0.05); _slide(l, "Screen shake", "shake", 0.0, 1.0, 0.05); _opt(l, "Autosave", "", [["Off", 0], ["5 min", 5], ["10 min", 10], ["20 min", 20]], S, "auto", ap); if where == "pause": _opt(l, "Creatures", "", [["Defend their ground", false], ["Leave me be", true]], G.opts, "passive", func(): G.main.fauna.wipe())
func _slide(v: VBoxContainer, t: String, k: String, lo: float, hi: float, st: float) -> void:
	var s := HSlider.new(); s.min_value = lo; s.max_value = hi; s.step = st; s.value = G.set_[k]; s.custom_minimum_size = Vector2(360, 30); var a := StyleBoxFlat.new(); a.bg_color = Color(UI.BONE, 0.14); a.content_margin_top = 3; var b := StyleBoxFlat.new(); b.bg_color = UI.AMBER; b.content_margin_top = 3; s.add_theme_stylebox_override("slider", a); s.add_theme_stylebox_override("grabber_area", b); s.add_theme_stylebox_override("grabber_area_highlight", b); var im := GradientTexture2D.new(); im.width = 18; im.height = 18; im.fill = GradientTexture2D.FILL_RADIAL; im.fill_from = Vector2(0.5, 0.5); im.fill_to = Vector2(0.5, 0.0); var gr := Gradient.new(); gr.set_color(0, UI.BONE); gr.add_point(0.82, UI.BONE); gr.set_color(gr.get_point_count() - 1, Color(UI.BONE, 0)); im.gradient = gr; s.add_theme_icon_override("grabber", im); s.add_theme_icon_override("grabber_highlight", im)
	var l := UI.lbl("", 18, UI.MUTE, "mono"); var f := func(x): l.text = "%d" % int(x) if hi > 10 else "%d%%" % int(round(x * 100))
	f.call(s.value); s.value_changed.connect(func(x): G.set_[k] = x; f.call(x); G.settings_changed.emit()); s.drag_ended.connect(func(_c): G.save_settings()); var lb := UI.lbl(t, 21); lb.custom_minimum_size.x = 250; v.add_child(UI.hb(16, [lb, s, l]))
func key(e: InputEventKey) -> bool:
	if _bind != "":
		if e.keycode != KEY_ESCAPE: G.set_.keys[_bind] = e.physical_keycode; G.bind_keys(); G.save_settings()
		_bind = ""; _settings(); return true
	if e.keycode == KEY_ESCAPE and box.get_child_count() > 0: UI.clear(box); G.audio.ui("back"); return true
	return false
