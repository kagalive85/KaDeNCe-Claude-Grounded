class_name PaneCodex extends Pane
static var tab := 0
static var item := "iron_ore"
var v: VBoxContainer
var tabs := []
const CR := {"mumbler": ["Mumbler", "Grazes in rings and hums to the ground. Harmless. The ground hums back."], "lanternback": ["Lanternback", "One animal, forty mosses, and a frog. Walks the same loop for a century."], "skein": ["Skein", "Flies in chords. Each bird holds one note and steers by the harmony."], "thimblewick": ["Thimblewick", "Small, warm, curious. Collects shiny things and forgets where."], "leviathan": ["Leviathan", "Seen from below, once in a while, very high up. Nobody has seen it land."], "glasshound": ["Glasshound", "Hunts by sound, in threes. Its plates crack if you hit them in time."], "spitter": ["Kettle Spitter", "Drinks from vents and shares it with strangers. Keep moving sideways."], "warden": ["Fen Warden", "Three legs, one idea. Guards what the reeds are growing on."], "rimewalker": ["Rimewalker", "Tall, silent, slow until it isn't. Cold comes off it like breath."], "unstrung": ["The Unstrung", "The last instruction still running."]}
func open() -> void:
	var o := frame("Codex", Vector2(1420, 820)); var i := 0
	for t in ["Items", "Production", "Logs", "Markers", "Creatures", "Countries"]: var n := i; var b := UI.Btn.new(t, 19, func(): tab = n; _all()); tools.add_child(b); tabs.append(b); i += 1
	v = UI.v(12); o.add_child(UI.fill(v)); _all()
func _all() -> void:
	for i in tabs.size(): tabs[i].on = i == tab
	live = []; UI.clear(v); [_items, _prod, _logs, _graves, _beasts, _lands][tab].call(); beat()
func _items() -> void:
	var h := UI.hb(26); v.add_child(UI.fill(h)); var f := UI.flow(4); h.add_child(UI.scroll(f, Vector2(560, 0))); var d := UI.v(12); h.add_child(UI.grow(UI.scroll(d)))
	for i in DB.items: if G.seen.has("i:" + i) or G.opts.get("all", false) or DB.recipes.keys().any(func(r): return G.recipe_known(r) and DB.recipes[r].out[0][0] == i): var s := UI.Slot.new(62, i); s.sel = i == item; s.click.connect(func(_b, _s): item = i; _all()); f.add_child(s)
	var it = DB.items[item]; d.add_child(UI.hb(20, [UI.icon(item, 130), UI.v(5, [UI.lbl(it.name, 31, UI.BONE, "head"), UI.para(it.desc, 23, UI.MUTE, 460, "lore"), UI.lbl("Offertory value %d" % int(it.sink), 17, UI.DIM)])]))
	for q in [["Made by", "out"], ["Used in", "inp"]]:
		d.add_child(section(q[0])); var n := 0
		for r in DB.recipes:
			var rc = DB.recipes[r]; if not rc[q[1]].any(func(c): return c[0] == item) or not G.recipe_known(r): continue
			n += 1; var row := PaneMachine.recipe_row(rc, 46); for sl in row.find_children("*", "Control", true, false): if sl is UI.Slot: sl.click.connect(func(_b, _s): item = sl.id; _all.call_deferred())
			d.add_child(UI.v(3, [UI.lbl("%s, %s" % [rc.name, DB.builds.get(rc.machine, {"name": "by hand"}).name], 18, UI.MUTE), row]))
		if n == 0: d.add_child(UI.lbl("Dug out of the ground, or not learned yet" if q[1] == "out" else "Nothing you know of yet", 18, UI.DIM))
func _prod() -> void:
	var t := UI.lbl("", 22, UI.BONE, "bold"); v.add_child(t); var g := UI.v(4); v.add_child(UI.fill(UI.scroll(g)))
	live.append(func():
		var pw := G.fac.sim.power(); var s := 0.0; var c := 0.0; for q in pw: s += q[1]; c += q[2]
		var pl: Vector3 = G.fac.sim.pulse(); t.text = "Using %s of %s MW.  %d of %d machines working.  Cadence %d%%" % [UI.num(s), UI.num(c), int(pl.x), int(pl.y), int(pl.z * 100)]
		var rs := G.fac.sim.rates(); rs.sort_custom(func(a, b): return a[1] + a[2] > b[1] + b[2]); UI.clear(g); g.add_child(_pr("", "Item", "Made a minute", "Used a minute", "Balance", UI.MUTE)); for r in rs: if r[1] + r[2] > 0.05: var bal: float = r[1] - r[2]; g.add_child(_pr(r[0], DB.item_name(r[0]), UI.num(r[1]), UI.num(r[2]), ("+" if bal >= 0 else "-") + UI.num(absf(bal)), UI.TEAL if bal >= -0.05 else UI.RED)))
