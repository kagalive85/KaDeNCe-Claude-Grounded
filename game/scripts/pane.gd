class_name Pane extends Control
## Base of every full-screen panel.
var glass: UI.Glass
var body: VBoxContainer
var title_l: Label
var tools: HBoxContainer
var live := []        # callables run five times a second
var _t := 0.0
var pauses := false
var closable := true
func _init() -> void: set_anchors_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; process_mode = PROCESS_MODE_ALWAYS
func frame(t: String, s := Vector2(1240, 800), sub := "") -> VBoxContainer:
	glass = UI.Glass.new(28, 1.0); glass.custom_minimum_size = s; var cc := CenterContainer.new(); cc.set_anchors_preset(PRESET_FULL_RECT); cc.mouse_filter = MOUSE_FILTER_IGNORE; add_child(cc); cc.add_child(glass)
	var o := UI.v(14); glass.add_child(o); title_l = UI.lbl(t, 32, UI.BONE, "head"); tools = UI.hb(8); var h := UI.hb(16, [title_l]); if sub != "": h.add_child(UI.lbl(sub, 19, UI.MUTE))
	h.add_child(UI.grow(UI.gap())); h.add_child(tools); if closable: var x := UI.Btn.new("Close", 18, func(): G.ui.close_all()); x.quiet = true; h.add_child(x)
	o.add_child(UI.gap(0, 2)); o.add_child(h); body = UI.v(14); o.add_child(UI.fill(body)); glass.modulate.a = 0.0; return body
func _ready() -> void:
	if glass: var tw := create_tween(); tw.tween_property(glass, "modulate:a", 1.0, 0.16)
	open(); beat()
func open() -> void: pass
func beat() -> void: for c in live: c.call()
func _process(dt: float) -> void: _t -= dt; if _t <= 0.0: _t = 0.2; beat()
func key(_e: InputEventKey) -> bool: return false
func section(t: String, s := 19) -> Label: return UI.lbl(t, s, UI.AMBER)

class Pocket extends GridContainer:
	## The player's pockets as a grid. In "move" mode stacks can be carried around; otherwise clicking calls send.
	var send = null
	var slots := []
	func _init(cols := 8, s := 64.0) -> void:
		columns = cols; add_theme_constant_override("h_separation", 5); add_theme_constant_override("v_separation", 5)
		for i in G.inv.size(): var q := UI.Slot.new(s); q.click.connect(_click.bind(i)); add_child(q); slots.append(q)
		G.inv_changed.connect(refresh); refresh()
	func refresh() -> void: for i in mini(slots.size(), G.inv.size()): var e = G.inv[i]; slots[i].id = e.i if e else ""; slots[i].n = int(e.n) if e else -1
	func _click(b: int, shift: bool, i: int) -> void:
		var e = G.inv[i]
		if send is Callable and G.ui.held.is_empty():
			if e: var n: int = int(e.n) if b == 1 else maxi(1, int(e.n) / 2); var it: String = e.i; var k: int = send.call(it, n); if k > 0: e.n -= k; if e.n <= 0: G.inv[i] = null
			if e: G.inv_changed.emit(); G.audio.ui("tick")
			return
		var h: Dictionary = G.ui.held
		if h.is_empty():
			if e == null: return
			var n: int = int(e.n) if b == 1 else int(ceil(e.n / 2.0)); G.ui.held = {"i": e.i, "n": n}; e.n -= n; if e.n <= 0: G.inv[i] = null
		elif e == null: var n: int = h.n if b == 1 else 1; G.inv[i] = {"i": h.i, "n": n}; h.n -= n
		elif e.i == h.i: var n: int = mini(h.n if b == 1 else 1, G.stack(h.i) - int(e.n)); e.n += n; h.n -= n
		else: var o = e.duplicate(); G.inv[i] = h.duplicate(); G.ui.held = {"i": o.i, "n": int(o.n)}
		if G.ui.held.get("n", 0) <= 0: G.ui.held = {}
		G.audio.ui("tick"); G.inv_changed.emit()

class Cost extends HFlowContainer:
	## Row of "have / need" chips that keeps itself current.
	var list := []; var mul := 1; var _t := 0.0; var sz := 54.0
	func _init(l: Array, s := 54.0) -> void: list = l; sz = s; add_theme_constant_override("h_separation", 6); add_theme_constant_override("v_separation", 6); for c in l: var q := UI.Slot.new(s, c[0], 0); q.need = int(c[1]); add_child(q)
	func _process(dt: float) -> void: _t -= dt; if _t <= 0.0: _t = 0.25; for i in list.size(): var q = get_child(i); q.n = mini(G.have(list[i][0]), 99999); q.need = int(list[i][1]) * mul; q.queue_redraw()
