class_name PaneMachine extends Pane
## One panel for every working building. What it shows depends on what the building is.
var id := 0
var b := ""
var k := ""
var L: VBoxContainer
var R: VBoxContainer
var _w := {}
var picking := false
func _init(i := 0) -> void: super(); id = i
static func recipe_row(q: Dictionary, s := 52.0) -> Control:
	var f := UI.flow(5); var pm := 60.0 / maxf(q.time, 0.01)
	for c in q.inp: f.add_child(_rate(c, pm, s))
	f.add_child(UI.lbl("to", 17, UI.MUTE))
	for c in q.out: f.add_child(_rate(c, pm, s))
	return f
static func _rate(c: Array, pm: float, s: float) -> Control: var q := UI.Slot.new(s, c[0], int(c[1])); return UI.v(1, [q, UI.lbl(UI.num(c[1] * pm), 14, UI.MUTE, "mono", 1)])
func inf() -> Dictionary: return G.fac.sim.info(id)
func open() -> void:
	b = G.fac.nodes[id].b; k = G.fac.kind(b); var o := frame(DB.builds[b].name, Vector2(1360, 780)); var h := UI.hb(34); o.add_child(UI.fill(h)); L = UI.v(14); h.add_child(UI.grow(L)); R = UI.v(10); R.custom_minimum_size.x = 470; h.add_child(R)
	R.add_child(UI.hb(10, [section("Your pockets"), UI.grow(UI.gap()), UI.Btn.new("Sort", 16, func(): G.sort_inv())])); var pk := Pocket.new(7, 61); pk.send = _send; R.add_child(UI.fill(UI.scroll(pk))); R.add_child(UI.lbl("" if b in ["accum", "battery", "conductor", "pylon"] else "Click a stack to put it in, right click for half.", 16, UI.DIM)); _left()
	if G.paint_ok(b): tools.add_child(_paints())
func _paints() -> Control:
	var h := UI.hb(4); for c in ["", "cfc6b4", "b8603a", "4a6e78", "2f3438", "7a4a52", "8a9a5a", "c8a24a", "5a5480"]: var r := ColorRect.new(); r.color = Color(c) if c != "" else G.fac.paint_of(b); r.custom_minimum_size = Vector2(20, 20); r.size_flags_vertical = SIZE_SHRINK_CENTER; r.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: G.fac.paint(id, c if c != "" else G.fac.paint_of(b).to_html(false)); G.audio.ui("tick")); h.add_child(r)
	return h
func _send(it: String, n: int) -> int:
	if k == "machine" and inf().get("recipe", "") == "": G.ui.warn("Choose what it should make first"); return 0
	var got: int = G.fac.sim.insert(id, it, n); if got == 0: G.ui.warn("It has no use for that right now")
	return got
func _take(it: String, n: int) -> void: var r: int = mini(n, G.room(it)); if r > 0: var g: int = G.fac.sim.extract(id, it, r); if g > 0: G.add(it, g, true); G.audio.ui("tick")
func _left() -> void:
	live = []; _w = {}; UI.clear(L)
	match k:
		"machine": (_recipes() if picking or inf().get("recipe", "") == "" else _machine())
		"miner", "pump", "well": _work_head(); _miner(); _tempo()
		"gen", "geo": _work_head(); _gen(); (_tempo() if k == "gen" else null); _grid()
		"container", "depot": _store()
		"platform", "fplatform": _store(); _unload()
		"tank": _tank()
		"splitter", "smart": _split()
		"drone": _drone()
		"station": _station(); _grid()
		"battery": _battery(); _grid()
		"conductor": _conductor(); _grid()
		"mast": _mast(); _grid()
		"sink": _sink(); _made()
		"sign": _sign()
		_: L.add_child(UI.para(DB.builds[b].desc, 24, UI.MUTE, 760, "lore")); _power_line()
	beat()

