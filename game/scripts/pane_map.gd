class_name PaneMap extends Pane
## The chart. Drag to move, wheel to zoom, click to drop a pin.
static var off := Vector2(-1, 0)
static var zoom := 3.0
static var show_ := {"ore": true, "sites": true, "build": true}
static var _h: Texture2D
static var _b: Texture2D
var chart: ColorRect
var ov: Control
var mat: ShaderMaterial
var drag := false
var moved := 0.0
var hov := ""
func open() -> void:
	chart = ColorRect.new(); chart.set_anchors_preset(PRESET_FULL_RECT); mat = DB.sm("map"); chart.material = mat; chart.mouse_filter = MOUSE_FILTER_IGNORE; add_child(chart)
	if _h == null: _h = ImageTexture.create_from_image(G.world.k.height_image()); _b = load("res://assets/map_b.png")
	mat.set_shader_parameter("hgt", _h); mat.set_shader_parameter("bio", _b); mat.set_shader_parameter("seen_t", G.world.seen_tex()); var p: Vector3 = G.player.global_position; off = Vector2(p.x, p.z) / 8192.0 + Vector2(0.5, 0.5)
	ov = Control.new(); ov.set_anchors_preset(PRESET_FULL_RECT); ov.mouse_filter = MOUSE_FILTER_IGNORE; ov.draw.connect(_ov); ov.texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; add_child(ov)
	var g := UI.Glass.new(18, 0.7); g.position = Vector2(34, 34); add_child(g); var v := UI.v(8, [UI.lbl("Sarabande", 27, UI.BONE, "head")]); g.add_child(v)
	for q in [["ore", "Deposits you have sounded"], ["sites", "Places"], ["build", "Your factory"]]: var b := UI.Btn.new(q[1], 18); b.al = 0; b.quiet = true; b.on = show_[q[0]]; b.pressed.connect(func(): show_[q[0]] = not show_[q[0]]; b.on = show_[q[0]]); v.add_child(b)
	v.add_child(UI.lbl("Click to drop a pin", 16, UI.DIM)); var c := UI.Btn.new("Close", 18, func(): G.ui.close_all()); c.quiet = true; c.al = 0; v.add_child(c)
func asp() -> Vector2: return Vector2(maxf(size.x / maxf(size.y, 1), 1.0), 1.0)
func to_s(x: float, z: float) -> Vector2: return ((Vector2(x, z) / 8192.0 + Vector2(0.5, 0.5) - off) * zoom / asp() + Vector2(0.5, 0.5)) * size
func to_w(p: Vector2) -> Vector2: return (((p / size - Vector2(0.5, 0.5)) * asp() / zoom + off) - Vector2(0.5, 0.5)) * 8192.0
func _process(dt: float) -> void: super(dt); mat.set_shader_parameter("off", off); mat.set_shader_parameter("zoom", zoom); mat.set_shader_parameter("asp", asp()); ov.queue_redraw()
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [4, 5] and e.pressed: var a := to_w(e.position); zoom = clampf(zoom * (1.18 if e.button_index == 4 else 0.85), 1.0, 26.0); var b := to_w(e.position); off += (a - b) / 8192.0
		elif e.button_index == 1:
			drag = e.pressed; if e.pressed: moved = 0.0
			elif moved < 5.0:
				var w := to_w(e.position)
				if G.flags.has("pin") and to_s(G.flags.pin[0], G.flags.pin[1]).distance_to(e.position) < 16.0: G.flags.erase("pin")
				else: G.flags["pin"] = [w.x, w.y]
			if not e.pressed and moved < 5.0: G.audio.ui("tick")
	elif e is InputEventMouseMotion and drag: off -= e.relative / size * asp() / zoom; moved += e.relative.length(); off = off.clamp(Vector2.ZERO, Vector2.ONE)
