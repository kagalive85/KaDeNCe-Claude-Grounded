class_name Builder extends Node3D
## Holograms, snapping, belts and pipes, wires, dismantling.
const VIRT := {
	"wire": {"name": "Power Line", "cat": "power", "kind": "wire", "size": [0, 0, 0], "power": 0, "param": 0, "ports": [], "cost": [["cable", 1]], "desc": "Click one thing, then another. Now they are related."},
	"engine": {"name": "Locomotive", "cat": "transport", "kind": "train", "size": [4, 18, 6], "power": 0, "param": 0, "ports": [], "cost": [["heavy_frame", 5], ["motor", 10], ["computer", 5], ["steel_pipe", 50]], "desc": "Place on a rail. Press Use to drive it or write its timetable."},
	"boxcar": {"name": "Freight Car", "cat": "transport", "kind": "train", "size": [4, 18, 6], "power": 0, "param": 0, "ports": [], "cost": [["heavy_frame", 2], ["steel_pipe", 20], ["steel_beam", 20]], "desc": "Couples to a locomotive. Thirty-two stacks."},
	"tankcar": {"name": "Tank Car", "cat": "transport", "kind": "train", "size": [4, 18, 6], "power": 0, "param": 0, "ports": [], "cost": [["heavy_frame", 2], ["steel_pipe", 20], ["copper_sheet", 40]], "desc": "Couples to a locomotive. 1600 cubic metres."}}
const PATHS := ["belt", "pipe", "rail", "slip", "lift"]
const SOFT := ["floor", "ramp", "stairs", "wall", "roof", "pillar", "beam", "catwalk", "railing", "ladder", "light", "sign", "relay", "pjunction", "belt", "lift", "pipe", "slip", "rail"]
var sel := ""
var mode := ""           # "", "place", "dismantle"
var yaw_off := 0.0
var h_off := 0.0
var ghost: Node3D
var gmesh := {}          # building -> MeshInstance3D pool
var good: ShaderMaterial
var bad: ShaderMaterial
var kill: ShaderMaterial
var arrows: Node3D
var start := {}
var cur := {}
var marked := {}
var hold := 0.0
var last := 0
var copy_recipe := ""
var hint := ""
var why := ""
var _path_mi: MeshInstance3D
var _path_key := ""
var zoop := {}
var target := 0          # building under the crosshair

func _ready() -> void:
	good = DB.sm("holo", {"col": Color(0.25, 0.95, 0.85)}); bad = DB.sm("holo", {"col": Color(1.0, 0.18, 0.10)}); kill = DB.sm("holo", {"col": Color(1.0, 0.22, 0.05, 1.0)})
	ghost = Node3D.new(); ghost.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(ghost)
	_path_mi = MeshInstance3D.new(); _path_mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; _path_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_path_mi)
	arrows = Node3D.new(); arrows.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(arrows)
func def(b: String) -> Dictionary: return VIRT[b] if VIRT.has(b) else DB.builds[b]
func allowed(b: String) -> bool: return G.has("b:" + b) or G.opts.get("all", false) or (b == "wire" and G.has("b:pole1")) or (b in ["engine", "boxcar", "tankcar"] and G.has("e:locomotive"))

func pick_build(b: String) -> void:
	cancel()
	if b == "" or not allowed(b): return
	sel = b; mode = "place"; G.audio.ui("select"); h_off = 0.0
	if def(b).kind not in PATHS and not VIRT.has(b): _ghost(b)
func cancel() -> void:
	sel = ""; mode = ""; start = {}; cur = {}; copy_recipe = ""; zoop = {}; _clear_ghost(); _mark_none(); hint = ""; why = ""
func _clear_ghost() -> void:
	for c in ghost.get_children(): c.queue_free()
	ghost.visible = false; _path_mi.mesh = null; _path_key = ""; _arrows([])
func _ghost(b: String, n := 1) -> void:
	while ghost.get_child_count() > n: var c := ghost.get_child(ghost.get_child_count() - 1); ghost.remove_child(c); c.queue_free()
	while ghost.get_child_count() < n: var m := MeshInstance3D.new(); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ghost.add_child(m)
	for m in ghost.get_children(): m.mesh = G.fac.mesh_of(b)
func toggle_dismantle() -> void:
	var on := mode != "dismantle"; cancel()
	if on: mode = "dismantle"; G.audio.ui("select")

func ray(l := 48.0, mask := 3) -> Dictionary:
	var c: Camera3D = get_viewport().get_camera_3d()
	var o := c.global_position; var d := -c.global_basis.z
	if G.player.over: var mp := get_viewport().get_mouse_position(); o = c.project_ray_origin(mp); d = c.project_ray_normal(mp); l = 900.0
	var q := PhysicsRayQueryParameters3D.create(o, o + d * l, mask, [G.player.get_rid()]); var h := get_world_3d().direct_space_state.intersect_ray(q); h["o"] = o; h["d"] = d
	if h.has("collider"): h["fid"] = int(h.collider.get_meta("fid", 0)); h["train"] = int(h.collider.get_meta("train", 0)) if h.collider.has_meta("train") else 0
	return h

func _process(dt: float) -> void:
	if G.main == null or not G.main.playing: return
	if mode == "": return
	if G.ui.blocking(): return
	if mode == "dismantle": _dismantle(dt)
	else: _place(dt)

func wheel(s: int, fine: bool) -> void:
	if mode != "place": return
	var k: String = def(sel).kind
	if k in ["belt", "pipe", "slip"]: h_off = clampf(h_off + s * 1.0, 0.0, 40.0)
	elif k in ["floor", "ramp", "stairs", "wall", "roof", "pillar", "beam", "catwalk", "railing", "ladder", "lift"]: yaw_off += s * PI / 2.0
	else: yaw_off += s * deg_to_rad(5.0 if fine else 15.0)
	G.audio.ui("tick")
func rotate90() -> void: yaw_off += PI / 2.0; G.audio.ui("tick")

