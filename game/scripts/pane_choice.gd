class_name PaneChoice extends Pane
func open() -> void:
	var o := frame("How it ends", Vector2(1420, 640)); var h := UI.hb(22); o.add_child(UI.fill(h)); var ms: int = G.story.masts()
	var met: bool = G.phase == 4 and G.phase_ready()
	_card(h, "Metronome", "Hang the last part. Everything in the ground goes into starting it, and it keeps perfect time for whoever is listening.", "The last phase of the Plumb, fully loaded" if not met else "Loaded and waiting", met, func(): G.finish_phase())
	_card(h, "Da Capo", "Play them out. One bar at a time, from the top, with a whole factory for an orchestra. It will take the rest of your lives.", "A powered Listening Mast in each of the eight countries. You have %d." % ms, ms >= 8 and G.phase >= 3 and G.flags.has("log:L23"), func(): G.story.finish("dacapo"))
	_card(h, "Fermata", "Put the warning back up, turn off the lights, and stay to keep them company.", "Having heard the Archivist", G.phase >= 3 and G.flags.has("log:L23"), func(): G.story.finish("fermata"))
func _card(h: Control, t: String, d: String, need: String, ok: bool, cb: Callable) -> void:
	var st := StyleBoxFlat.new(); st.bg_color = Color(UI.BONE, 0.05); st.set_content_margin_all(26); var pc := PanelContainer.new(); pc.add_theme_stylebox_override("panel", st); UI.grow(pc); var g := UI.v(16); pc.add_child(g); h.add_child(pc); g.add_child(UI.lbl(t, 38, UI.BONE, "head")); g.add_child(UI.para(d, 25, UI.BONE.darkened(0.12), 380, "lore")); g.add_child(UI.fill(UI.gap())); g.add_child(UI.para(need, 18, UI.TEAL if ok else UI.MUTE, 380)); var b := UI.Btn.new("Choose this", 23, func(): G.ui.close_all(); G.save("before_ending"); cb.call()); b.off = not ok; b.custom_minimum_size.y = 58; g.add_child(b)
