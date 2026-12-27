class_name PanePlumb extends Pane
var id := 0
var v: VBoxContainer
func _init(i := 0) -> void: super(); id = i
func open() -> void: v = frame("The Plumb", Vector2(980, 760)); G.progress_changed.connect(_all); _all()
func _all() -> void:
	UI.clear(v); var p := G.phase_def(); var h := UI.hb(10); v.add_child(h)
	for q in DB.c.phases: var n := int(q.n); var b := UI.v(4, [UI.lbl("Phase %d" % n, 17, UI.TEAL if n <= G.phase else (UI.AMBER if n == G.phase + 1 else UI.DIM)), UI.lbl(q.name if n <= G.phase + 1 else "Later", 20, UI.BONE if n <= G.phase + 1 else UI.DIM)]); var r := UI.Bar.new(150, 3, UI.TEAL if n <= G.phase else UI.AMBER); r.val = 1.0 if n <= G.phase else 0.0; b.add_child(r); b.custom_minimum_size.x = 170; h.add_child(b)
	v.add_child(UI.rule())
	if p.is_empty(): v.add_child(UI.para("The line is taut and there is nothing left to hang on it.", 26, UI.MUTE, 800, "lore")); return
	v.add_child(UI.lbl("Load for %s" % p.name, 28, UI.BONE, "head"))
	for c in G.cost_of(p.parts):
		var d: int = int(G.phase_paid.get(c[0], 0)); var bar := UI.Bar.new(420, 6, UI.TEAL if d >= c[1] else UI.AMBER); bar.val = d / float(c[1]); var hv: int = G.have(c[0]); var b := UI.Btn.new("Load %d" % mini(hv, c[1] - d), 20, func(): if G.deliver_phase(c[0], 99999) > 0: G.audio.ui("deliver")); b.off = hv <= 0 or d >= c[1]; b.size_flags_vertical = SIZE_SHRINK_CENTER
		v.add_child(UI.hb(18, [UI.Slot.new(78, c[0]), UI.v(6, [UI.hb(12, [UI.lbl(DB.item_name(c[0]), 23), UI.lbl("%d / %d" % [d, c[1]], 20, UI.TEAL if d >= c[1] else UI.MUTE, "mono")]), bar]), UI.grow(UI.gap()), b]))
	v.add_child(UI.fill(UI.gap())); var go := UI.Btn.new("Finish the Metronome" if int(p.n) == 5 else "Send it up", 27, func():
		if int(p.n) == 5: G.ui.open_choice()
		else: G.ui.close_all(); G.audio.ui("ship"); G.finish_phase())
	go.off = not G.phase_ready(); go.custom_minimum_size.y = 66; v.add_child(go)