# ---------------------------------------------------------------- machines
func _work_head() -> void:
	var st := UI.lbl("", 23, UI.BONE, "bold"); var wv := UI.Wave.new(300, 46); L.add_child(UI.hb(20, [UI.icon("b_" + b, 118), UI.v(6, [st, wv]), UI.grow(UI.gap()), _onoff()]))
	live.append(func(): var i := inf(); if i.is_empty(): G.ui.close_all.call_deferred(); return; var s := UIText.state(i); st.text = s[0]; st.add_theme_color_override("font_color", s[1]); wv.k = i.get("groove", 0.0) * i.get("cons", 0.0); wv.act = 1.0 if i.get("st", 0) == 1 else 0.12)
func _onoff() -> Control:
	var x := UI.Btn.new("Switch off", 18); x.pressed.connect(func(): G.fac.sim.set_off(id, not inf().get("off", false)); beat()); live.append(func(): x.text = "Switch on" if inf().get("off", false) else "Switch off"); x.size_flags_vertical = SIZE_SHRINK_CENTER; return x
func _recipes() -> void:
	L.add_child(UI.hb(12, [section("What should it make?"), UI.grow(UI.gap()), UI.Btn.new("Back", 17, func(): picking = false; _left()) if inf().get("recipe", "") != "" else UI.gap()])); var v := UI.v(6); L.add_child(UI.fill(UI.scroll(v)))
	var rs: Array = DB.by_machine.get(b, []).filter(func(r): return G.recipe_known(r))
	if rs.is_empty(): v.add_child(UI.lbl("No recipes learned for this yet", 20, UI.DIM))
	for r in rs:
		var q = DB.recipes[r]; var bt := UI.Btn.new(q.name, 20); bt.al = 0; bt.custom_minimum_size = Vector2(230, 78); bt.tag = ""; bt.pressed.connect(func(): _put(r)); var row := UI.hb(14, [bt, recipe_row(q, 48)]); v.add_child(row)
func _put(r: String) -> void:
	for s in G.fac.sim.set_recipe(id, r): G.give_or_drop(s[0], int(s[1]))
	picking = false; G.audio.ui("select"); _left()
func _machine() -> void:
	_work_head(); var i := inf(); var q = DB.recipes[i.recipe]; L.add_child(UI.hb(14, [UI.lbl(q.name, 27, UI.BONE, "head"), UI.Btn.new("Change", 17, func(): picking = true; _left())]))
	var h := UI.hb(10); L.add_child(h); var ins := []; var outs := []; var pm: float = 60.0 / q.time
	for c in q.inp: var s := UI.Slot.new(76, c[0], 0); s.need = int(c[1]); ins.append(s); s.click.connect(func(bt, _s): _take(c[0], 9999 if bt == 1 else 1)); h.add_child(UI.v(2, [s, _tag(c, pm)]))
	var p := UI.Bar.new(150, 8); p.size_flags_vertical = SIZE_SHRINK_CENTER; h.add_child(p)
	for c in q.out: var s := UI.Slot.new(76, c[0], 0); outs.append(s); s.click.connect(func(bt, _s): _take(c[0], 9999 if bt == 1 else 1)); h.add_child(UI.v(2, [s, _tag(c, pm)]))
	live.append(func():
		var z := inf(); p.val = z.get("prog", 0.0); var a: Array = z.get("inp", []); var o: Array = z.get("out", []); var spd: float = z.get("speed", 1.0)
		for n in mini(a.size(), ins.size()): ins[n].n = int(a[n][1]); ins[n].get_parent().get_child(1).text = "%s/min" % UI.num(q.inp[n][1] * pm * spd)
		for n in mini(o.size(), outs.size()): outs[n].n = int(o[n][1]); outs[n].get_parent().get_child(1).text = "%s/min" % UI.num(q.out[n][1] * pm * spd))
	_tempo()
