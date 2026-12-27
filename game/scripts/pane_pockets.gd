class_name PanePockets extends Pane
## Pockets, equipment, and making things by hand.
var bench := false
var flash := 0.0
var sel := ""
var list_v: VBoxContainer
var det: VBoxContainer
var prog: UI.Bar
var ql: Label
var ring: Control
static var last := "iron_ingot"
func _init(b := false) -> void: super(); bench = b
func open() -> void:
	var o := frame("Craft Bench" if bench else "Pockets", Vector2(1420, 800)); var h := UI.hb(30); o.add_child(UI.fill(h))
	# left: what you wear
	var eq := UI.v(8); eq.custom_minimum_size.x = 250; h.add_child(eq); eq.add_child(section("Worn")); _equip(eq)
	# middle: pockets
	var m := UI.v(10); h.add_child(m); m.add_child(UI.hb(10, [section("Pockets"), UI.grow(UI.gap()), UI.Btn.new("Sort", 17, func(): G.sort_inv())])); var pk := Pocket.new(8, 64); m.add_child(UI.fill(UI.scroll(pk, Vector2(556, 560)))); m.add_child(UI.lbl("Left click carries a stack, right click half. Click outside to drop.", 16, UI.DIM))
	# right: craft
	var r := UI.v(10); h.add_child(UI.grow(r)); r.add_child(section("Make by hand" + (", twice as fast at the bench" if bench else ""))); var hh := UI.hb(18); r.add_child(UI.fill(hh)); list_v = UI.v(3); hh.add_child(UI.scroll(list_v, Vector2(220, 0))); det = UI.v(12); hh.add_child(UI.grow(det)); _list()
	G.progress_changed.connect(_list); live.append(_live)
func _cycle(s: String, opts: Array, v: VBoxContainer) -> void:
	var all := opts + [""]
	var n: String = all[(all.find(G.equip[s]) + 1) % all.size()]
	G.equip[s] = n
	if s == "weapon": G.player.weapon = n
	G.audio.ui("click"); UI.clear(v); v.add_child(section("Worn")); _equip(v)
func _equip(v: VBoxContainer) -> void:
	var names := {"weapon": "In hand", "head": "Head", "body": "Body", "legs": "Legs", "back": "Back"}
	for s in names:
		var id: String = G.equip[s]; var opts := []
		for e in G.owned: if DB.c.equipment[e].slot == s: opts.append(e)
		var sl := UI.Slot.new(66, "e_" + id if id != "" else ""); sl.tip = DB.c.equipment[id].name + ". " + DB.c.equipment[id].desc if id != "" else "Nothing here yet. The Workshop makes these."
		var row := UI.hb(12, [sl, UI.v(2, [UI.lbl(names[s], 16, UI.MUTE), UI.lbl(DB.c.equipment[id].name if id != "" else "Empty", 19, UI.BONE if id != "" else UI.DIM)])]); v.add_child(row)
		if opts.size() > 0: sl.click.connect(func(_b, _s): _cycle(s, opts, v))
	v.add_child(UI.gap(0, 6)); v.add_child(section("Tools")); var f := UI.flow(6); v.add_child(f)
	for e in G.owned: if DB.c.equipment[e].slot == "tool": var q := UI.Slot.new(56, "e_" + e); q.tip = DB.c.equipment[e].name + ". " + DB.c.equipment[e].desc; f.add_child(q)
	if f.get_child_count() == 0: v.add_child(UI.lbl("None yet", 17, UI.DIM))
func _list() -> void:
	if not is_inside_tree(): return
	UI.clear(list_v); var ks: Array = DB.c.hand.filter(func(r): return G.recipe_known(r) and DB.recipes[r].inp.all(func(q): return not DB.items[q[0]].fluid))
	if last not in ks and ks.size() > 0: last = ks[0]
	for r in ks: var b := UI.Btn.new(DB.recipes[r].name, 18, func(): last = r; _pick()); b.icon_id = DB.recipes[r].out[0][0]; b.al = 0; b.quiet = true; b.custom_minimum_size = Vector2(214, 42); b.set_meta("r", r); list_v.add_child(b)
	_pick()
func _pick() -> void:
	for b in list_v.get_children(): b.on = b.get_meta("r") == last
	UI.clear(det); var r = DB.recipes[last]; var out: String = r.out[0][0]
	det.add_child(UI.hb(16, [UI.icon(out, 96), UI.v(4, [UI.lbl(r.name + ("  x%d" % int(r.out[0][1]) if r.out[0][1] > 1 else ""), 25, UI.BONE, "bold"), UI.para(DB.items[out].desc, 20, UI.MUTE, 230, "lore")])])); det.add_child(UI.lbl("Needs", 17, UI.MUTE)); det.add_child(Cost.new(r.inp, 60))
	var h := UI.hb(8); for q in [1, 5, 25]: h.add_child(UI.Btn.new("Make %d" % q, 19, func(): _make(mini(q, _most()))))
	h.add_child(UI.Btn.new("All", 19, func(): if _most() > 0: G.ui.queue_craft(last, _most()))); det.add_child(h)
	prog = UI.Bar.new(300, 8); det.add_child(prog); ql = UI.para("", 18, UI.MUTE, 330); det.add_child(ql)
	ring = Control.new(); ring.custom_minimum_size = Vector2(330, 130); ring.draw.connect(_ring); det.add_child(ring); det.add_child(UI.para(G.story.hint("Press [jump] as the ring lands on the beat to work faster."), 17, UI.MUTE, 330))
func _most() -> int:
	var n := 999
	for c in DB.recipes[last].inp: n = mini(n, G.have(c[0]) / int(c[1]))
	return n
func _make(n: int) -> void:
	if n > 0: G.ui.queue_craft(last, n)
	else: G.ui.warn("You are missing something")
func _ring() -> void:
	var o := Vector2(165, 65); var b := fposmod(G.atmos.beat, 1.0); var on: bool = G.player.beat_ok(); var busy: bool = G.ui.craft.size() > 0; var a := 1.0 if busy else 0.3
	ring.draw_arc(o, 26, 0, TAU, 48, Color(UI.AMBER if on else UI.BONE, a), 2.5 if on else 1.5, true); ring.draw_arc(o, 26 + 38 * (1.0 - b), 0, TAU, 64, Color(UI.AMBER, a * b), 2.0, true); if flash > 0.0: ring.draw_arc(o, 26 + 40 * (1.0 - flash), 0, TAU, 48, Color(UI.TEAL, flash), 4.0, true)
func _process(dt: float) -> void: super(dt); flash = maxf(0.0, flash - dt * 3.0); if ring and is_instance_valid(ring): ring.queue_redraw(); prog.val = G.ui.craft_p if G.ui.craft.size() > 0 else 0.0
func _live() -> void: if ql: ql.text = "Nothing on the bench." if G.ui.craft.is_empty() else "Making " + ", ".join(G.ui.craft.map(func(c): return "%d %s" % [c.n, DB.recipes[c.r].name]))
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not G.ui.held.is_empty() and not glass.get_global_rect().has_point(e.global_position): var q = G.ui.held; G.main.drop_items(G.player.global_position - G.player.cam.global_basis.z * 1.5 + Vector3.UP * 1.2, q.i, int(q.n)); G.ui.held = {}; G.audio.ui("tick")
func key(e: InputEventKey) -> bool: return e.is_action("jump")