# ---------------------------------------------------------------- placing
func _place(dt: float) -> void:
	var d := def(sel); var k: String = d.kind; var r := ray({"rail": 130.0, "slip": 90.0, "pole": 70.0, "pump": 70.0}.get(k, 48.0)); why = ""; cur = {}
	hint = ""
	if k == "wire" or (k == "pole" and _wire_aim(r)): _wire(r); return
	if k == "train": _train(r); return
	if k in PATHS: _path(k, r); return
	var t := _solve(r)
	var n := 1
	if not zoop.is_empty() and t.ok and Input.is_action_pressed("fire"): t = _zoop(t); n = t.list.size()
	if t.is_empty() or not t.has("pos"): ghost.visible = false; _arrows([]); return
	_ghost(sel, n); ghost.visible = true
	var cost_ok := G.can_pay(d.cost, n)
	if not cost_ok: t.ok = false; why = "Not enough " + _missing(d.cost, n)
	var m := good if t.ok else bad
	var list: Array = t.get("list", [t.pos])
	for i in n: var g: MeshInstance3D = ghost.get_child(i); g.material_override = m; g.position = list[i]; g.rotation = Vector3(0, t.yaw, 0)
	_port_arrows(t.pos, t.yaw)
	cur = t
	if start.has("wire") and k == "pole": _wire_preview(start.wire, t.pos + G.fac.top_of(sel) if t.ok else t.pos)
	if Input.is_action_just_pressed("fire"):
		if k in ["floor", "wall", "roof", "pillar", "catwalk", "railing", "beam"]: zoop = {"pos": t.pos, "yaw": t.yaw} if t.ok else {}
		if not t.ok: G.audio.ui("deny"); G.ui.warn(why)
		elif zoop.is_empty(): commit(t)
	elif Input.is_action_just_released("fire") and not zoop.is_empty():
		zoop = {}
		if t.ok: for p in list: commit({"ok": true, "pos": p, "yaw": t.yaw}, p != list[0])
	if not Input.is_action_pressed("fire"): zoop = {}
func _missing(cost: Array, n: int) -> String:
	for c in cost: if G.have(c[0]) < int(c[1]) * n: return "%s (%d of %d)" % [DB.item_name(c[0]), G.have(c[0]), int(c[1]) * n]
	return ""
func _zoop(t: Dictionary) -> Dictionary:
	var b := Basis(Vector3.UP, zoop.yaw); var v: Vector3 = b.inverse() * (t.pos - zoop.pos); var sz = def(sel).size; var k: String = def(sel).kind
	var step := Vector3(float(sz[0]), 0, 0); var n := absf(v.x) / float(sz[0]); var ax := signf(v.x)
	if k in ["wall", "pillar"] and absf(v.y) > absf(v.x): step = Vector3(0, 4, 0); n = absf(v.y) / 4.0; ax = signf(v.y)
	elif k not in ["wall", "railing"] and absf(v.z) / float(sz[1]) > n: step = Vector3(0, 0, float(sz[1])); n = absf(v.z) / float(sz[1]); ax = signf(v.z)
	var l := []
	for i in mini(int(round(n)) + 1, 10): l.append(zoop.pos + b * (step * ax * i))
	return {"ok": true, "pos": zoop.pos, "yaw": zoop.yaw, "list": l}
func _snap_yaw(y: float, base: float, st: float) -> float: return base + snappedf(wrapf(y - base, -PI, PI), st)
func _solve(r: Dictionary) -> Dictionary:
	var d := def(sel); var k: String = d.kind; var fac := G.fac; var cam_yaw: float = G.player.look_yaw()
	if k == "pump": return _pump(r)
	if not r.has("position"): return {"ok": false}
	var p: Vector3 = r.position; var y := cam_yaw + PI + yaw_off
	if k in ["miner", "well", "geo"]: return _on_node(p, k, y)
	var fid: int = r.get("fid", 0); var o = fac.nodes.get(fid)
	if k in ["splitter", "smart", "merger", "pjunction"] and o and o.has("pts") and fac.kind(o.b) == ("pipe" if k == "pjunction" else "belt"): return _on_path(fid, p)
	if o and not o.has("pts") and fac.kind(o.b) in ["floor", "ramp", "stairs", "wall", "roof", "pillar", "beam", "catwalk"]:
		if k in ["floor", "ramp", "stairs", "wall", "roof", "pillar", "beam", "catwalk", "railing", "ladder"]: return _structure(k, o, r)
		var b := Basis(Vector3.UP, o.root.rotation.y); var l: Vector3 = b.inverse() * (p - o.root.position); var fine := Input.is_action_pressed("snap"); var g := 0.25 if fine else 1.0
		if r.normal.y < 0.7: return {"ok": false, "pos": p, "yaw": y}
		var yy := _snap_yaw(y, o.root.rotation.y, PI / 12.0 if fine else PI / 2.0); var odd := int(d.size[0]) % 2 == 1
		l.x = snappedf(l.x, g); l.z = snappedf(l.z, g)
		var pos: Vector3 = o.root.position + b * l; pos.y = p.y
		return _check(pos, yy, true)
	var g2 := p; var yy2 := snappedf(y, PI / 12.0) if not Input.is_action_pressed("snap") else y
	if fac.nodes.has(last) and not fac.nodes[last].has("pts") and fac.nodes[last].root.position.distance_to(p) < 45.0 and not Input.is_action_pressed("snap") and k not in ["light", "pole", "relay"]:
		var q = fac.nodes[last]; var b := Basis(Vector3.UP, q.root.rotation.y); var l: Vector3 = b.inverse() * (p - q.root.position); yy2 = _snap_yaw(y, q.root.rotation.y, PI / 12.0); l.x = snappedf(l.x, 1.0); l.z = snappedf(l.z, 1.0); g2 = q.root.position + b * l
	return _check(Vector3(g2.x, p.y, g2.z), yy2, r.normal.y > 0.6 and fid > 0)
func _check(pos: Vector3, y: float, flat: bool) -> Dictionary:
	var d := def(sel); var k: String = d.kind; var t := {"ok": true, "pos": pos, "yaw": y}
	var sx: float = d.size[0] * 0.5; var sz: float = d.size[1] * 0.5
	if not flat:
		var b := Basis(Vector3.UP, y); var lo := 1e9; var hi := -1e9
		for q in [Vector3.ZERO, Vector3(-sx, 0, -sz), Vector3(sx, 0, -sz), Vector3(-sx, 0, sz), Vector3(sx, 0, sz)]: var w = pos + b * (q * 0.85); var h := G.world.h(w.x, w.z); lo = minf(lo, h); hi = maxf(hi, h)
		if sx > 1.2: pos.y = lerpf(lo, hi, 0.9); t.pos = pos
		if hi - lo > 2.0 + sx * 0.3 and sx > 1.2: t.ok = false; why = "Too steep. Lay a floor first"
		if G.world.water_level(pos.x, pos.z) > pos.y + 0.6: t.ok = false; why = "Under water"
	if k == "hub" and G.fac.hub_id() > 0: t.ok = false; why = "One hub is plenty"
	if k == "plumb" and G.fac.of("plumb").size() > 0: t.ok = false; why = "There is only one Plumb"
	if k not in SOFT or k == "pole":
		if _blocked(pos, y, Vector3(maxf(sx * 2.0 - 0.3, 0.5), maxf(d.size[2] - 0.8, 0.6), maxf(sz * 2.0 - 0.3, 0.5))): t.ok = false; why = "Something is in the way"
	elif _dupe(pos): t.ok = false; why = "Already there"
	return t