func _tag(c: Array, pm: float) -> Label: return UI.lbl("%s/min" % UI.num(c[1] * pm), 15, UI.MUTE, "mono", 1)
func _tempo() -> void:
	L.add_child(UI.rule()); var i := inf(); var h := UI.hb(28); L.add_child(h); var d := UI.Dial.new(200); d.hi = 250.0 if G.has("x:tempo") else 160.0; d.val = i.get("tempo", 120.0); d.changed.connect(func(v): G.fac.sim.set_tempo(id, v); G.fac.nodes[id]["tempo"] = v; beat()); h.add_child(d); var v := UI.v(5); h.add_child(UI.grow(v)); var pw := UI.lbl("", 19); var ef := UI.lbl("", 19, UI.MUTE); v.add_child(pw); v.add_child(ef); v.add_child(UI.gap(0, 4)); v.add_child(section("Joined to", 18)); var ln := UI.v(3); v.add_child(UI.scroll(ln, Vector2(430, 130)))
	for q in [40, 60, 80, 120, 160]: pass
	live.append(func():
		var z := inf(); d.cons = z.get("groove", 0.0) * z.get("cons", 0.0); var bp: float = absf(DB.builds[b].power); pw.text = ("Draws %s MW of %s MW available" % [UI.num(bp * z.get("load", 1.0)), UI.num(z.get("cap", 0.0))]) if DB.builds[b].power > 0 else ""; ef.text = "Busy %d%% of the time, %s made so far" % [int(z.get("eff", 0.0) * 100), UI.num(z.get("made", 0.0))]
		UI.clear(ln); var ls: Array = z.get("links", [])
		if ls.is_empty(): ln.add_child(UI.para("Nothing yet. Belt it to other machines and match their tempo: the same, double, half, or 3:2.", 17, UI.MUTE, 420))
		for l in ls: var r := UIText.ratio(z.get("tempo", 120.0), l[1]); ln.add_child(UI.hb(8, [UI.icon("b_" + l[2], 26), UI.lbl("%s at %d" % [DB.builds[l[2]].name, int(l[1])], 17), UI.lbl(r[0], 17, UI.TEAL if r[1] else UI.RED)])))
func _miner() -> void:
	var i := inf(); var s := UI.Slot.new(84, i.get("item", ""), 0); s.click.connect(func(_b, _s): _take(inf().get("item", ""), 9999)); var l := UI.lbl("", 20); L.add_child(UI.hb(18, [s, UI.v(4, [UI.lbl(DB.item_name(i.get("item", "")), 24, UI.BONE, "bold"), l])])); live.append(func(): var z := inf(); s.n = int(z.get("buf", 0.0)); l.text = "%s a minute, %s deposit" % [UI.num(float(DB.builds[b].param) * z.get("rate", 1.0) * z.get("speed", 1.0)), {0.5: "poor", 1.0: "good", 2.0: "rich"}.get(z.get("rate", 1.0), "good")])
func _gen() -> void:
	var f := UI.flow(6); var l := UI.v(4); L.add_child(UI.hb(18, [f, l])); live.append(func():
		var z := inf(); UI.clear(f); UI.clear(l); for s in z.get("fuel", []): if s[1] > 0: var q := UI.Slot.new(78, s[0], int(s[1])); q.click.connect(func(_b, _s): _take(s[0], 9999)); f.add_child(q)
		if k == "gen" and z.get("fuel", []).filter(func(s): return s[1] > 0).is_empty(): f.add_child(UI.lbl("No fuel. Click fuel in your pockets, or belt it in.", 18, UI.AMBER))
		l.add_child(UI.lbl("Can make %s MW" % UI.num(-DB.builds[b].power * z.get("speed", 1.0)), 20)); l.add_child(UI.lbl("Grid uses %s of %s MW" % [UI.num(z.get("demand", 0.0)), UI.num(z.get("cap", 0.0))], 18, UI.MUTE)); if b in ["steamer", "pile", "dynamo"]: l.add_child(UI.lbl("Water %d" % int(z.get("water", 0.0)), 18, UI.MUTE if z.get("water", 0.0) > 1.0 else UI.RED)); if z.get("waste", 0) > 0: l.add_child(UI.lbl("Husk waiting: %d" % int(z.waste), 18, UI.AMBER)))
