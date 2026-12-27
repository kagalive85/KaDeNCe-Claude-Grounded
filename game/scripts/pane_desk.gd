class_name PaneDesk extends Pane
## Research, and Variations bought with Overtones.
static var tab := 0
var v: VBoxContainer
var tabs := []
var bar: UI.Bar
var bl: Label
func open() -> void:
	var o := frame("Listening Desk", Vector2(1420, 820)); for i in 3: var b := UI.Btn.new(["Studies", "Variations", "Murmur Depot"][i], 20, func(): tab = i; _all()); tools.add_child(b); tabs.append(b); if i == 2 and not G.has("x:depot"): b.visible = false
	bl = UI.lbl("", 19, UI.MUTE); bar = UI.Bar.new(500, 4, UI.TEAL); o.add_child(UI.hb(16, [bl, bar])); bar.size_flags_vertical = SIZE_SHRINK_CENTER; v = UI.v(12); o.add_child(UI.fill(UI.scroll(v))); G.progress_changed.connect(_all); live.append(_live); _all()
func _live() -> void:
	var r: Dictionary = G.researching; bar.visible = not r.is_empty(); if r.is_empty(): bl.text = "Overtones: %d" % G.overtones; return
	bl.text = "Studying %s, %s left.  Overtones: %d" % [G.research_def(r.id).name, UI.time(ceil(r.t)), G.overtones]; bar.val = 1.0 - r.t / r.len
func _all() -> void:
	for i in 3: tabs[i].on = i == tab
	UI.clear(v); [_studies, _variations, _depot][tab].call()
func _studies() -> void:
	var trees := {}; for r in DB.c.research: if not trees.has(r.tree): trees[r.tree] = []
	for r in DB.c.research: trees[r.tree].append(r)
	for t in trees:
		var row := UI.hb(12); row.add_child(UI.lbl(t, 22, UI.AMBER, "bold")); row.get_child(0).custom_minimum_size.x = 110
		for r in trees[t]:
			var dn: bool = G.research.has(r.id); var open_: bool = r.pre == null or G.research.has(r.pre); var g := UI.v(6); g.custom_minimum_size = Vector2(292, 118); var st := StyleBoxFlat.new(); st.bg_color = Color(UI.BONE, 0.05 if open_ else 0.02); st.set_content_margin_all(12); st.border_width_left = 2; st.border_color = UI.TEAL if dn else (UI.AMBER if open_ else Color(UI.BONE, 0.1)); var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", st); pc.add_child(g); row.add_child(pc)
			if not open_ and not dn: g.add_child(UI.lbl(r.name, 20, UI.DIM)); g.add_child(UI.lbl("Needs %s" % G.research_def(r.pre).name, 16, UI.DIM)); continue
			g.add_child(UI.lbl(r.name, 21, UI.BONE, "bold")); g.add_child(UI.para(r.desc, 18, UI.MUTE, 262, "lore"))
			if dn: g.add_child(UI.lbl("Understood", 17, UI.TEAL))
			elif G.researching.get("id", "") == r.id: g.add_child(UI.lbl("Listening now", 17, UI.AMBER))
			else: var b := UI.Btn.new("Study, %s" % UI.time(r.time), 17, func(): if G.can_research(r.id): G.start_research(r.id); G.audio.ui("select") else: G.audio.ui("deny")); b.off = not G.can_research(r.id); g.add_child(Cost.new(G.cost_of(r.cost), 46)); g.add_child(b)
		v.add_child(row)
func _pool() -> Array: return DB.recipes.keys().filter(func(r): var q = DB.recipes[r]; return q.alt and not G.has("r:" + r) and (q.machine == "bench" or G.has("b:" + q.machine)) and q.inp.all(func(i): return G.seen.has("i:" + i[0]) or DB.items[i[0]].fluid))
func _variations() -> void:
	v.add_child(UI.para("A Variation is another way to make something you already make. Each costs one Overtone. Earn them from the Conductor, the Offertory, and Held Notes out in the world.", 20, UI.MUTE, 1200))
	var off: Array = G.flags.get("offer", []); off = off.filter(func(r): return not G.has("r:" + r))
	if off.is_empty(): var p := _pool(); p.shuffle(); off = p.slice(0, 3); G.flags["offer"] = off
	if off.is_empty(): v.add_child(UI.lbl("Nothing to offer yet. Handle more materials and build more machines first.", 21, UI.BONE)); return
	var h := UI.hb(18); v.add_child(h)
	for r in off: h.add_child(_card(r))
	v.add_child(section("Learned")); var f := UI.flow(10); v.add_child(f)
	for r in DB.recipes: if DB.recipes[r].alt and G.has("r:" + r): f.add_child(UI.hb(8, [UI.icon(DB.recipes[r].out[0][0], 36), UI.lbl(DB.recipes[r].name, 18, UI.MUTE)]))
func _card(r: String) -> Control:
	var q = DB.recipes[r]; var st := StyleBoxFlat.new(); st.bg_color = Color(UI.BONE, 0.05); st.set_content_margin_all(20); var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", st); pc.custom_minimum_size = Vector2(420, 330); var g := UI.v(10); pc.add_child(g); g.add_child(UI.lbl(q.name, 25, UI.BONE, "bold")); g.add_child(UI.lbl("%s, every %s s" % [DB.builds.get(q.machine, {"name": "By hand"}).name, UI.num(q.time)], 17, UI.MUTE)); g.add_child(PaneMachine.recipe_row(q, 56)); g.add_child(UI.fill(UI.gap())); var b := UI.Btn.new("Learn it for 1 Overtone", 20, func(): if G.overtones > 0: G.overtones -= 1; G.flags["offer"] = []; G.audio.ui("unlock"); G.grant(["r:" + r])); b.off = G.overtones < 1; g.add_child(b); return pc
func _depot() -> void:
	v.add_child(UI.para("The Murmur keeps what you give it somewhere else, and hands it back wherever you are. Building and crafting draw on it by themselves.", 20, UI.MUTE, 1200)); var c := 2 + G.depot_level * 2; var b := UI.Btn.new("Deepen it for %d Overtones" % c, 21, func(): G.overtones -= c; G.depot_level += 1; G.apply_perks(); G.progress_changed.emit()); b.off = G.overtones < c or G.depot_level >= 5; v.add_child(UI.hb(16, [UI.lbl("Depth %d" % (G.depot_level + 1), 24, UI.BONE, "bold"), b])); var f := UI.flow(6); v.add_child(f); for i in G.depot_amt: f.add_child(UI.Slot.new(68, i, int(G.depot_amt[i])))
	if G.depot_amt.is_empty(): v.add_child(UI.lbl("Nothing in it yet. Belt something into a Murmur Depot.", 19, UI.DIM))
