class_name UI extends RefCounted
## Building blocks of the Resonant Glass interface.
const BONE := Color("ede3d1")
const MUTE := Color("a39c8f")
const DIM := Color("6f6b63")
const AMBER := Color("ffb466")
const TEAL := Color("5cf0cf")
const RED := Color("ff6a4a")
const VIOLET := Color("b79aff")
static var _f := {}
static var _white: Texture2D
static var _atlas: Texture2D
static var _icons := {}
static var _ic := {}
static func font(n: String) -> Font:
	if not _f.has(n):
		var b: FontFile = load("res://assets/fonts/%s.ttf" % {"head": "head", "body": "medium", "bold": "bold", "mono": "mono", "lore": "lore", "light": "body"}[n]); var v := FontVariation.new(); v.base_font = b
		if n == "head": v.variation_opentype = {"wght": 640}; v.spacing_glyph = 1
		elif n == "lore": v.variation_opentype = {"wght": 520}
		_f[n] = v
	return _f[n]
static func white() -> Texture2D:
	if _white == null: var i := Image.create(4, 4, false, Image.FORMAT_RGBA8); i.fill(Color.WHITE); _white = ImageTexture.create_from_image(i)
	return _white
static func icon_tex(id: String) -> Texture2D:
	if _atlas == null: _atlas = load("res://assets/icons_atlas.png"); _icons = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	id = {"b_wire": "cable", "b_engine": "e_engine", "b_boxcar": "b_freight", "b_tankcar": "b_fluid_freight", "b_lift3": "b_lift1"}.get(id, id)
	if not _icons.has(id): return null
	if not _ic.has(id): var t := AtlasTexture.new(); var k := int(_icons[id]); t.atlas = _atlas; t.region = Rect2((k % 20) * 128 + 2, (k / 20) * 128 + 2, 124, 124); t.filter_clip = true; _ic[id] = t
	return _ic[id]
static func fluid(id: String) -> bool: return DB.items.has(id) and DB.items[id].fluid
static func lbl(t: String, s := 20, c := BONE, f := "body", al := 0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", font(f)); l.add_theme_font_size_override("font_size", s); l.add_theme_color_override("font_color", c); l.horizontal_alignment = al; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l
static func para(t: String, s := 19, c := MUTE, w := 0.0, f := "body") -> Label: var l := lbl(t, s, c, f); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; l.vertical_alignment = VERTICAL_ALIGNMENT_TOP; return l
static func shadow(l: Label, k := 0.8) -> Label: l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, k)); l.add_theme_constant_override("shadow_offset_y", 1); l.add_theme_constant_override("shadow_outline_size", 6); return l
static func _kids(b: Node, kids: Array) -> Node:
	for k in kids: b.add_child(k)
	return b
static func v(sep := 8, kids := []) -> VBoxContainer: var b := VBoxContainer.new(); b.add_theme_constant_override("separation", sep); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; return _kids(b, kids)
static func hb(sep := 8, kids := []) -> HBoxContainer: var b := HBoxContainer.new(); b.add_theme_constant_override("separation", sep); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; return _kids(b, kids)
static func grid(n: int, g := 6) -> GridContainer: var b := GridContainer.new(); b.columns = n; b.add_theme_constant_override("h_separation", g); b.add_theme_constant_override("v_separation", g); return b
static func flow(g := 6) -> HFlowContainer: var b := HFlowContainer.new(); b.add_theme_constant_override("h_separation", g); b.add_theme_constant_override("v_separation", g); return b
static func gap(w := 0.0, h := 0.0) -> Control: var c := Control.new(); c.custom_minimum_size = Vector2(w, h); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c
static func grow(c: Control, r := 1.0) -> Control: c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; c.size_flags_stretch_ratio = r; return c
static func fill(c: Control) -> Control: c.size_flags_vertical = Control.SIZE_EXPAND_FILL; return c
static func rule(c := Color(0.93, 0.86, 0.74, 0.16)) -> ColorRect: var r := ColorRect.new(); r.color = c; r.custom_minimum_size = Vector2(0, 1); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r
static func scroll(c: Control, minv := Vector2.ZERO) -> ScrollContainer:
	var s := ScrollContainer.new(); s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.custom_minimum_size = minv; c.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(c); var bar := s.get_v_scroll_bar(); var sb := StyleBoxFlat.new(); sb.bg_color = Color(1, 1, 1, 0.03); sb.content_margin_left = 5; bar.add_theme_stylebox_override("scroll", sb); var g := StyleBoxFlat.new(); g.bg_color = Color(0.93, 0.86, 0.74, 0.28); bar.add_theme_stylebox_override("grabber", g); var g2 := g.duplicate(); g2.bg_color = AMBER; bar.add_theme_stylebox_override("grabber_highlight", g2); bar.add_theme_stylebox_override("grabber_pressed", g2); return s
