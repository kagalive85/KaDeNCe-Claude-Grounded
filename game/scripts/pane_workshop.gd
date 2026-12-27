class_name PaneWorkshop extends Pane
var v: HFlowContainer
func open() -> void: var o := frame("Workshop", Vector2(1240, 780)); v = UI.flow(14); o.add_child(UI.fill(UI.scroll(v))); _all()
func _all() -> void:
	UI.clear(v)
	for e in DB.c.equipment:
		var d = DB.c.equipment[e]; var kn: bool = G.has("e:" + e) or G.opts.get("all", false); var own: bool = G.owned.has(e); var st := StyleBoxFlat.new(); st.bg_color = Color(UI.BONE, 0.05 if kn else 0.02); st.set_content_margin_all(16); var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", st); pc.custom_minimum_size = Vector2(382, 236); var g := UI.v(8); pc.add_child(g); v.add_child(pc)
		if not kn: g.add_child(UI.lbl("Not learned yet", 20, UI.DIM)); g.add_child(UI.para("Milestones and studies teach the Workshop new things.", 17, UI.DIM, 340)); continue
		g.add_child(UI.hb(14, [UI.icon("e_" + e, 88), UI.v(3, [UI.lbl(d.name, 23, UI.BONE, "bold"), UI.para(d.desc, 19, UI.MUTE, 240, "lore")])]))
		if own: var w: bool = G.equip.get(d.slot, "") == e; var b := UI.Btn.new("Worn" if w else ("Yours" if d.slot == "tool" else "Wear it"), 19, _wear.bind(d.slot, e)); b.on = w; g.add_child(b)
		else:
			g.add_child(Cost.new(d.cost, 54)); var b := UI.Btn.new("Make it", 20, func():
				if G.pay(d.cost):
					G.owned[e] = true; G.equip[d.slot] = e
					if d.slot == "weapon": G.player.weapon = e
					G.audio.ui("unlock"); G.toast.emit(d.name + " ready", "e_" + e, "note"); _all()
				else: G.ui.warn("You are missing something"))
			b.off = not G.can_pay(d.cost); g.add_child(b)
func _wear(slot: String, e: String) -> void:
	if slot != "tool": G.equip[slot] = e
	if slot == "weapon": G.player.weapon = e
	_all()
