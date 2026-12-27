class_name PaneBuild extends Pane
## The build menu. Hover and press a number to put something on the hotbar.
static var cat := "special"
static var q := ""
var cats: VBoxContainer
var grid: HFlowContainer
var det: VBoxContainer
var over := ""
func open() -> void:
	var o := frame("Build", Vector2(1500, 820)); var s := LineEdit.new(); s.placeholder_text = "Search"; s.text = q; s.custom_minimum_size = Vector2(220, 36); PaneMenu.style_edit(s); s.text_changed.connect(func(t): q = t; _grid()); tools.add_child(s)
	var h := UI.hb(28); o.add_child(UI.fill(h)); cats = UI.v(2); cats.custom_minimum_size.x = 190; h.add_child(cats); grid = UI.flow(8); h.add_child(UI.grow(UI.scroll(grid))); det = UI.v(12); det.custom_minimum_size.x = 370; h.add_child(det)
	for c in UIText.cats():
		var b := UI.Btn.new(c[1], 21, func(): cat = c[0]; q = ""; s.text = ""; _grid()); b.al = 0; b.quiet = true; b.set_meta("c", c[0]); b.custom_minimum_size = Vector2(190, 44); cats.add_child(b)
		if _known(c[0]).is_empty(): b.off = true
	cats.add_child(UI.fill(UI.gap())); cats.add_child(UI.lbl("Paint", 17, UI.MUTE)); var pf := UI.flow(5); cats.add_child(pf)
	for c in ["b8603a", "cfc6b4", "4a6e78", "2f3438", "7a4a52", "8a9a5a", "c8a24a", "5a5480"]: var r := ColorRect.new(); r.color = Color(c); r.custom_minimum_size = Vector2(34, 26); r.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: G.fac.paint_now = c; G.audio.ui("tick"); G.toast.emit("New buildings use this paint", "", "note")); r.set_meta("tip", "Paint for structures"); pf.add_child(r)
	_grid()
func _known(c: String) -> Array:
	var o := G.known_builds(c)
	for v in Builder.VIRT: if Builder.VIRT[v].cat == c and G.main.builder.allowed(v): o.append(v)
	return o
func _grid() -> void:
	UI.clear(grid); for b in cats.get_children(): if b is UI.Btn: b.on = b.get_meta("c") == cat and q == ""
	var l := []
	if q != "": for c in UIText.cats(): l += _known(c[0]).filter(func(b): return q.to_lower() in G.main.builder.def(b).name.to_lower())
	else: l = _known(cat)
	if cat == "special" and q == "" and G.fac.hub_id() > 0: l.erase("hub")
	for b in l: var t := Tile.new(b); t.pressed.connect(func(): G.ui.close_all(); G.main.builder.pick_build(b)); t.hover.connect(func(): if over != b: over = b; _det()); grid.add_child(t)
	if l.is_empty(): grid.add_child(UI.lbl("Nothing here yet", 20, UI.DIM))
	over = l[0] if l.size() > 0 else ""; _det()
func _det() -> void:
	UI.clear(det); if over == "": return
	var d: Dictionary = G.main.builder.def(over); var ic := UI.icon("b_" + over, 230); ic.size_flags_horizontal = SIZE_SHRINK_CENTER; det.add_child(ic); det.add_child(UI.lbl(d.name, 29, UI.BONE, "head")); det.add_child(UI.para(d.desc, 22, UI.MUTE, 360, "lore"))
	var f := []
	if d.power > 0.0: f.append("Draws %s MW" % UI.num(d.power))
	elif d.power < 0.0: f.append("Makes %s MW" % UI.num(-d.power))
	if d.kind == "belt" or d.kind == "lift": f.append("%d items a minute" % int(d.param))
	elif d.kind == "pipe": f.append("%d cubic metres a minute" % int(d.param))
	elif d.kind == "container": f.append("%d slots" % int(d.param))
	elif d.kind == "pole": f.append("%d lines" % int(d.param))
	if d.size[0] > 0.0: f.append("%s by %s m" % [UI.num(d.size[0]), UI.num(d.size[1])])
	for t in f: det.add_child(UI.lbl(t, 18, UI.BONE))
	if d.cost.size() > 0: det.add_child(UI.lbl("Cost" + (" for every 2 m" if d.kind in Builder.PATHS else ""), 17, UI.MUTE)); det.add_child(Cost.new(d.cost, 62))
	else: det.add_child(UI.lbl("Free", 18, UI.TEAL))
	det.add_child(UI.fill(UI.gap())); det.add_child(UI.lbl("Press 1 to 0 to keep it on the hotbar", 16, UI.DIM))
func key(e: InputEventKey) -> bool:
	if e.physical_keycode >= KEY_0 and e.physical_keycode <= KEY_9 and over != "":
		var i: int = e.physical_keycode - KEY_1 if e.physical_keycode != KEY_0 else 9
		for k in 10: if G.hotbar[k] == over: G.hotbar[k] = ""
		G.hotbar[i] = over; G.audio.ui("click"); G.toast.emit("%s is on %d" % [G.main.builder.def(over).name, (i + 1) % 10], "b_" + over, "note"); return true
	return false
class Tile extends Control:
	signal pressed
	signal hover
	var b := ""; var hv := 0.0; var ok := true
	func _init(x: String) -> void: b = x; custom_minimum_size = Vector2(150, 164); mouse_entered.connect(func(): hover.emit(); G.audio.ui("hover")); ok = G.can_pay(G.main.builder.def(b).cost); texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	func _process(dt: float) -> void: var t := 1.0 if get_global_rect().has_point(get_global_mouse_position()) else 0.0; if absf(t - hv) > 0.01: hv = lerpf(hv, t, 1.0 - exp(-dt * 16.0)); queue_redraw()
	func _gui_input(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed and e.button_index == 1: accept_event(); G.audio.ui("click"); pressed.emit()
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.93, 0.86, 0.74, 0.035 + 0.06 * hv)); draw_line(Vector2(0, size.y), size, Color(UI.BONE, 0.18)); if hv > 0.01: draw_line(Vector2(0, size.y - 1), Vector2(size.x * hv, size.y - 1), UI.AMBER, 2.0)
		var t := UI.icon_tex("b_" + b); var g := 6.0 * hv; if t: draw_texture_rect(t, Rect2(20 - g, 8 - g, 110 + 2 * g, 110 + 2 * g), false, Color(1, 1, 1, 1.0 if ok else 0.45))
		var f := UI.font("body"); var n: String = G.main.builder.def(b).name; draw_multiline_string(f, Vector2(6, 133), n, 1, 138, 17, 2, UI.BONE if ok else UI.MUTE)
		var i := G.hotbar.find(b); if i >= 0: draw_string(UI.font("mono"), Vector2(8, 18), str((i + 1) % 10), 0, -1, 14, UI.AMBER)