func _dupe(pos: Vector3) -> bool:
	for id in G.fac.nodes: var n = G.fac.nodes[id]; if n.b == sel and not n.has("pts") and n.root.position.distance_squared_to(pos) < 0.09: return true
	return false
func _blocked(pos: Vector3, y: float, s: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new(); var b := BoxShape3D.new(); b.size = s; q.shape = b; q.transform = Transform3D(Basis(Vector3.UP, y), pos + Vector3(0, s.y * 0.5 + 0.5, 0)); q.collision_mask = 2
	for h in get_world_3d().direct_space_state.intersect_shape(q, 24):
		var id := int(h.collider.get_meta("fid", 0)); if id > 0 and G.fac.nodes.has(id) and (G.fac.kind(G.fac.nodes[id].b) not in SOFT): return true
	return false
func _on_node(p: Vector3, k: String, y: float) -> Dictionary:
	var best := -1; var bd := 18.0; var i := 0
	for n in DB.layout.nodes:
		var dd := Vector2(n.x - p.x, n.z - p.z).length()
		if dd <= bd: bd = dd; best = i
		i += 1
	var res: String = DB.layout.nodes[best].res if best >= 0 else ""; var want: String = DB.c.nodes.get(res, "")
	var need := {"bore1": "miner", "bore2": "miner", "bore3": "miner"}.get(sel, sel)
	if best < 0 or want != need: why = "Needs %s" % {"miner": "an ore deposit", "derrick": "a crude seep", "siphon": "a gas vent", "vent": "a geyser"}.get(need, "a deposit"); return _check(p, y, false).merged({"ok": false}, true)
	var n = DB.layout.nodes[best]; var up := G.fac.used_nodes.has(best)
	var yy := snappedf(y, PI / 12.0); var off := Basis(Vector3.UP, yy) * (Vector3(0, 0, -2.4) if need == "miner" else Vector3.ZERO)
	var pos := Vector3(n.x, G.world.h(n.x, n.z), n.z) + off; pos.y = maxf(G.world.h(pos.x, pos.z), G.world.h(n.x, n.z))
	if up:
		var id: int = G.fac.used_nodes[best]
		if G.fac.nodes.has(id) and G.fac.nodes[id].b != sel and G.fac.kind(G.fac.nodes[id].b) == "miner": hint = "Upgrade"; return {"ok": true, "pos": G.fac.nodes[id].root.position, "yaw": G.fac.nodes[id].yaw, "upgrade": id}
		why = "Deposit already in use"
	return {"ok": not up, "pos": pos, "yaw": yy, "node": best}
func _pump(r: Dictionary) -> Dictionary:
	var o: Vector3 = r.o; var dv: Vector3 = r.d; var p := o + dv * 30.0
	for i in 60: p = o + dv * (i + 1.0); var w := G.world.water_level(p.x, p.z); if p.y < w and G.world.h(p.x, p.z) < w: break
	var lv := G.world.water_level(p.x, p.z); var kind := G.world.liquid_at(p.x, p.z); var ok := kind in ["water", "stillwater"] and lv - G.world.h(p.x, p.z) > 1.0
	if not ok: why = "Needs open water"
	var y := snappedf(G.player.look_yaw() + yaw_off, PI / 12.0); var t := {"ok": ok, "pos": Vector3(p.x, lv - 0.2, p.z), "yaw": y}
	if ok and _blocked(t.pos, y, Vector3(9.4, 6, 9.4)): t.ok = false; why = "Something is in the way"
	return t
func _structure(k: String, o: Dictionary, r: Dictionary) -> Dictionary:
	var od := def(o.b); var ok_: String = od.kind; var oy: float = o.root.rotation.y; var b := Basis(Vector3.UP, oy); var l: Vector3 = b.inverse() * (r.position - o.root.position); var nl: Vector3 = b.inverse() * r.normal; var d := def(sel); var h: float = d.size[2]; var oh: float = od.size[2]
	var face: float = _snap_yaw(G.player.look_yaw() + yaw_off, oy, PI / 2.0) - oy; var q := Vector3.ZERO; var yl := face; var side := absf(nl.y) < 0.5
	if ok_ in ["floor", "ramp", "stairs", "roof"]:
		var ax := Vector3(signf(l.x), 0, 0) if absf(l.x) > absf(l.z) else Vector3(0, 0, signf(l.z)); var near_edge := maxf(absf(l.x), absf(l.z)) > 2.6
		var top := oh if ok_ == "floor" else (0.8 if ok_ == "roof" else (oh if ax.z < 0 else 0.0))
		match k:
			"floor", "roof": q = ax * 8.0 + Vector3(0, top - (h if k == "floor" else 0.8), 0) if side or near_edge else Vector3(0, top, 0)
			"ramp", "stairs":
				if near_edge or side: q = ax * 8.0 + Vector3(0, top, 0); yl = atan2(-ax.x, -ax.z) + yaw_off; var rel := wrapf(yl - atan2(-ax.x, -ax.z), -PI, PI); if absf(rel) > 2.0: q.y = top - h
				else: q = Vector3(0, top, 0)
			"wall", "railing":
				q = ax * 4.0 + Vector3(0, top, 0); yl = atan2(ax.x, ax.z)
			"pillar", "beam": q = Vector3(snappedf(l.x, 2.0), top if nl.y > -0.5 else -h, snappedf(l.z, 2.0))
			"catwalk": q = Vector3(clampf(snappedf(l.x, 4.0), -4, 4), top, 0) if not near_edge else (ax * 8.0 if absf(ax.z) > 0.0 else ax * 6.0) + Vector3(0, top - 0.2, 0)
			"ladder": q = Vector3(clampf(snappedf(l.x, 1.0), -4, 4) if absf(nl.z) > 0.5 else signf(l.x) * 4.0, top - 4.0, clampf(snappedf(l.z, 1.0), -4, 4) if absf(nl.x) > 0.5 else signf(l.z) * 4.0); yl = atan2(nl.x, nl.z) + PI if side else face
	elif ok_ == "wall":
		var s := signf(nl.z) if absf(nl.z) > 0.3 else signf(l.z + 0.001)
		match k:
			"wall", "railing": q = Vector3(0, 4, 0) if l.y > 2.0 or absf(l.x) < 2.8 else Vector3(signf(l.x) * 8.0, 0, 0); yl = 0.0
			"floor", "roof": q = Vector3(0, 4.0 if l.y > 1.5 else 0.0, s * 4.0); if k == "floor": q.y -= h if l.y > 1.5 and h < 2.0 and false else 0.0
			"ladder": q = Vector3(snappedf(l.x, 1.0), 0, s * 0.25); yl = 0.0 if s < 0 else PI
			_: q = Vector3(snappedf(l.x, 2.0), 4.0, 0)
	elif ok_ == "pillar":
		q = Vector3(0, 4, 0)
	elif ok_ in ["beam", "catwalk"]:
		if k in ["beam", "catwalk"]: q = Vector3(0, 0, signf(l.z) * 8.0) if absf(l.z) > 2.0 else Vector3(0, oh, 0); yl = 0.0 if absf(sin(yaw_off)) < 0.5 else PI / 2.0
		else: q = Vector3(0, oh, 0)
	var t := {"ok": true, "pos": o.root.position + b * q, "yaw": wrapf(oy + yl, -PI, PI)}
	if _dupe(t.pos): t.ok = false; why = "Already there"
	return t
func _on_path(id: int, p: Vector3) -> Dictionary:
	var n = G.fac.nodes[id]; var pts: PackedVector3Array = n.pts; var best := 0.0; var bd := 1e9; var s := 0.0; var L := 0.0
	for i in range(1, pts.size()): L += pts[i].distance_to(pts[i - 1])
	var at := Vector3.ZERO; var dir := Vector3.FORWARD
	for i in range(1, pts.size()):
		var a := pts[i - 1]; var b := pts[i]; var c := Geometry3D.get_closest_point_to_segment(p, a, b); var dd := c.distance_to(p)
		if dd < bd: bd = dd; best = s + a.distance_to(c); at = c; dir = (b - a).normalized()
		s += a.distance_to(b)
	var hw: float = def(sel).size[1] * 0.5 + 0.3; var ok := best > hw and best < L - hw and absf(dir.y) < 0.25
	if not ok: why = "Needs a straight, level stretch"
	return {"ok": ok, "pos": at - Vector3.UP, "yaw": atan2(-dir.x, -dir.z), "split": id, "s": best}
func commit(t: Dictionary, quiet := false) -> int:
	var d := def(sel); var fac := G.fac
	if not G.pay(d.cost): G.audio.ui("deny"); return 0
	if t.has("upgrade"): G.refund(def(fac.nodes[t.upgrade].b).cost); fac.upgrade(t.upgrade, sel); fx(t.upgrade); return t.upgrade
	var id := 0
	if t.has("split"):
		var n = fac.nodes[t.split]; var pb: String = n.b; var a := PackedVector3Array(); var b := PackedVector3Array(); var s := 0.0; var pts: PackedVector3Array = n.pts; var hw: float = d.size[1] * 0.5
		var src := 0; var sp := 0; var dst := 0; var dp := 0
		for e in fac.sim.all(): if e.id == t.split: src = e.src; dst = e.dst
		for q in [src, dst]:
			if q > 0 and fac.nodes.has(q) and not fac.nodes[q].has("pts"):
				for i in def(fac.nodes[q].b).ports.size():
					if fac.sim.port_used(q, i) != t.split: continue
					if def(fac.nodes[q].b).ports[i].d == "in" or (q == dst and q != src): dp = i
					else: sp = i
		for i in pts.size():
			if i > 0: s += pts[i].distance_to(pts[i - 1])
			if s < t.s - hw - 0.05: a.append(pts[i])
			elif s > t.s + hw + 0.05: b.append(pts[i])
		var dir := Basis(Vector3.UP, t.yaw) * Vector3.FORWARD; a.append(t.pos + Vector3.UP - dir * hw); b.insert(0, t.pos + Vector3.UP + dir * hw)
		for c in fac.sim.contents(t.split): G.give_or_drop(c[0], int(c[1]))
		fac.sim.remove(t.split); n.root.queue_free(); fac.nodes.erase(t.split)
		id = fac.add(sel, t.pos, t.yaw); var pin := 0; var pout := 1; var i2 := 0
		for q in d.ports:
			if q.n[2] > 0.5: pin = i2
			elif q.n[2] < -0.5: pout = i2
			i2 += 1
		if a.size() > 1: fac.add_path(pb, src, sp, id, pin, a)
		if b.size() > 1: fac.add_path(pb, id, pout, dst, dp, b)
	else:
		id = fac.add(sel, t.pos, t.yaw, t.get("node", -1), "", copy_recipe if d.kind == "machine" else "")
		var rr: float = maxf(d.size[0], d.size[1]) * 0.62
		if t.pos.y - G.world.h(t.pos.x, t.pos.z) < 3.0: G.world.clear_zone(t.pos.x, t.pos.z, rr)
	last = id; G.stats.built += 1; fx(id, quiet)
	if d.kind == "pole" and start.has("wire") and fac.nodes.has(start.wire):
		if fac.can_wire(start.wire) and fac.wire_point(start.wire).distance_to(fac.wire_point(id)) <= fac.wire_range(start.wire, id) and G.pay([["cable", 1]]): fac.wire(start.wire, id)
	if d.kind == "pole": start = {"wire": id} if fac.can_wire(id) else {}
	G.event.emit("built:" + sel)
	if d.kind in ["hub", "plumb"] : cancel()
	return id
func fx(id: int, quiet := false) -> void:
	var n = G.fac.nodes.get(id)
	if n == null: return
	if not quiet: G.audio.at("build", n.root.global_position)
	if not n.has("mi"): return
	var m := MeshInstance3D.new(); m.mesh = n.mi.mesh; m.material_override = good; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.root.add_child(m); m.set_instance_shader_parameter("reveal", 0.0)
	var tw := m.create_tween(); tw.tween_method(func(v): m.set_instance_shader_parameter("reveal", v), 0.0, 1.0, 0.9); tw.tween_callback(m.queue_free)
	if G.player and not quiet: G.player.shake(clampf(DB.builds.get(n.b, {"size": [1, 1, 1]}).size[2] * 0.012, 0.0, 0.3) if n.root.global_position.distance_to(G.player.global_position) < 40.0 else 0.0)

# ---------------------------------------------------------------- paths
func _port_near(kindp: String, r: Dictionary, need_free := true) -> Dictionary:
	if not r.has("position"): return {}
	var best := {}; var bd := 3.2; var fac := G.fac; var fid: int = r.get("fid", 0); var c := get_viewport().get_camera_3d()
	if fid > 0 and fac.nodes.has(fid) and not fac.nodes[fid].has("pts"): bd = 40.0
	var ids := {}
	if fid > 0: ids[fid] = true
	var q := PhysicsShapeQueryParameters3D.new(); var sp := SphereShape3D.new(); sp.radius = 3.0; q.shape = sp; q.transform.origin = r.position; q.collision_mask = 2
	for h in get_world_3d().direct_space_state.intersect_shape(q, 16): ids[int(h.collider.get_meta("fid", 0))] = true
	# and anything the line of sight passes close by, so a port can be picked from the side
	var ro: Vector3 = r.get("o", c.global_position); var rd: Vector3 = r.get("d", -c.global_basis.z); var rl := ro.distance_to(r.position); var s := 3.0; sp.radius = 2.4
	while s < rl:
		q.transform.origin = ro + rd * s; s += 4.0
		for h in get_world_3d().direct_space_state.intersect_shape(q, 8): ids[int(h.collider.get_meta("fid", 0))] = true
	for id in ids:
		if not fac.nodes.has(id) or fac.nodes[id].has("pts"): continue
		for p in fac.ports(id, kindp):
			if need_free and p.used: continue
			if start.has("id") and start.id == id: continue
			var dd: float = p.pos.distance_to(r.position) + (0.0 if id == fid else 0.6); var al: float = (p.pos - ro).dot(rd)
			if al > 1.0 and al < rl + 2.0: var off: float = (ro + rd * al).distance_to(p.pos); if off < 1.3: dd = minf(dd, off * 0.8)
			if dd < bd: bd = dd; best = p
	return best
func _endpoint(k: String, r: Dictionary, from := {}) -> Dictionary:
	var kp := "pipe" if k == "pipe" else "belt"; var fac := G.fac
	if k in ["rail", "slip"]: return _rail_end(k, r, from)
	var p := _port_near(kp, r)
	if not p.is_empty(): return {"id": p.id, "p": p.p, "pos": p.pos, "dir": p.dir, "fixed": true, "flow": 1 if p.out else (-1 if not p.both else 0), "ok": true}
	if not r.has("position"): return {}
	var fid: int = r.get("fid", 0)
	if fid > 0 and fac.nodes.has(fid) and not fac.nodes[fid].has("pts"):
		var kd := fac.kind(fac.nodes[fid].b)
		if (kd == "relay" and kp == "belt") or (kd == "pjunction" and kp == "pipe" and def(fac.nodes[fid].b).ports.is_empty()):
			var e := fac.sim.pole_ends(fid); var pos: Vector3 = fac.nodes[fid].root.position + Vector3.UP; var f: Vector3 = fac.nodes[fid].root.basis * Vector3.FORWARD
			if kp == "pipe": return {"id": fid, "p": 0, "pos": pos, "dir": Vector3.ZERO, "fixed": false, "flow": 0, "ok": true}
			if e.x > 0 and e.y > 0: why = "This pole already carries a belt"; return {"id": fid, "pos": pos, "ok": false, "dir": f}
			return {"id": fid, "p": 0, "pos": pos, "dir": f if e.x > 0 else (-f if e.y > 0 else Vector3.ZERO), "fixed": e.x + e.y > 0, "flow": 1 if e.x > 0 else (-1 if e.y > 0 else 0), "ok": true}
		if kd not in ["floor", "ramp", "stairs", "roof", "catwalk", "beam", "wall", "pillar"]: why = "No free port here"
	var g: Vector3 = r.position
	if fid > 0 and fac.nodes.has(fid) and fac.kind(fac.nodes[fid].b) in ["floor", "roof"]: var o = fac.nodes[fid]; var b := Basis(Vector3.UP, o.root.rotation.y); var l: Vector3 = b.inverse() * (g - o.root.position); l.x = snappedf(l.x, 1.0); l.z = snappedf(l.z, 1.0); var w: Vector3 = o.root.position + b * l; g = Vector3(w.x, g.y, w.z)
	return {"id": 0, "p": 0, "pos": g + Vector3.UP * (1.0 + h_off), "dir": Vector3.ZERO, "fixed": false, "flow": 0, "ok": true, "new": true}
func _hz(v: Vector3) -> Vector3: v.y = 0.0; return v.normalized() if v.length() > 0.001 else Vector3.FORWARD
func _path(k: String, r: Dictionary) -> void:
	ghost.visible = false
	# upgrade in place
	var fid: int = r.get("fid", 0)
	if start.is_empty() and fid > 0 and G.fac.nodes.has(fid) and G.fac.nodes[fid].has("pts") and G.fac.kind(G.fac.nodes[fid].b) == k and k in ["belt", "pipe", "lift"] and G.fac.nodes[fid].b != sel:
		var n = G.fac.nodes[fid]; var u := G.fac.path_units(n.pts); hint = "Change to " + def(sel).name; _show_path(k, n.pts, true)
		if Input.is_action_just_pressed("fire"):
			if G.pay(def(sel).cost, u): G.refund(def(n.b).cost, u); G.fac.upgrade(fid, sel); G.audio.at("build", r.position); G.event.emit("built:" + sel)
			else: G.ui.warn("Not enough " + _missing(def(sel).cost, u)); G.audio.ui("deny")
		return
	if k == "lift" and not start.is_empty(): _lift(r); return
	var e := _endpoint(k, r, start)
	if start.is_empty():
		_path_mi.mesh = null; _path_key = ""
		if e.is_empty(): _arrows([]); return
		_arrows([[e.pos, e.dir if e.dir != Vector3.ZERO else Vector3.UP, e.ok]])
		if h_off > 0.0 and e.has("new"): hint = "Height %d m" % int(h_off)
		if Input.is_action_just_pressed("fire"):
			if e.ok: start = e; G.audio.ui("select")
			else: G.audio.ui("deny"); G.ui.warn(why)
		return
	if e.is_empty(): _path_mi.mesh = null; return
	var a: Vector3 = start.pos; var b: Vector3 = e.pos; var ch := _hz(b - a)
	var na: Vector3 = start.dir if start.dir != Vector3.ZERO else (ch if not e.fixed else _arc(-e.dir, -ch) * -1.0)
	if start.dir == Vector3.ZERO and e.fixed: na = _arc(e.dir, -ch) * -1.0
	var nb: Vector3 = e.dir if e.fixed and e.dir != Vector3.ZERO else -_arc(na, ch)
	var flow: int = start.flow if start.flow != 0 else -e.flow
	if start.flow != 0 and e.flow == start.flow: e.ok = false; why = "Both ends face the same way"
	var L := a.distance_to(b)
	if L < 0.6: _path_mi.mesh = null; _path_key = ""; why = "Too short"; return
	var tight := 1.0 if k != "rail" else 1.15
	var pts := KSim.curve(a, na, b, nb, tight, 0.7 if k != "rail" else 1.6)
	var maxl: float = {"belt": 56.0, "pipe": 56.0, "rail": 110.0, "slip": 80.0}[k]; var len := 0.0; var bend := 0.0
	for i in range(1, pts.size()):
		len += pts[i].distance_to(pts[i - 1])
		if i > 1: var q := (pts[i] - pts[i - 1]); var w := (pts[i - 1] - pts[i - 2]); bend = maxf(bend, _hz(q).angle_to(_hz(w)) / maxf(0.2, q.length()))
	var hz := Vector2(b.x - a.x, b.z - a.z).length()
	if L < 0.6: e.ok = false; why = "Too short"
	elif len > maxl: e.ok = false; why = "Too long (%d of %d m)" % [len, maxl]
	elif k == "belt" and absf(b.y - a.y) > hz * 0.75: e.ok = false; why = "Too steep. Use a lift"
	elif k == "rail" and absf(b.y - a.y) > hz * 0.14: e.ok = false; why = "Too steep for a train"
	elif bend > ({"belt": 1.3, "pipe": 1.6, "rail": 0.09, "slip": 0.7}[k]): e.ok = false; why = "The bend is too tight"
	var u := G.fac.path_units(pts); var cost: Array = []
	for c in def(sel).cost: cost.append([c[0], int(c[1]) * u])
	var pole: String = {"belt": "belt_pole", "pipe": "pipe_pole"}.get(k, "")
	if pole != "": for q in [start, e]: if q.has("new"): cost.append_array(def(pole).cost)
	var tot := {}
	for c in cost: tot[c[0]] = int(tot.get(c[0], 0)) + int(c[1])
	cost = []; for c in tot: cost.append([c, tot[c]])
	if not G.can_pay(cost): e.ok = false; why = "Not enough " + _missing(cost, 1)
	hint = "%.0f m" % len + ("   height %d m" % int(h_off) if h_off > 0.0 else "")
	_show_path(k, pts, e.ok); _arrows([[a, na * (1 if flow >= 0 else -1), e.ok], [b, nb * (-1 if flow >= 0 else 1), e.ok]])
	if Input.is_action_just_pressed("fire"):
		if not e.ok: G.audio.ui("deny"); G.ui.warn(why); return
		G.pay(cost)
		var fac := G.fac
		for q in [[start, na, a], [e, -nb, b]]:
			if q[0].has("new") and pole != "":
				var tv: Vector3 = q[1] * (1.0 if flow >= 0 else -1.0); q[0].id = fac.add(pole, q[2] - Vector3.UP, atan2(-tv.x, -tv.z)); q[0].erase("new"); q[0].p = 0
		var id := 0
		if flow >= 0: id = fac.add_path(sel, start.get("id", 0), start.get("p", 0), e.get("id", 0), e.get("p", 0), pts)
		else: pts.reverse(); id = fac.add_path(sel, e.get("id", 0), e.get("p", 0), start.get("id", 0), start.get("p", 0), pts)
		fx(id); G.stats.built += 1; G.event.emit("built:" + sel)
		if k == "rail": _clear_along(pts)
		var chain: bool = e.get("id", 0) > 0 and not e.fixed or k in ["rail", "slip"] and not e.fixed
		if chain: start = {"id": e.get("id", 0), "p": 0, "pos": b, "dir": -nb if k != "pipe" else Vector3.ZERO, "fixed": true, "flow": 1 if flow >= 0 else -1, "ok": true} if k != "pipe" else {"id": e.id, "p": 0, "pos": b, "dir": -nb, "fixed": false, "flow": 0, "ok": true}
		else: start = {}
func _arc(n: Vector3, ch: Vector3) -> Vector3:
	var h := _hz(n); var t := 2.0 * h.dot(ch) * ch - h
	if t.dot(ch) < 0.2 or h.dot(ch) < 0.1: t = ch
	return t.normalized()
func _clear_along(pts: PackedVector3Array) -> void:
	for i in range(0, pts.size(), 4): G.world.clear_zone(pts[i].x, pts[i].z, 3.4)
func _rail_end(k: String, r: Dictionary, from: Dictionary) -> Dictionary:
	if not r.has("position"): return {}
	var p: Vector3 = r.position; var best := {}; var bd := 4.5; var fac := G.fac
	for id in fac.nodes:
		var n = fac.nodes[id]; var kd := fac.kind(n.b); var ends := []
		if n.has("pts") and kd == k: var q: PackedVector3Array = n.pts; ends = [[q[0], (q[0] - q[1]).normalized()], [q[q.size() - 1], (q[q.size() - 1] - q[q.size() - 2]).normalized()]]
		elif k == "rail" and kd in ["station", "platform", "fplatform"]: var f: Vector3 = n.root.basis.z; ends = [[n.root.position + f * 10.0 + Vector3(0, 0.5, 0), f], [n.root.position - f * 10.0 + Vector3(0, 0.5, 0), -f]]
		elif k == "slip" and kd == "tube": var f: Vector3 = -n.root.basis.z; ends = [[n.root.position + f * 2.2 + Vector3(0, 2.7, 0), f]]
		for e in ends:
			var dd: float = e[0].distance_to(p) if n.has("pts") else minf(e[0].distance_to(p), 4.0 if r.get("fid", 0) == id else 99.0) - 0.5
			var ro: Vector3 = r.get("o", p); var al: float = (e[0] - ro).dot(r.get("d", Vector3.ZERO))
			if al > 1.0 and al < ro.distance_to(p) + 14.0: var off: float = (ro + r.d * al).distance_to(e[0]); if off < 1.0 + al * 0.025: dd = minf(dd, off)
			if dd < bd: bd = dd; best = {"id": 0, "pos": e[0], "dir": _hz(e[1]) if k == "rail" else e[1], "fixed": true, "flow": 0, "ok": true, "snap": true}
	if not best.is_empty(): return best
	var up := 0.75 if k == "rail" else 2.4 + h_off
	if from.is_empty(): return {"id": 0, "pos": p + Vector3.UP * up, "dir": _hz(Basis(Vector3.UP, G.player.look_yaw() + yaw_off) * Vector3.FORWARD), "fixed": false, "flow": 0, "ok": true}
	return {"id": 0, "pos": p + Vector3.UP * up, "dir": Vector3.ZERO, "fixed": false, "flow": 0, "ok": true}
func _show_path(k: String, pts: PackedVector3Array, ok: bool) -> void:
	var key := "%s%s%s%d" % [k, pts[0].snapped(Vector3.ONE * 0.05), pts[pts.size() - 1].snapped(Vector3.ONE * 0.05), pts.size()] + str(pts[pts.size() / 2].snapped(Vector3.ONE * 0.05))
	if key != _path_key:
		_path_key = key; var am := ArrayMesh.new()
		for s in KSim.extrude("pipe" if k == "lift" else k, pts): am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, s)
		_path_mi.mesh = am; _path_mi.position = pts[0]
	_path_mi.material_override = good if ok else bad