static func icon(id: String, s := 48.0) -> Control: var i := Icon.new(); i.id = id; i.custom_minimum_size = Vector2(s, s); return i
static func clear(n: Node) -> void: for c in n.get_children(): n.remove_child(c); c.queue_free()
static func num(n: float) -> String: return ("%.1f" % n if n < 10.0 and absf(n - roundf(n)) > 0.05 else "%d" % int(roundf(n))) if n < 10000.0 else "%.1fk" % (n / 1000.0)
static func time(s: float) -> String: return "%d:%02d" % [int(s) / 60, int(s) % 60] if s < 3600 else "%d h %02d m" % [int(s) / 3600, (int(s) / 60) % 60]

class Icon extends Control:
	var id := "":
		set(x): id = x; queue_redraw()
	var dim := 1.0
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var k := minf(size.x, size.y); r = Rect2((size - Vector2(k, k)) * 0.5, Vector2(k, k))
		if UI.fluid(id):
			var c := DB.col(id); var o := r.get_center(); var p := PackedVector2Array(); for i in 25: var a := i / 24.0 * TAU; var q := 0.30 + 0.0 * a; var y := -cos(a); p.append(o + Vector2(sin(a) * q * (1.0 if y > 0 else 1.0 - absf(y) * 0.45), (y * q if y > 0 else y * 0.42)) * k)
			draw_colored_polygon(p, Color(c.lightened(0.12), dim)); draw_polyline(p, Color(c.lightened(0.5), 0.7 * dim), 1.5, true); draw_arc(o + Vector2(-0.02, 0.06) * k, k * 0.18, 2.2, 3.4, 8, Color(1, 1, 1, 0.5 * dim), 2.0, true); return
		var t := UI.icon_tex(id); if t: draw_texture_rect(t, r, false, Color(1, 1, 1, dim))

class Glass extends PanelContainer:
	var mat: ShaderMaterial
	func _init(m := 22, wave := 1.0, tint := Color(0.030, 0.044, 0.050, 0.80)) -> void:
		var s := StyleBoxEmpty.new(); s.set_content_margin_all(m); add_theme_stylebox_override("panel", s); mat = ShaderMaterial.new(); mat.shader = load("res://shaders/glass.gdshader"); mat.set_shader_parameter("wave", wave); mat.set_shader_parameter("tint", tint); material = mat; mouse_filter = Control.MOUSE_FILTER_STOP; resized.connect(func(): mat.set_shader_parameter("size", size); queue_redraw())
	func _draw() -> void: draw_texture_rect(UI.white(), Rect2(Vector2.ZERO, size), false)

