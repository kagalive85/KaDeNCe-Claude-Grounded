class_name PaneTrain extends Pane
var id := 0
var v: VBoxContainer
func _init(i := 0) -> void: super(); id = i
func t() -> Dictionary:
	for q in G.fac.sim.trains(): if q.id == id: return q
	return {}
func open() -> void: v = frame("Timetable", Vector2(1000, 700)); _all()
func _put(name_: String, s: Array, auto: bool) -> void: G.fac.sim.train_set(id, name_, PackedInt32Array(s), auto); _all()
func _all() -> void:
	UI.clear(v); live = []; var q := t(); if q.is_empty(): return
	var sc: Array = Array(q.sched); var e := LineEdit.new(); e.text = q.name; e.custom_minimum_size = Vector2(320, 42); PaneMenu.style_edit(e); e.text_submitted.connect(func(s): _put(s, sc, q.auto)); var st := UI.lbl("", 20, UI.MUTE); live.append(func(): var z := t(); if z.is_empty(): return; st.text = "No route to the next stop" if z.lost else ("Waiting at the platform" if z.wait > 0.0 else "%d km/h" % int(absf(z.v) * 3.6)))
	var au := UI.Btn.new("Running itself" if q.auto else "Stopped", 20, func(): _put(q.name, sc, not q.auto)); au.on = q.auto; v.add_child(UI.hb(14, [e, au, UI.Btn.new("Ride", 20, func(): G.main.ride_train(id)), st]))
	var h := UI.hb(30); v.add_child(UI.fill(h)); var a := UI.v(5); UI.grow(a); h.add_child(a); a.add_child(section("Stops, in order")); var stn := {}
	for s in G.fac.sim.stations(): stn[int(s[0])] = s[1]
	for i in sc.size(): a.add_child(UI.hb(8, [UI.lbl(str(i + 1), 18, UI.AMBER if int(q.cur) == i else UI.DIM, "mono"), UI.grow(UI.lbl(stn.get(int(sc[i]), "Gone"), 21)), UI.Btn.new("Remove", 16, func(): sc.remove_at(i); _put(q.name, sc, q.auto))]))
	if sc.is_empty(): a.add_child(UI.lbl("None yet. Add stations from the right.", 18, UI.DIM))
	var c := UI.v(5); UI.grow(c); h.add_child(c); c.add_child(section("Stations")); for s in stn: var x := UI.Btn.new(stn[s], 20, func(): sc.append(s); _put(q.name, sc, q.auto)); x.al = 0; c.add_child(x)
	v.add_child(section("Cars")); var f := UI.flow(10); v.add_child(f)
	for car in q.cars: f.add_child(UI.lbl(("Tank car" if car[0] else "Freight car"), 18, UI.MUTE))
	v.add_child(UI.Btn.new("Scrap this train", 17, func(): G.fac.sim.remove_train(id); G.refund(Builder.VIRT.engine.cost); G.ui.close_all()))