func _word(p: Vector2, s: String, z: int, c: Color, f := "body") -> void: var fo := UI.font(f); var w := fo.get_string_size(s, 0, -1, z).x; ov.draw_string_outline(fo, p - Vector2(w * 0.5, 0), s, 0, -1, z, 7, Color(0.01, 0.015, 0.02, 0.8)); ov.draw_string(fo, p - Vector2(w * 0.5, 0), s, 0, -1, z, c)
func _ov() -> void:
	var m := ov.get_local_mouse_position(); var best := 26.0; var tip_ := ""
	for i in 9: if G.flags.has("biome%d" % i): var c: Vector2 = [Vector2(-300, 1500), Vector2(-2300, 1400), Vector2(2100, -1500), Vector2(1700, 2200), Vector2(2500, 700), Vector2(200, 3000), Vector2(-2700, -900), Vector2(-900, -2700), Vector2(350, -200)][i]; _word(to_s(c.x, c.y), DB.BIOMES[i], 27, Color(UI.BONE, 0.62), "lore")
	if show_.build:
		for id in G.fac.nodes:
			var n = G.fac.nodes[id]
			if n.has("pts"): if zoom > 2.0: var a := PackedVector2Array(); for q in n.pts: a.append(to_s(q.x, q.z)); if a.size() > 1: ov.draw_polyline(a, {"rail": UI.BONE, "pipe": UI.TEAL}.get(G.fac.kind(n.b), UI.AMBER), 1.5)
			elif n.has("root"): var s = DB.builds[n.b].size; var p := to_s(n.root.position.x, n.root.position.z); var k: float = maxf(minf(s[0], s[1]) / 8192.0 * zoom * size.y, 1.5); ov.draw_rect(Rect2(p - Vector2(k, k) * 0.5, Vector2(k, k)), Color(G.fac.paint_of(n.b).lightened(0.25), 0.9))
	if show_.ore:
		for i in DB.layout.nodes.size():
			if not G.flags.has("node%d" % i): continue
			var n = DB.layout.nodes[i]; var p := to_s(n.x, n.z); var k := clampf(9.0 + zoom * 1.1, 11.0, 24.0); var u: bool = G.fac.used_nodes.has(i); ov.draw_circle(p, k * 0.72, Color(0.02, 0.03, 0.035, 0.85), true, -1.0, true); ov.draw_arc(p, k * 0.72, 0, TAU * [0.34, 0.67, 1.0][int(n.p)], 24, UI.DIM if u else UI.TEAL, 2.0, true); var ic: String = {"geyser": "b_vent"}.get(n.res, n.res); var t := UI.icon_tex(ic)
			if t: ov.draw_texture_rect(t, Rect2(p - Vector2(k, k) * 0.5, Vector2(k, k)), false, Color(1, 1, 1, 0.5 if u else 1.0))
			else: ov.draw_circle(p, k * 0.35, DB.col(n.res).lightened(0.2), true, -1.0, true)
			if p.distance_to(m) < best: best = p.distance_to(m); tip_ = "%s, %s%s" % [G.main.res_name(n.res), ["poor", "good", "rich"][int(n.p)], ", in use" if u else ""]
	if show_.sites:
		for s in G.main.marks.data.sites:
			if not G.flags.has("site:" + s.id) and s.id != "pod": continue
			var p := to_s(s.x, s.z); ov.draw_arc(p, 6, 0, TAU, 20, UI.VIOLET, 2.0, true); if zoom > 2.4: _word(p + Vector2(0, 24), s.name, 17, Color(UI.BONE, 0.9))
			if p.distance_to(m) < best: best = p.distance_to(m); tip_ = s.name if zoom <= 2.4 else ""
	for l in G.story.leads(): var p := to_s(l.pos.x, l.pos.z); ov.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(7, 0), p + Vector2(0, 9), p + Vector2(-7, 0)]), UI.AMBER); if p.distance_to(m) < best: best = p.distance_to(m); tip_ = l.text
	for d in G.fac.drones.values(): ov.draw_circle(to_s(d.position.x, d.position.z), 3.0, UI.BONE)
	for tr in G.fac.trains.values(): if tr.size() > 0: ov.draw_circle(to_s(tr[0].position.x, tr[0].position.z), 5.0, UI.AMBER, true, -1.0, true)
	for s in G.main.skimmers: ov.draw_circle(to_s(s.global_position.x, s.global_position.z), 4.0, UI.TEAL, true, -1.0, true)
	if G.flags.has("grave_at"): var a = G.flags.grave_at; var p := to_s(a[0], a[2]); ov.draw_arc(p, 9, 0, TAU, 20, UI.RED, 3.0, true); _word(p + Vector2(0, 26), "Your things", 17, UI.RED)
	if G.flags.has("pin"): var p := to_s(G.flags.pin[0], G.flags.pin[1]); ov.draw_line(p, p - Vector2(0, 22), UI.VIOLET, 2.0); ov.draw_circle(p - Vector2(0, 24), 6, UI.VIOLET, true, -1.0, true)
	var pp: Vector3 = G.player.global_position; var o := to_s(pp.x, pp.z); var y: float = -G.player.yaw - PI / 2; var pts := PackedVector2Array([o + Vector2.from_angle(y) * 15, o + Vector2.from_angle(y + 2.5) * 11, o + Vector2.from_angle(y + PI) * 5, o + Vector2.from_angle(y - 2.5) * 11]); ov.draw_colored_polygon(pts, UI.BONE); ov.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0, 0, 0, 0.6), 1.5, true)
	if tip_ != "": _word(m + Vector2(0, -20), tip_, 20, UI.BONE, "bold")
	var km := 8192.0; var step: float = [1000.0, 500.0, 250.0, 100.0][0 if zoom < 3 else (1 if zoom < 7 else (2 if zoom < 14 else 3))]; var px := step / km * zoom * size.y; ov.draw_line(Vector2(size.x - 50 - px, size.y - 44), Vector2(size.x - 50, size.y - 44), UI.BONE, 2.0); _word(Vector2(size.x - 50 - px * 0.5, size.y - 54), "%d m" % int(step), 16, UI.MUTE, "mono")