class Btn extends Control:
	signal pressed
	var text := "":
		set(x): text = x; _fit(); queue_redraw()
	var fs := 21
	var on := false:
		set(x): on = x; queue_redraw()
	var off := false:
		set(x): off = x; queue_redraw()
	var icon_id := ""; var al := 1; var hv := 0.0; var sub := ""; var col := UI.AMBER; var quiet := false; var fnt := "bold"; var pad := 18.0; var tag := ""
	func _init(t := "", s := 21, cb = null) -> void: fs = s; text = t; mouse_filter = Control.MOUSE_FILTER_STOP; focus_mode = Control.FOCUS_NONE; if cb is Callable: pressed.connect(cb)
	func _fit() -> void: var w := UI.font(fnt).get_string_size(text, 0, -1, fs).x + pad * 2.0 + (fs * 1.8 if icon_id != "" else 0.0); custom_minimum_size = Vector2(maxf(custom_minimum_size.x, w), maxf(custom_minimum_size.y, fs * 1.95))
	func _notification(w: int) -> void:
		if w == NOTIFICATION_MOUSE_ENTER and not off: G.audio.ui("hover")
	func _process(dt: float) -> void: var t := 1.0 if get_global_rect().has_point(get_global_mouse_position()) and is_visible_in_tree() and not off and mouse_filter == Control.MOUSE_FILTER_STOP else 0.0; if absf(hv - t) > 0.002: hv = lerpf(hv, t, 1.0 - exp(-dt * 16.0)); queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			if off: G.audio.ui("deny")
			else: G.audio.ui("click"); pressed.emit()
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); var c := UI.DIM if off else (col if on else UI.BONE.lerp(col if quiet else Color.WHITE, hv))
		if not quiet: draw_rect(r, Color(col, 0.17 + 0.05 * hv) if on else Color(0.93, 0.86, 0.74, 0.045 + 0.07 * hv)); draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), Color(0.93, 0.86, 0.74, 0.18), 1.0)
		var k := maxf(hv, 1.0 if on else 0.0); if k > 0.01: draw_line(Vector2(0, size.y - 1), Vector2(size.x * k, size.y - 1), Color(col, 0.95) if on or quiet else Color(UI.BONE, 0.5), 2.0)
		if quiet and hv > 0.01 and al == 0: draw_line(Vector2(0, size.y * 0.25), Vector2(0, size.y * 0.75), Color(col, hv), 2.0)
		var f := UI.font(fnt); var tw := f.get_string_size(text, 0, -1, fs).x; var x := (size.x - tw) * 0.5 if al == 1 else pad + hv * (6.0 if quiet else 0.0)
		if icon_id != "": var s := size.y - 8.0; var t := UI.icon_tex(icon_id); if t: draw_texture_rect(t, Rect2(6, 4, s, s), false, Color(1, 1, 1, 0.4 if off else 1.0)); x = s + 16.0
		draw_string(f, Vector2(x, size.y * 0.5 + fs * 0.35 - (9.0 if sub != "" else 0.0)), text, 0, size.x - x - 4.0, fs, c)
		if sub != "": draw_string(UI.font("body"), Vector2(x, size.y * 0.5 + fs * 0.35 + 13.0), sub, 0, size.x - x - 4.0, 15, UI.MUTE)
		if tag != "": var w := UI.font("mono").get_string_size(tag, 0, -1, 14).x; draw_string(UI.font("mono"), Vector2(size.x - w - 12.0, size.y * 0.5 + 5.0), tag, 0, -1, 14, UI.MUTE)