func _lift(r: Dictionary) -> void:
	var c := get_viewport().get_camera_3d(); var d: Vector3 = start.dir if start.dir != Vector3.ZERO else _hz(Basis(Vector3.UP, G.player.look_yaw()) * Vector3.FORWARD); var col: Vector3 = start.pos + d * 1.0
	var o: Vector3 = r.o; var dv: Vector3 = r.d; var hd := Vector2(col.x - o.x, col.z - o.z).length(); var y := o.y + dv.y / maxf(0.05, Vector2(dv.x, dv.z).length()) * hd
	var hh := clampf(snappedf(y - start.pos.y, 1.0), -48.0, 48.0); var ed := Basis(Vector3.UP, yaw_off) * d; var ok := absf(hh) >= 3.0
	if not ok: why = "Look up or down to set the height"; hh = 3.0 if hh >= 0.0 else -3.0
	var end := col + Vector3(0, hh, 0) + ed; var e := {}
	var q := {"position": end + ed * 0.5}; var p := _port_near("belt", q)
	if not p.is_empty() and p.pos.distance_to(end) < 2.2 and absf(Vector2(p.pos.x - end.x, p.pos.z - end.z).length()) < 1.0: end = p.pos; hh = p.pos.y - start.pos.y; e = {"id": p.id, "p": p.p, "flow": 1 if p.out else -1}
	var pts := PackedVector3Array([start.pos, col, col + Vector3(0, hh, 0), end]); var u := maxi(1, int(ceil(absf(hh) / 4.0))); var flow: int = start.flow if start.flow != 0 else -int(e.get("flow", -1))
	if e.has("flow") and e.flow == flow: ok = false; why = "Both ends face the same way"
	var cost := []
	for x in def(sel).cost: cost.append([x[0], int(x[1])])
	if not G.can_pay(cost): ok = false; why = "Not enough " + _missing(cost, 1)
	hint = "Height %d m" % int(hh); _show_path("lift", pts, ok); _arrows([[start.pos, d * flow, ok], [end, ed * flow, ok]])
	if Input.is_action_just_pressed("fire"):
		if not ok: G.audio.ui("deny"); G.ui.warn(why); return
		G.pay(cost); var fac := G.fac
		if start.has("new"): start.id = _relay(start.pos, d * flow); start.p = 0
		if e.is_empty(): e = {"id": _relay(end, ed * flow), "p": 0}
		var id := 0
		if flow >= 0: id = fac.add_path(sel, start.id, start.p, e.id, e.p, pts)
		else: pts.reverse(); id = fac.add_path(sel, e.id, e.p, start.id, start.p, pts)
		fx(id); G.audio.at("build", end); G.stats.built += 1; G.event.emit("built:" + sel); start = {}