func _grid() -> void:
	## Four minutes of the whole factory's power: what it could make, what it wanted.
	var g := UI.Graph.new(780, 170); g.size_flags_horizontal = SIZE_EXPAND_FILL; L.add_child(UI.gap(0, 6)); L.add_child(UI.hb(18, [section("Power, last four minutes", 18), UI.lbl("Capacity", 16, UI.DIM), UI.lbl("Wanted", 16, UI.AMBER), UI.lbl("Supplied", 16, UI.TEAL)])); L.add_child(g)
	live.append(func():
		var h: Array = G.ui.grid_hist; g.series = [[h[2], UI.DIM], [h[1], UI.AMBER], [h[0], UI.TEAL]]; g.queue_redraw())
func _made() -> void:
	L.add_child(UI.gap(0, 6)); L.add_child(section("What the factory makes, a minute", 18)); var f := UI.v(5); L.add_child(UI.fill(UI.scroll(f)))
	live.append(func():
		UI.clear(f); var r: Array = G.fac.sim.rates().filter(func(q): return q[1] > 0.05); r.sort_custom(func(a, b): return a[1] > b[1])
		if r.is_empty(): f.add_child(UI.lbl("Nothing yet", 19, UI.DIM))
		for q in r.slice(0, 24): f.add_child(UI.hb(10, [UI.icon(q[0], 30), UI.grow(UI.lbl(DB.item_name(q[0]), 18)), UI.lbl(UI.num(q[1]), 17, UI.TEAL, "mono")])))
func _power_line() -> void: var l := UI.lbl("", 20); L.add_child(l); live.append(func(): var z := inf(); l.text = "Grid uses %s of %s MW" % [UI.num(z.get("demand", 0.0)), UI.num(z.get("cap", 0.0))] if z.has("cap") else "Not on a grid"; l.add_theme_color_override("font_color", UI.RED if z.get("sat", 1.0) < 0.99 and z.get("demand", 0.0) > 0.0 else UI.BONE))

# ---------------------------------------------------------------- holding
func _store() -> void:
	var t := UI.lbl("", 19, UI.MUTE); L.add_child(UI.hb(12, [section("Inside"), t, UI.grow(UI.gap()), UI.Btn.new("Take everything", 17, func(): for s in inf().get("slots", []): _take(s[0], 99999))])); var f := UI.flow(5); L.add_child(UI.fill(UI.scroll(f)))
	live.append(func():
		var z := inf(); var sl: Array = z.get("slots", []) if k != "depot" else G.fac.sim.depot(); t.text = "%d of %d slots" % [sl.size(), int(z.get("cap", 0))] if k != "depot" else "Shared by every Pocket Depot"
		if k == "fplatform": UI.clear(f); f.add_child(UI.hb(12, [UI.icon(z.get("item", ""), 70), UI.lbl("%s cubic metres" % UI.num(z.get("amt", 0.0)), 22)])); return
		while f.get_child_count() > sl.size(): var c := f.get_child(f.get_child_count() - 1); f.remove_child(c); c.queue_free()
		while f.get_child_count() < sl.size(): var c := UI.Slot.new(64); f.add_child(c); c.click.connect(func(bt, _s): (_take(c.id, G.stack(c.id) if bt == 1 else 1) if k != "depot" else _dep(c.id, G.stack(c.id) if bt == 1 else 1)))
		for n in sl.size(): var c = f.get_child(n); c.id = sl[n][0]; c.n = int(sl[n][1]))