class Slot extends Control:
	signal click(b: int, shift: bool)
	var id := "":
		set(x): id = x; queue_redraw()
	var n := -1:
		set(x): n = x; queue_redraw()
	var need := -1
	var hv := 0.0
	var sel := false:
		set(x): sel = x; queue_redraw()
	var prog := -1.0:
		set(x): prog = x; queue_redraw()
	var key := ""; var dim := false; var tip := ""; var lock := false
	func _init(s := 66.0, i := "", k := -1) -> void: custom_minimum_size = Vector2(s, s); id = i; n = k; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; mouse_exited.connect(func(): G.ui.tip(null)); mouse_entered.connect(func(): if id != "" or tip != "": G.ui.tip(self))
	func _process(dt: float) -> void: var t := 1.0 if get_global_rect().has_point(get_global_mouse_position()) and is_visible_in_tree() else 0.0; if absf(hv - t) > 0.01: hv = lerpf(hv, t, 1.0 - exp(-dt * 18.0)); queue_redraw()
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index <= 2: accept_event(); click.emit(e.button_index, e.shift_pressed)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size); draw_rect(r, Color(0.93, 0.86, 0.74, 0.04 + hv * 0.07 + (0.08 if sel else 0.0))); var lc := Color(0.93, 0.86, 0.74, 0.12 + hv * 0.4); if sel: lc = UI.AMBER
		draw_line(Vector2(0, size.y - 0.5), Vector2(size.x, size.y - 0.5), lc, 1.0 if not sel else 2.0); draw_line(Vector2(0.5, size.y), Vector2(0.5, size.y - 10), lc, 1.0); draw_line(Vector2(size.x - 0.5, 0), Vector2(size.x - 0.5, 10), lc, 1.0)
		if prog >= 0.0: draw_rect(Rect2(0, size.y * (1.0 - clampf(prog, 0, 1)), size.x, size.y * clampf(prog, 0, 1)), Color(UI.AMBER, 0.16))
		if id != "":
			var k := size.x * 0.86; var o := (size - Vector2(k, k)) * 0.5 - Vector2(0, 1); var a := 0.35 if dim or n == 0 else 1.0
			if UI.fluid(id): var c := DB.col(id); draw_circle(size * 0.5, k * 0.26, Color(c.lightened(0.1), a)); draw_arc(size * 0.5, k * 0.33, 0, TAU, 32, Color(c.lightened(0.4), 0.6 * a), 1.5, true)
			else: var t := UI.icon_tex(id); if t: draw_texture_rect(t, Rect2(o, Vector2(k, k)), false, Color(1, 1, 1, a))
		if n >= 0 and id != "":
			var s := UI.num(n) if need < 0 else "%s/%s" % [UI.num(n), UI.num(need)]; var fz := 16 if need < 0 else 14; var w := UI.font("mono").get_string_size(s, 0, -1, fz).x; var c := UI.BONE if need < 0 else (UI.TEAL if n >= need else UI.RED); draw_string_outline(UI.font("mono"), Vector2(size.x - w - 4, size.y - 5), s, 0, -1, fz, 5, Color(0, 0, 0, 0.75)); draw_string(UI.font("mono"), Vector2(size.x - w - 4, size.y - 5), s, 0, -1, fz, c)
		if key != "": draw_string_outline(UI.font("mono"), Vector2(4, 15), key, 0, -1, 13, 4, Color(0, 0, 0, 0.6)); draw_string(UI.font("mono"), Vector2(4, 15), key, 0, -1, 13, UI.MUTE)

class Dial extends Control:
	## Turn it like a metronome's weight.
	signal changed(v: float)
	var lo := 40.0
	var hi := 160.0
	var val := 120.0:
		set(x): val = x; queue_redraw()
	var unit := "bpm"; var drag := false; var title := "Tempo"; var snap := 1.0; var cons := 0.0
	func _init(s := 190.0) -> void: custom_minimum_size = Vector2(s, s)
	func _ang(v: float) -> float: return deg_to_rad(135.0 + 270.0 * inverse_lerp(lo, hi, v))
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton:
			if e.button_index == 1: drag = e.pressed; if drag: _turn(e.position)
			elif e.pressed and e.button_index in [4, 5]: val = clampf(val + (snap if e.button_index == 4 else -snap) * (5.0 if not e.shift_pressed else 1.0), lo, hi); changed.emit(val); G.audio.ui("tick")
			accept_event()
		elif e is InputEventMouseMotion and drag: _turn(e.position)
	func _turn(p: Vector2) -> void:
		var a := fposmod(rad_to_deg((p - size * 0.5).angle()) - 135.0, 360.0)
		if a > 315.0: a = 0.0
		var nv := snappedf(lerpf(lo, hi, clampf(a / 270.0, 0, 1)), snap)
		if nv != val: val = nv; changed.emit(val); G.audio.ui("tick")
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var o := size * 0.5; var r := size.x * 0.44; var b := exp(-fposmod(G.atmos.beat, 1.0) * 3.0)
		draw_arc(o, r, deg_to_rad(135), deg_to_rad(405), 72, Color(UI.BONE, 0.16), 2.0, true); draw_arc(o, r, deg_to_rad(135), _ang(val), 72, UI.AMBER, 3.0, true); draw_arc(o, r - 9, deg_to_rad(135), deg_to_rad(135 + 270 * cons), 72, Color(UI.TEAL, 0.5 + 0.5 * b), 2.0, true)
		for i in 28: var a := deg_to_rad(135.0 + i * 10.0); var d := Vector2.from_angle(a); draw_line(o + d * (r + 5), o + d * (r + (12 if i % 3 == 0 else 8)), Color(UI.BONE, 0.5 if i % 3 == 0 else 0.2), 1.0, true)
		var n := Vector2.from_angle(_ang(val)); draw_line(o + n * (r * 0.5), o + n * (r - 3), UI.BONE, 2.0, true); draw_circle(o + n * r, 5.0 + b * 2.0, UI.AMBER)
		var t := "%d" % int(val); var f := UI.font("mono"); var w := f.get_string_size(t, 0, -1, 34).x; draw_string(f, o + Vector2(-w * 0.5, 9), t, 0, -1, 34, UI.BONE); var w2 := UI.font("body").get_string_size(title + ", " + unit, 0, -1, 14).x; draw_string(UI.font("body"), o + Vector2(-w2 * 0.5, 30), title + ", " + unit, 0, -1, 14, UI.MUTE)