func _relay(p: Vector3, d: Vector3) -> int:
	var id := G.fac.add("belt_pole", p - Vector3.UP, atan2(-d.x, -d.z)); G.fac.sim.set_tag(id, "lift"); return id

# ---------------------------------------------------------------- wires
func _wire_aim(r: Dictionary) -> bool:
	var f: int = r.get("fid", 0); return f > 0 and G.fac.nodes.has(f) and not G.fac.nodes[f].has("pts") and (DB.builds[G.fac.nodes[f].b].power != 0.0 or G.fac.kind(G.fac.nodes[f].b) in ["pole", "switch", "battery"])
func _wire(r: Dictionary) -> void:
	ghost.visible = false; var f: int = r.get("fid", 0); var fac := G.fac; var ok := _wire_aim(r) and fac.can_wire(f); var p: Vector3 = r.get("position", r.o + r.d * 12.0)
	if _wire_aim(r): p = fac.wire_point(f)
	if not start.has("wire"):
		_path_mi.mesh = null; _path_key = ""
		if _wire_aim(r): _arrows([[p, Vector3.UP, ok]]); hint = "Connect from here" if ok else "No free connection"
		else: _arrows([])
		if Input.is_action_just_pressed("fire"):
			if ok: start = {"wire": f}; G.audio.ui("select")
			elif _wire_aim(r): G.ui.warn("No free connection here"); G.audio.ui("deny")
		return
	if not fac.nodes.has(start.wire): start = {}; return
	var L := fac.wire_point(start.wire).distance_to(p); var rng := fac.wire_range(start.wire, f) if ok and f != start.wire else 60.0
	if f == start.wire: ok = false
	if L > rng: ok = false; why = "Too far (%d of %d m)" % [L, rng]
	elif not ok: why = "Pick something that uses power"
	hint = "%d of %d m" % [L, rng]; _wire_preview(start.wire, p, ok); _arrows([[p, Vector3.UP, ok]])
	if Input.is_action_just_pressed("fire"):
		if ok and G.pay([["cable", 1]]):
			if fac.wire(start.wire, f): G.event.emit("wired"); start = {"wire": f} if fac.kind(fac.nodes[f].b) == "pole" and fac.can_wire(f) else {}
			else: G.ui.warn("Already connected"); start = {}
		else: G.audio.ui("deny"); G.ui.warn(why if why != "" else "Needs a cable")