func _dep(it: String, n: int) -> void: var g: int = G.fac.sim.depot_take(it, mini(n, G.room(it))); if g > 0: G.add(it, g, true)
func _unload() -> void: var x := UI.Btn.new("", 19); x.pressed.connect(func(): G.fac.sim.set_unload(id, not inf().get("unload", false)); beat()); L.add_child(x); live.append(func(): x.text = "Trains unload here" if inf().get("unload", false) else "Trains load here")
func _tank() -> void:
	var ic := UI.icon("", 110); var l := UI.lbl("", 24, UI.BONE, "bold"); var br := UI.Bar.new(420, 12, UI.TEAL); L.add_child(UI.hb(22, [ic, UI.v(8, [l, br])])); L.add_child(UI.Btn.new("Empty this pipe network", 18, func(): G.fac.sim.flush(id); G.audio.ui("back"))); L.get_child(-1).size_flags_horizontal = SIZE_SHRINK_BEGIN
	live.append(func(): var z := inf(); ic.id = z.get("fluid", ""); l.text = "%s, %s of %s" % [DB.item_name(z.get("fluid", "")) if z.get("fluid", "") != "" else "Empty", UI.num(z.get("vol", 0.0)), UI.num(z.get("vcap", 0.0))]; br.val = z.get("vol", 0.0) / maxf(z.get("vcap", 1.0), 1.0); br.col = DB.col(z.get("fluid", "")).lightened(0.2) if z.get("fluid", "") != "" else UI.TEAL)
func _split() -> void:
	if k == "splitter": L.add_child(UI.para("Shares what comes in evenly between its outputs.", 22, UI.MUTE, 700, "lore")); return
	L.add_child(UI.para("Each side takes what you tell it to. Rest means anything no other side asked for. Overflow only opens when everything else is full.", 19, UI.MUTE, 760)); var fl: Array = inf().get("filt", ["any", "any", "any"])
	for n in fl.size():
		var h := UI.hb(10); h.add_child(UI.lbl(["Left", "Ahead", "Right"][n] if n < 3 else str(n), 21)); h.get_child(0).custom_minimum_size.x = 90; var f: String = fl[n]; var cur := UI.Slot.new(60, f if DB.items.has(f) else ""); cur.tip = "Click an item in your pockets while this row is lit"; h.add_child(cur)
		for q in [["any", "Anything"], ["rest", "Rest"], ["overflow", "Overflow"], ["none", "Nothing"]]: var x := UI.Btn.new(q[1], 17, func(): G.fac.sim.set_filter(id, n, q[0]); _left()); x.on = f == q[0]; h.add_child(x)
		var ch := UI.Btn.new("Choose item", 17, func(): _pick_item(n)); ch.on = DB.items.has(f); h.add_child(ch); L.add_child(h)
func _pick_item(n: int) -> void:
	live = []; UI.clear(L); L.add_child(section("Send which item this way?")); var f := UI.flow(5); L.add_child(UI.fill(UI.scroll(f)))
	for i in DB.items: if not DB.items[i].fluid and G.seen.has("i:" + i): var s := UI.Slot.new(60, i); s.click.connect(func(_b, _s): G.fac.sim.set_filter(id, n, i); _left()); f.add_child(s)

# ---------------------------------------------------------------- the rest
func _name(t: String) -> LineEdit: var e := LineEdit.new(); e.text = t; e.custom_minimum_size = Vector2(360, 42); PaneMenu.style_edit(e); e.text_submitted.connect(func(s): G.fac.sim.set_tag(id, s); e.release_focus()); e.focus_exited.connect(func(): G.fac.sim.set_tag(id, e.text)); return e
func _drone() -> void:
	L.add_child(UI.hb(12, [UI.lbl("Name", 19, UI.MUTE), _name(inf().get("tag", ""))])); L.add_child(section("Flies to")); var v := UI.v(4); L.add_child(UI.scroll(v, Vector2(0, 170))); var here: Vector3 = inf().pos; var n := 0
	for o in G.fac.of(b): if o != id: n += 1; var z := G.fac.sim.info(o); var x := UI.Btn.new("%s, %d m" % [z.get("tag", "") if z.get("tag", "") != "" else "Port %d" % o, int(here.distance_to(z.pos))], 19, func(): G.fac.sim.set_pair(id, o); _left()); x.on = inf().get("pair", 0) == o; x.al = 0; v.add_child(x)
	if n == 0: v.add_child(UI.lbl("Build a second Drone Port and pair them here", 19, UI.DIM))
	for q in [["Going out, and battery cells for the flight", "inn"], ["Arrived", "out"]]: L.add_child(section(q[0], 18)); var f := UI.flow(5); f.custom_minimum_size.y = 66; L.add_child(f); live.append(func(): UI.clear(f); for s in inf().get(q[1], []): var c := UI.Slot.new(60, s[0], int(s[1])); c.click.connect(func(_b, _s): _take(s[0], 9999)); f.add_child(c))