class Wave extends Control:
	## A running waveform: k is how much the thing is in time.
	var k := 0.0; var col := UI.TEAL; var act := 1.0
	func _init(w := 200.0, h := 40.0) -> void: custom_minimum_size = Vector2(w, h); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _process(_d: float) -> void: if is_visible_in_tree(): queue_redraw()
	func _draw() -> void:
		var p := PackedVector2Array(); var t := Time.get_ticks_msec() * 0.001; var n := int(size.x / 3.0); var bt := fposmod(G.atmos.beat, 1.0)
		for i in n + 1: var x := i / float(n); var e := sin(x * PI); var clean := sin((x * 6.0 - G.atmos.beat * 2.0) * TAU * 0.5); var mess := sin(x * 41.0 + t * 7.0) * 0.4 + sin(x * 23.0 - t * 5.0) * 0.5; p.append(Vector2(x * size.x, size.y * (0.5 + 0.42 * e * act * lerpf(mess * 0.5, clean, k) * (0.6 + 0.4 * exp(-bt * 3.0)))))
		draw_polyline(p, Color(UI.MUTE.lerp(col, k), 0.35 + 0.6 * k), 2.0, true)

class Bar extends Control:
	var val := 0.0:
		set(x): val = x; queue_redraw()
	var col := UI.AMBER; var bg := 0.10
	func _init(w := 200.0, h := 6.0, c := UI.AMBER) -> void: custom_minimum_size = Vector2(w, h); col = c; mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(UI.BONE, bg)); draw_rect(Rect2(0, 0, size.x * clampf(val, 0, 1), size.y), col)

class Graph extends Control:
	var series := []  # [[values], color]
	func _init(w := 400.0, h := 120.0) -> void: custom_minimum_size = Vector2(w, h)
	func _draw() -> void:
		draw_line(Vector2(0, size.y), size, Color(UI.BONE, 0.2)); var m := 1.0
		for s in series: for q in s[0]: m = maxf(m, q)
		for i in 4: draw_line(Vector2(0, size.y * i / 4.0), Vector2(size.x, size.y * i / 4.0), Color(UI.BONE, 0.06))
		for s in series:
			var a: Array = s[0]; if a.size() < 2: continue
			var p := PackedVector2Array(); for i in a.size(): p.append(Vector2(size.x * i / float(a.size() - 1), size.y * (1.0 - a[i] / m * 0.92)))
			draw_polyline(p, s[1], 2.0, true)
		draw_string(UI.font("mono"), Vector2(4, 16), UI.num(m), 0, -1, 14, UI.MUTE)