func _wire_preview(a: int, p: Vector3, ok := true) -> void:
	var pts := G.fac.wire_curve(G.fac.wire_point(a), p); var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, KSim.extrude("wire", pts)[0]); _path_mi.mesh = am; _path_mi.position = pts[0]; _path_mi.material_override = good if ok else bad; _path_key = ""

# ---------------------------------------------------------------- trains
func _train(r: Dictionary) -> void:
	ghost.visible = false; var f: int = r.get("fid", 0); var t: int = r.get("train", 0); var n = G.fac.nodes.get(f); var ok := false
	if sel == "engine": ok = n != null and G.fac.kind(n.b) in ["rail", "station"]; why = "Place it on a rail"
	else: ok = t > 0; why = "Aim at a locomotive"
	hint = ("Place on this rail" if sel == "engine" else "Couple to this train") if ok else why
	if r.has("position"): _arrows([[r.position, Vector3.UP, ok]])
	if Input.is_action_just_pressed("fire"):
		if ok and G.pay(def(sel).cost):
			if sel == "engine": G.fac.sim.add_train(f, "Train %d" % (G.fac.sim.trains().size() + 1)); G.event.emit("built:engine")
			else: G.fac.sim.train_car(t, sel == "tankcar")
			G.audio.at("build", r.position)
		else: G.audio.ui("deny"); G.ui.warn(why if not ok else "Not enough " + _missing(def(sel).cost, 1))