func _pr(ic: String, a: String, b: String, c: String, d: String, col: Color) -> Control:
	var h := UI.hb(16, [UI.icon(ic, 34) if ic != "" else UI.gap(34, 24)]); var i := 0
	for s in [a, b, c, d]: var l := UI.lbl(s, 19, UI.BONE if i < 3 and ic != "" else col, "body" if i == 0 or ic == "" else "mono"); l.custom_minimum_size.x = 340 if i == 0 else 190; h.add_child(l); i += 1
	return h
func _logs() -> void:
	var h := UI.hb(26); v.add_child(UI.fill(h)); var l := UI.v(2); h.add_child(UI.scroll(l, Vector2(390, 0))); var d := UI.v(14); h.add_child(UI.grow(UI.scroll(d))); var n := 0
	for k in G.story.S.logs:
		var q = G.story.S.logs[k]; var got: bool = G.seen.has("log:" + k); if got: n += 1
		var b := UI.Btn.new(q.title if got else "Not found yet", 19, func(): UI.clear(d); d.add_child(UI.lbl(q.title, 30, UI.BONE, "head")); for x in q.l: d.add_child(UI.para(G.story.S.lines[x].text, 26, UI.BONE.darkened(0.1), 780, "lore")); d.add_child(UI.Btn.new("Listen again", 19, func(): G.ui.close_all(); G.story.log_play(k)))); b.al = 0; b.quiet = true; b.off = not got; l.add_child(b)
	d.add_child(UI.lbl("%d of %d found" % [n, G.story.S.logs.size()], 22, UI.MUTE))
func _graves() -> void:
	var f := UI.grid(2, 8); v.add_child(UI.fill(UI.scroll(f)))
	for n in range(1, 41): var got: bool = G.seen.has("grave:%d" % n); var l := UI.hb(14, [UI.lbl("%02d" % n, 22, UI.AMBER if got else UI.DIM, "mono"), UI.para(G.story.S.graves[str(n)] if got else "Not found", 21, UI.BONE if got else UI.DIM, 580, "lore" if got else "body")]); f.add_child(l)
func _beasts() -> void:
	var f := UI.grid(2, 18); v.add_child(UI.fill(UI.scroll(f)))
	for c in CR: var got: bool = G.seen.has("c:" + c) or G.flags.has("said:met:" + c); f.add_child(UI.hb(16, [UI.icon("c_" + c if got else "", 110), UI.v(4, [UI.lbl(CR[c][0] if got else "Unmet", 25, UI.BONE if got else UI.DIM, "bold"), UI.para(CR[c][1] if got else "Something you have not seen yet.", 21, UI.MUTE if got else UI.DIM, 500, "lore")])]))
func _lands() -> void:
	var f := UI.grid(2, 22); v.add_child(UI.fill(UI.scroll(f))); var T := ["Where you fell. Copper reeds that turn to listen, soft hills, iron and copper near the surface.", "Basalt columns the wind plays. Coal under them, and quartz where it cools slowly.", "A mineral that grows in steps, every colour at once. Good for lenses.", "Everything glows and nothing is safe to breathe. Oil seeps up through it.", "Silica trees, a hair's width taller every year. Bauxite and limestone below.", "Thin ground over fire. Sulfur, titanium sands, and vents worth harnessing.", "One organism, mostly asleep. Mycel, murmur and stillwater.", "Cold enough to carry a whisper for miles. Rare earths, nitrogen, thorium.", "A crater with a wall around it and gates in the wall."]
	for i in 9: var got: bool = G.flags.has("biome%d" % i); f.add_child(UI.v(4, [UI.lbl(DB.BIOMES[i] if got else "Unvisited", 26, UI.BONE if got else UI.DIM, "head"), UI.para(T[i] if got else "Somewhere past what you know.", 21, UI.MUTE if got else UI.DIM, 620, "lore")]))