func _station() -> void:
	var e := _name(inf().get("name", "")); L.add_child(UI.hb(12, [UI.lbl("Station name", 19, UI.MUTE), e])); L.add_child(UI.para("Put Freight Platforms in line behind it, one for each car. Trains stop with the locomotive on this piece.", 19, UI.MUTE, 760)); L.add_child(section("Trains")); for t in G.fac.sim.trains(): L.add_child(UI.Btn.new(t.name, 19, func(): G.ui.open_train(t.id)))
	_power_line()
func _battery() -> void: var l := UI.lbl("", 24, UI.BONE, "bold"); var br := UI.Bar.new(460, 14, UI.TEAL); L.add_child(l); L.add_child(br); L.add_child(UI.para("Fills when the grid has power to spare, and gives it back when it hasn't.", 21, UI.MUTE, 700, "lore")); live.append(func(): var z := inf(); l.text = "%s of %s MW minutes" % [UI.num(z.get("charge", 0.0) / 60.0), UI.num(z.get("charge_cap", 0.0) / 60.0)]; br.val = z.get("charge", 0.0) / maxf(z.get("charge_cap", 1.0), 1.0)); _power_line()
func _conductor() -> void:
	var w := UI.Wave.new(780, 120); L.add_child(w); var l := UI.lbl("", 24, UI.BONE, "bold"); var l2 := UI.lbl("", 19, UI.MUTE); L.add_child(l); L.add_child(l2); var br := UI.Bar.new(520, 6, UI.TEAL); L.add_child(br); L.add_child(UI.para("Hears every machine within %d m. Machines keep time when they never stop and their neighbours run at related tempos. Every one that does adds to the next Overtone." % int(DB.builds[b].param), 21, UI.MUTE, 760, "lore")); _power_line()
	live.append(func(): var z := inf(); var s: float = z.get("score", 0.0); w.k = clampf(s / 12.0, 0, 1); l.text = "%s machines' worth of cadence" % UI.num(s); l2.text = "Next Overtone %d%%. You have %d." % [int(G.overtone_acc / G.overtone_goal * 100), G.overtones]; br.val = G.overtone_acc / G.overtone_goal)
func _mast() -> void:
	var p: Vector3 = G.fac.nodes[id].root.position; L.add_child(UI.para("It turns, and it writes down what it hears. The map around it is clear out to a kilometre.", 23, UI.MUTE, 760, "lore")); L.add_child(UI.lbl("Countries heard: %d of 8" % G.story.masts(), 24, UI.BONE, "bold")); L.add_child(UI.lbl(DB.BIOMES[G.world.k.biome(p.x, p.z)], 20, UI.AMBER)); _power_line()
func _sink() -> void: var l := UI.lbl("", 24, UI.BONE, "bold"); var br := UI.Bar.new(520, 8, UI.TEAL); L.add_child(l); L.add_child(br); L.add_child(UI.para("Belt anything solid into it. The more work that went into a thing, the more the Offertory thinks of it.", 22, UI.MUTE, 760, "lore")); live.append(func(): var g := 1000.0 * pow(1.35, float(G.flags.get("ot_bought", 0))); l.text = "%s of %s towards an Overtone" % [UI.num(G.points), UI.num(g)]; br.val = G.points / g); _power_line()
func _sign() -> void: var e := _name(inf().get("tag", "")); L.add_child(UI.hb(12, [UI.lbl("Says", 19, UI.MUTE), e])); e.text_changed.connect(func(t): G.fac.sim.set_tag(id, t); G.fac._sign(id))