# ---------------------------------------------------------------- dismantle
func _mark_none() -> void:
	for id in marked: _overlay(id, null)
	marked = {}
func _overlay(id: int, m: Material) -> void:
	var n = G.fac.nodes.get(id)
	if n: for c in n.root.get_children(): if c is MeshInstance3D: c.material_overlay = m
func _dismantle(dt: float) -> void:
	var r := ray(); var f: int = r.get("fid", 0); var multi := Input.is_action_pressed("sprint"); var tr: int = r.get("train", 0)
	if not multi and hold <= 0.0 and not (marked.size() == 1 and marked.has(f)): _mark_none()
	if f > 0 and G.fac.nodes.has(f) and not marked.has(f) and marked.size() < 60 and (multi or marked.is_empty()): marked[f] = true; _overlay(f, kill)
	hint = "Hold to dismantle %s" % ("%d things" % marked.size() if marked.size() > 1 else (def(G.fac.nodes[marked.keys()[0]].b).name if marked.size() == 1 and G.fac.nodes.has(marked.keys()[0]) else ("the train" if tr > 0 else "...")))
	if Input.is_action_pressed("fire") and (marked.size() > 0 or tr > 0):
		hold += dt / 0.45
		if hold >= 1.0:
			hold = 0.0
			if tr > 0 and marked.is_empty(): G.fac.sim.remove_train(tr); G.refund(VIRT.engine.cost); return
			var got := {}
			for id in marked.keys():
				if not G.fac.nodes.has(id): continue
				if G.fac.nodes[id].b in ["hub"]: G.ui.warn("Leave the hub. It is home"); continue
				spark(G.fac.nodes[id].root.global_position + Vector3.UP * 1.5)
				for b in G.fac.remove(id): got[b[0]] = int(got.get(b[0], 0)) + b[1]
			marked = {}; G.audio.at("dismantle", r.get("position", G.player.global_position))
			if not G.opts.freebuild: for i in got: G.give_or_drop(i, got[i])
			G.event.emit("dismantled")
	else: hold = 0.0
