class_name PaneHub extends Pane
## Milestones. Read-only when opened away from the Hub.
var id := 0
static var tier := -1
var left: VBoxContainer
var mid: VBoxContainer
var det: VBoxContainer
var pick := ""
func _init(i := 0) -> void: super(); id = i
func open() -> void:
	var o := frame("Milestones", Vector2(1420, 800), "" if id > 0 else "Deliver these at the Hub")
	var h := UI.hb(28); o.add_child(UI.fill(h)); left = UI.v(2); left.custom_minimum_size.x = 170; h.add_child(left); mid = UI.v(8); h.add_child(UI.scroll(mid, Vector2(480, 0))); det = UI.v(14); h.add_child(UI.grow(det)); if tier < 0 or G.milestone(G.active).size() > 0: tier = int(G.milestone(G.active).get("tier", maxi(tier, 0)))
	pick = G.active; G.progress_changed.connect(_all); _all()
func _all() -> void:
	UI.clear(left)
	for t in 10:
		var ms: Array = DB.c.milestones.filter(func(m): return int(m.tier) == t); var n: int = ms.filter(func(m): return G.done.has(m.id)).size(); var b := UI.Btn.new("Tier %d" % t if t > 0 else "Landing", 21, func(): tier = t; pick = ""; _all()); b.al = 0; b.quiet = true; b.custom_minimum_size = Vector2(170, 46); b.on = t == tier; b.off = not G.tier_open(t); b.tag = "%d/%d" % [n, ms.size()]; left.add_child(b)
	UI.clear(mid); var ms: Array = DB.c.milestones.filter(func(m): return int(m.tier) == tier)
	if pick == "" or int(G.milestone(pick).get("tier", -1)) != tier: pick = ms[0].id; for m in ms: if not G.done.has(m.id): pick = m.id; break
	for m in ms:
		var b := UI.Btn.new(m.name, 22, func(): pick = m.id; _all()); b.al = 0; b.custom_minimum_size = Vector2(470, 62); b.on = m.id == pick; b.tag = "Done" if G.done.has(m.id) else ("In hand" if m.id == G.active else ""); b.sub = m.desc; mid.add_child(b)
	_det()
func _det() -> void:
	UI.clear(det); var m := G.milestone(pick); if m.is_empty(): return
	det.add_child(UI.lbl(m.name, 32, UI.BONE, "head")); det.add_child(UI.para(m.desc, 23, UI.MUTE, 560, "lore")); var act: bool = m.id == G.active; var dn: bool = G.done.has(m.id)
	if not dn:
		det.add_child(section("Asks for"))
		for c in G.cost_of(m.cost):
			var p: int = int(G.paid.get(c[0], 0)) if act else 0; var bar := UI.Bar.new(200, 4, UI.TEAL if p >= c[1] else UI.AMBER); bar.val = p / float(c[1]); var r := UI.hb(14, [UI.Slot.new(56, c[0]), UI.v(4, [UI.hb(10, [UI.lbl(DB.item_name(c[0]), 20), UI.lbl("%d / %d" % [p, c[1]], 18, UI.TEAL if p >= c[1] else UI.MUTE, "mono")]), bar]), UI.grow(UI.gap())])
			if act and id > 0 and p < c[1]: var hv: int = G.have(c[0]); var b := UI.Btn.new("Deliver %d" % mini(hv, c[1] - p), 19, func(): if G.deliver(c[0], 99999) > 0: G.audio.ui("deliver")); b.off = hv <= 0; b.size_flags_vertical = SIZE_SHRINK_CENTER; r.add_child(b)
			else: r.add_child(UI.lbl("You have %d" % G.have(c[0]), 17, UI.DIM))
			det.add_child(r)
	det.add_child(section("Unlocks")); var f := UI.flow(8); det.add_child(f)
	for u in m.unlocks:
		var k: String = u.get_slice(":", 0); var i: String = u.get_slice(":", 1); var s: UI.Slot
		if k == "b": s = UI.Slot.new(74, "b_" + i); s.tip = DB.builds[i].name + ". " + DB.builds[i].desc if DB.builds.has(i) else i
		elif k == "r" and DB.recipes.has(i): s = UI.Slot.new(74, DB.recipes[i].out[0][0]); s.tip = "Recipe: " + DB.recipes[i].name
		elif k == "e": s = UI.Slot.new(74, "e_" + i if DB.c.equipment.has(i) else "e_engine"); s.tip = DB.c.equipment[i].name + ". " + DB.c.equipment[i].desc if DB.c.equipment.has(i) else "Locomotives and cars, in the build menu under Travel"
		elif k == "i": f.add_child(UI.lbl("+%s pocket slots" % i, 19, UI.BONE)); continue
		else: continue
		f.add_child(s)
	det.add_child(UI.fill(UI.gap()))
	if id > 0 and not dn and G.tier_open(int(m.tier)):
		if act: var b := UI.Btn.new("Ship it", 25, _ship); b.off = not G.ready_to_ship(); b.custom_minimum_size.y = 60; det.add_child(b)
		else: var b := UI.Btn.new("Take this one on", 22, func(): G.set_active(m.id); G.audio.ui("select")); b.custom_minimum_size.y = 54; det.add_child(b); det.add_child(UI.lbl("Whatever you delivered for the last one comes back to you.", 16, UI.DIM))
	elif not G.tier_open(int(m.tier)): det.add_child(UI.lbl("Opens with a later phase of the Plumb", 18, UI.DIM))
func _ship() -> void:
	G.finish_milestone(); G.audio.ui("ship"); pick = G.active
	if G.active != "": tier = int(G.milestone(G.active).tier)
	_all()