var _spark_mat: ParticleProcessMaterial
func spark(p: Vector3, c := Color("ffb060"), n := 26, v := 7.0) -> void:
	var g := GPUParticles3D.new(); g.amount = n; g.lifetime = 0.9; g.one_shot = true; g.explosiveness = 0.95; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 180.0; m.initial_velocity_min = v * 0.3; m.initial_velocity_max = v; m.gravity = Vector3(0, -9, 0); m.scale_min = 0.4; m.scale_max = 1.4; m.damping_min = 1.0; m.damping_max = 3.0; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = 0.6; g.process_material = m; g.draw_pass_1 = G.atmos._quad(c, Vector2(0.08, 0.08), 6.0); add_child(g); g.global_position = p; g.emitting = true; get_tree().create_timer(1.6).timeout.connect(g.queue_free)

# ---------------------------------------------------------------- arrows
var _amesh: Mesh
func _arrows(l: Array) -> void:
	if _amesh == null: var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = 0.42; c.height = 0.9; c.radial_segments = 4; _amesh = c
	while arrows.get_child_count() > l.size(): var q := arrows.get_child(arrows.get_child_count() - 1); arrows.remove_child(q); q.queue_free()
	while arrows.get_child_count() < l.size(): var m := MeshInstance3D.new(); m.mesh = _amesh; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; arrows.add_child(m)
	var b := 0.2 * exp(-fposmod(G.atmos.beat, 1.0) * 3.0)
	for i in l.size(): var m: MeshInstance3D = arrows.get_child(i); var d: Vector3 = l[i][1].normalized(); m.position = l[i][0] + d * (0.7 + b); m.basis = Basis(Quaternion(Vector3.UP, d)) if d.dot(Vector3.UP) > -0.99 else Basis(Vector3.RIGHT, PI); m.material_override = good if l[i][2] else bad
func _port_arrows(p: Vector3, y: float) -> void:
	var l := []; var b := Basis(Vector3.UP, y)
	for q in def(sel).ports: var n := b * Vector3(q.n[0], q.n[1], q.n[2]); l.append([p + b * Vector3(q.p[0], q.p[1], q.p[2]) + (Vector3.ZERO if q.d != "in" else n * 1.4), n if q.d != "in" else -n, true])
	_arrows(l)
func pipette() -> void:
	var r := ray(); var f: int = r.get("fid", 0)
	if f > 0 and G.fac.nodes.has(f): var b: String = G.fac.nodes[f].b; var inf := G.fac.sim.info(f); var y: float = G.fac.nodes[f].get("yaw", 0.0); pick_build(b); copy_recipe = inf.get("recipe", ""); yaw_off = y - G.player.look_yaw() - PI; if inf.get("recipe", "") != "": G.toast.emit("Copied with its recipe", "", "note")
