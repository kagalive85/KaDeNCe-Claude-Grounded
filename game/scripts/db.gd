extends Node
## Content tables and the shared mesh / material library.
const BIOMES = ["The Lull", "The Stopped Pipes", "The Iridine Stairs", "Lantern Fen", "The Glass Orchard", "Kiln Barrens", "The Velvet Deep", "Rime Cantle", "The Fermata"]
var c := {}
var items := {}
var recipes := {}
var builds := {}
var layout := {}
var meshes := {}
var by_machine := {}
var _mats := {}
var _tex := {}

func _enter_tree() -> void:
	c = JSON.parse_string(FileAccess.get_file_as_string("res://data/content.json"))
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://data/layout.json"))
	items = c.items; recipes = c.recipes; builds = c.buildings
	for r in recipes:
		var m: String = recipes[r].machine
		if not by_machine.has(m): by_machine[m] = []
		by_machine[m].append(r)

func item_name(i: String) -> String: return items[i].name if items.has(i) else i
func col(i: String, k := "a") -> Color: return Color(items[i][k]) if items.has(i) else Color.WHITE

func tex(p: String) -> Texture:
	if not _tex.has(p): _tex[p] = load("res://assets/tex/" + p)
	return _tex[p]

func load_lib(file: String) -> void:
	var s: Node = load("res://assets/models/%s.glb" % file).instantiate()
	for n in s.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = n.mesh
		meshes[String(n.name)] = m
		for i in m.get_surface_count():
			var src = m.surface_get_material(i)
			var mm = flora_mat(String(n.name), src.resource_name if src else "", src)
			if mm: m.surface_set_material(i, mm)
	s.free()

func sm(shader: String, p := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in p: m.set_shader_parameter(k, p[k])
	return m

func C(h: String) -> Color: return Color(h)
func cached(key: String, f: Callable) -> Material:
	if not _mats.has(key): _mats[key] = f.call()
	return _mats[key]

func rock(layer: float, p := {}) -> ShaderMaterial:
	var d := {"ta": tex("terrain_a.res"), "tn": tex("terrain_n.res"), "layer": layer}
	d.merge(p, true)
	return sm("rock", d)

func flora_mat(mesh: String, mat: String, src: Material) -> Material:
	var fam := mesh.split("_")[0]
	var key := mat + "@" + fam
	if mesh.begins_with("scan_"):
		return cached("scan:" + mesh, func():
			if "rock" in mesh or "boulder" in mesh or "cliff" in mesh:
				return rock(14.0 if "namaqua" in mesh else 1.0, {"tint_c": Vector3(0.86, 0.88, 1.0), "scl": 0.3 if "moon" in mesh or "rock_09" in mesh else 0.14, "top": C("4f6a60"), "top_k": 0.45})
			var tint := {"scan_fern_02": ["6a4a9a", "8a5a7a"], "scan_cheiridopsis_succulent": ["6fb0a0", "c07a8a"], "scan_crystalline_iceplant": ["9a5a80", "5aa0a0"], "scan_othonna_cerarioides": ["b0785a", "7a9a8a"], "scan_quiver_tree_02": ["b08a80", "8aa0b0"], "scan_root_cluster_01": ["6a6a70", "7a6a60"], "scan_dead_quiver_trunk": ["8a8a96", "9a8a80"]}.get(mesh, ["808080", "808080"])
			var a = src.albedo_texture if src is BaseMaterial3D else null
			return sm("flora", {"textured": 1.0, "alb": a, "nrm": src.normal_texture if src is BaseMaterial3D else null, "ca": C(tint[0]), "cb": C(tint[1]), "sat": 0.45, "rough": 0.75, "cut": 0.4 if mesh == "scan_fern_02" else 0.0, "sway": 0.0}))
	match mat:
		"grass":
			var g := {"hushgrass": ["1f4a45", "a86a3c", 90.0, 1.0], "hornreed": ["2a5a50", "7a8a50", 0.0, 0.5], "velvetgrass": ["3a1a48", "a0506a", 90.0, 0.4], "fengrass": ["2a3a1e", "8a8a3a", 90.0, 0.2], "sandgrass": ["b09a80", "e0c0a0", 90.0, 0.2]}.get(fam, ["1f4a45", "a86a3c", 90.0, 0.6])
			if mesh == "hushgrass_b": g[2] = 230.0; key += "b"
			return cached(key, func(): return sm("flora", {"ca": C(g[0]), "cb": C(g[1]), "fade": g[2], "listen": g[3], "sss": 0.8, "rough": 0.6, "glow": C("ffb060"), "glow_k": 1.6 if fam == "fengrass" else 0.0}))
		"stem": return cached(key, func(): return sm("flora", {"ca": C("2a4a3e"), "cb": C("5a3a2a"), "listen": 0.8, "glow_k": 6.0 if fam == "emberthistle" else 0.0, "glow": C("ff5a1a"), "glow_day": 0.5}))
		"petal":
			var p := {"hornreed": ["e0a070", "b83a4a", "ffb070"], "belltree": ["e8c8a8", "b0506a", "ffb060"], "coil": ["5a2a6a", "d0608a", "c080ff"], "lilyplate": ["2a5a4a", "a04a5a", "60ffc0"]}.get(fam, ["e0a070", "b83a4a", "ffb070"])
			return cached(key, func(): return sm("flora", {"ca": C(p[0]), "cb": C(p[1]), "glow": C(p[2]), "glow_k": 1.5, "listen": 0.9 if fam == "hornreed" else 0.15, "sss": 1.0, "rough": 0.45}))
		"glow": return cached(key, func(): return sm("flora", {"ca": C("ffd0a0"), "cb": C("ffd0a0"), "glow": C("b060ff") if fam == "parasol" else C("ffb45a"), "glow_k": 7.0, "glow_day": 0.35, "listen": 0.15}))
		"bark": return cached(key, func(): return sm("flora", {"ca": C("b8a898"), "cb": C("6a5a62"), "rough": 0.8, "grain": 0.6, "sss": 0.05}))
		"fungus": return cached(key, func(): return sm("flora", {"ca": C("8a7a90"), "cb": C("4a3558"), "rough": 0.65, "glow": C("9a50ff"), "glow_k": 1.2, "sss": 0.3}))
		"cap": return cached(key, func(): return sm("flora", {"ca": C("a8485a"), "cb": C("3a1a50"), "rough": 0.38, "sss": 0.4, "irid_k": 0.12}))
		"gill": return cached(key, func(): return sm("flora", {"ca": C("3a2050"), "cb": C("6a3a70"), "glow": C("a45aff"), "glow_k": 3.4, "glow_day": 0.55, "sss": 0.6}))
		"sac": return cached(key, func(): return sm("flora", {"ca": C("e0a050"), "cb": C("c06a3a"), "glow": C("ff9a3a"), "glow_k": 4.5, "glow_day": 0.4, "sss": 1.0, "rough": 0.25}))
		"glass": return cached(key, func(): return sm("crystal", {"ca": C("a8dcd8"), "cb": C("e8b0d8"), "glow_k": 0.8, "clear": 0.95, "day_k": 0.12}))
		"cantite": return cached(key, func(): return sm("crystal", {"ca": C("18c8b4"), "cb": C("d8a0ff"), "glow_k": 2.4, "clear": 0.35, "day_k": 0.5}))
		"quartz": return cached(key, func(): return sm("crystal", {"ca": C("dfeaf4"), "cb": C("a8b8d8"), "glow_k": 0.1, "clear": 0.8, "day_k": 0.3}))
		"ice": return cached(key, func(): return sm("crystal", {"ca": C("7ac0e0"), "cb": C("e0f4ff"), "glow_k": 0.25, "clear": 0.7, "day_k": 0.5}))
		"iridine": return cached(key, func(): return rock(5.0, {"irid_k": 0.95, "metal": 0.95, "rough_k": 0.45, "top_k": 0.0, "scl": 0.2}))
		"basalt": return cached(key, func(): return rock(3.0, {"tint_c": Vector3(2.2, 2.4, 3.0), "sat": 0.2, "scl": 0.12, "top": C("51706a"), "top_k": 0.55}))
		"char": return cached(key, func(): return rock(3.0, {"tint_c": Vector3(2.6, 1.7, 1.4), "sat": 0.3, "scl": 0.2, "top_k": 0.1, "glow": C("ff4a10"), "glow_k": 3.5}))
		"monolith": return cached(key, func(): return rock(4.0, {"tint_c": Vector3(0.42, 0.40, 0.46), "sat": 0.2, "scl": 0.07, "metal": 0.35, "rough_k": 0.55, "top_k": 0.0, "glow_k": 2.6}))
		"rockmat": return cached(key, func(): return rock(1.0, {"tint_c": Vector3(0.95, 0.90, 0.92), "sat": 0.3, "scl": 0.05, "top": C("5f8478"), "top_k": 0.9}))
	return null

func mach(p: Dictionary) -> ShaderMaterial:
	var d := {"ta": tex("metal_a.res"), "tn": tex("metal_n.res")}
	d.merge(p, true)
	return sm("machine", d)
## Every hard-surface material by slot name.
const MM := {
	"paint": {"paint_k": 1.0, "metal": 0.25, "rough": 0.55, "layer": 0.0, "scl": 0.34, "tex_k": 0.35},
	"paint2": {"paint_k": 1.0, "dark_k": 0.34, "metal": 0.35, "rough": 0.6, "layer": 0.0, "scl": 0.4, "tex_k": 0.4},
	"steel": {"base": "8a8c90", "metal": 0.9, "rough": 0.42, "layer": 0.0, "scl": 0.5, "tex_k": 0.6, "wear_k": 0.5},
	"dark": {"base": "2a2b2f", "metal": 0.75, "rough": 0.55, "layer": 0.0, "scl": 0.5, "tex_k": 0.5, "wear_k": 0.6, "wear_c": "6a665e"},
	"brass": {"base": "b8834a", "metal": 0.95, "rough": 0.32, "layer": 0.0, "scl": 0.3, "tex_k": 0.4, "wear_c": "f0cf96", "grime": 0.5, "irid_k": 0.10},
	"copper": {"base": "a85c3a", "metal": 0.92, "rough": 0.36, "layer": 0.0, "scl": 0.4, "tex_k": 0.45, "wear_c": "e6a07a", "grime": 0.7, "irid_k": 0.15},
	"rubber": {"base": "141416", "metal": 0.0, "rough": 0.85, "layer": 3.0, "scl": 1.2, "tex_k": 0.3, "wear_k": 0.15},
	"conc": {"base": "77736c", "metal": 0.0, "rough": 0.95, "layer": 2.0, "scl": 0.22, "tex_k": 0.8, "wear_k": 0.25, "wear_c": "a09a90", "grime": 0.7},
	"deck": {"base": "5c6066", "metal": 0.6, "rough": 0.6, "layer": 0.0, "scl": 0.25, "tex_k": 0.7, "wear_k": 0.7, "nstr": 1.0},
	"ceramic": {"base": "ccc8be", "metal": 0.0, "rough": 0.35, "layer": 0.0, "scl": 0.3, "tex_k": 0.2, "wear_c": "8a8478", "wear_k": 0.3, "grime": 0.45},
	"wood": {"base": "6a4630", "metal": 0.0, "rough": 0.7, "layer": 2.0, "scl": 0.6, "tex_k": 0.6, "wear_c": "a47a54", "wear_k": 0.5},
	"sand": {"base": "d8b080", "metal": 0.0, "rough": 0.9, "glow_k": 0.5, "glow": "40ffd8", "layer": 2.0, "scl": 1.0},
	"sail": {"base": "c8a07a", "metal": 0.0, "rough": 0.7, "layer": 3.0, "scl": 0.3, "tex_k": 0.4, "wear_k": 0.2},
	"hazard": {"stripe": 1.0, "metal": 0.1, "rough": 0.7, "layer": 0.0, "scl": 0.5},
	"glow": {"base": "332211", "glow": "ffa552", "glow_k": 5.0, "mode": 0, "wear_k": 0.0},
	"state": {"base": "101214", "glow_k": 4.0, "mode": 1, "wear_k": 0.0, "grime": 0.0},
	"hot": {"base": "281008", "glow_k": 9.0, "mode": 2, "wear_k": 0.0, "grime": 0.0},
	"portin": {"base": "101214", "glow": "2ad4e6", "glow_k": 2.6, "mode": 3, "wear_k": 0.0, "grime": 0.0},
	"portout": {"base": "101214", "glow": "ff8a24", "glow_k": 2.8, "mode": 3, "wear_k": 0.0, "grime": 0.0},
	"fill": {"base": "101214", "glow_k": 2.6, "mode": 4, "wear_k": 0.0, "grime": 0.0},
	"screen": {"base": "050708", "glow_k": 1.5, "mode": 5, "wear_k": 0.0, "grime": 0.0},
	"dial": {"base": "e8dcc0", "metal": 0.0, "rough": 0.4, "glow": "ffcf8a", "glow_k": 0.5, "mode": 3, "wear_k": 0.0, "grime": 0.2},
	"lamp": {"base": "ffe6c0", "metal": 0.0, "glow": "ffc27a", "glow_k": 14.0, "mode": 6, "wear_k": 0.0, "grime": 0.0},
	"ruin": {"base": "3e3c44", "metal": 0.05, "rough": 0.72, "layer": 2.0, "scl": 0.13, "tex_k": 0.9, "wear_c": "6e6a72", "wear_k": 0.45, "grime": 0.22, "nstr": 1.2, "irid_k": 0.10},
	"inlay": {"base": "1a2a2a", "metal": 0.6, "rough": 0.3, "glow": "46ffd8", "glow_k": 1.7, "mode": 3, "wear_k": 0.0, "grime": 0.2},
	"fermdot": {"base": "b8a890", "metal": 1.0, "rough": 0.10, "layer": 0.0, "scl": 0.05, "tex_k": 0.25, "glow": "ffcf90", "glow_k": 0.12, "mode": 3, "irid_k": 0.7, "wear_k": 0.0, "grime": 0.05},
	"orerock": {"base": "4a4240", "metal": 0.0, "rough": 0.95, "layer": 2.0, "scl": 0.3, "tex_k": 0.9, "wear_k": 0.1, "grime": 0.5, "nstr": 1.6},
	"glowb": {"base": "202428", "glow": "60ffe0", "glow_k": 2.2, "mode": 3, "rough": 0.2, "metal": 0.1, "wear_k": 0.0, "grime": 0.0},
	"metal": {"base": "8a8c90", "metal": 0.9, "rough": 0.42},
	"suit": {"base": "3a3c40", "metal": 0.0, "rough": 0.8, "layer": 3.0, "scl": 6.0, "tex_k": 0.5, "wear_k": 0.1, "grime": 0.3},
	"cantite": {"base": "0a4a46", "metal": 0.1, "rough": 0.12, "glow": "18e8c8", "glow_k": 1.1, "mode": 0, "irid_k": 0.8, "wear_k": 0.0, "grime": 0.0},
}
const HIDE := {
	"mumbler": ["6a4a52", "c08a68", "e0c0a0", "7a5a3a", "ffc070"], "lanternback": ["3a4a3c", "7a7a4a", "a09070", "4a4236", "ffab48"], "skein": ["4a3a7a", "d070a0", "e0b0d0", "6a4a8a", "ff90d0"],
	"thimblewick": ["b07a50", "e0b080", "f0e0c8", "6a4a3a", "ffc860"], "glasshound": ["20262e", "4a5a68", "6a7a84", "6ae0e8", "ff4a3a"], "spitter": ["5a2f28", "a85a3a", "c08a60", "3a3234", "ff5a18"],
	"warden": ["2c332c", "5a5a3e", "7a7a5a", "39382e", "ffc860"], "rimewalker": ["5a6a7a", "a8b8c4", "c8d4dc", "8ad0f0", "70d0ff"], "unstrung": ["3a3840", "6a6470", "8a8490", "c89a5a", "50ffe0"], "leviathan": ["26304a", "5a5a84", "b8a8b8", "4a4a6a", "80d8ff"]}
func hide_mat(sp: String, m: String) -> Material:
	return cached("h:%s:%s" % [sp, m], func():
		var h: Array = HIDE.get(sp, HIDE.mumbler); var big := 0.12 if sp == "leviathan" else (0.6 if sp in ["lanternback", "rimewalker", "warden"] else (6.0 if sp == "thimblewick" else 1.6))
		match m:
			"hide": return sm("hide", {"ca": C(h[0]), "cb": C(h[1]), "belly": C(h[2]), "scl": big, "glow": C(h[4])})
			"shell": return sm("hide", {"ca": C(h[3]), "cb": C(h[3]).lightened(0.25), "belly": C(h[3]), "rough": 0.32, "irid_k": 0.4, "bump": 0.9, "scl": big, "spots": 0.2, "sss": 0.0, "glow": C(h[4])})
			"bio": return sm("hide", {"ca": C(h[4]).darkened(0.4), "cb": C(h[4]), "belly": C(h[4]), "glow": C(h[4]), "glow_k": 5.0, "sss": 1.0, "spots": 0.0, "bump": 0.1})
			"ember": return sm("hide", {"ca": C("3a1008"), "cb": C("ff5a18"), "glow": C("ff4a10"), "glow_k": 9.0, "spots": 0.0})
			"lampeye": return sm("hide", {"ca": C("fff0c0"), "cb": C("fff0c0"), "belly": C("fff0c0"), "glow": C("ffd890"), "glow_k": 14.0, "spots": 0.0, "bump": 0.0})
			"eye": return sm("hide", {"ca": C("08080a"), "cb": C("08080a"), "belly": C("08080a"), "rough": 0.04, "bump": 0.0, "spots": 0.0, "irid_k": 0.3})
			"eyeshine": return sm("hide", {"ca": C("ffffff"), "cb": C("ffffff"), "belly": C("ffffff"), "glow": C("ffffff"), "glow_k": 2.0, "spots": 0.0})
			"veil": return sm("veil", {"ca": C(h[0]), "cb": C(h[4]), "belly": C(h[1]), "glow": C(h[4]), "glow_k": 0.6, "veil": 0.5, "sss": 1.0, "irid_k": 0.5, "scl": big, "spots": 0.1, "bump": 0.2, "sway": 0.0 if sp == "skein" else (0.8 if sp == "leviathan" else 0.05)})
			"shard": return sm("crystal", {"ca": C("a8f0f0"), "cb": C("ffb0c0"), "glow_k": 0.6, "clear": 0.7, "day_k": 0.3})
			"ice": return sm("crystal", {"ca": C("7ac0e0"), "cb": C("e0f4ff"), "glow_k": 0.4, "clear": 0.6, "day_k": 0.5})
		return mach_mat(m))
var actors := {}
func load_actors() -> void:
	var s: Node3D = load("res://assets/models/actors.glb").instantiate()
	for b in s.get_children():
		var sp := String(b.name).get_slice("_body", 0)
		for n in [b] + b.find_children("*", "MeshInstance3D", true, false):
			var short := String(n.name).trim_prefix(sp + "_"); n.name = short
			for i in n.mesh.get_surface_count(): n.mesh.surface_set_material(i, hide_mat(sp, n.mesh.surface_get_material(i).resource_name))
		actors[sp] = b
	for sp in actors: s.remove_child(actors[sp]); _own(actors[sp], actors[sp])
	s.free()
func _own(n: Node, r: Node) -> void:
	for c in n.get_children(): c.owner = r; _own(c, r)
## Fresh copy of a creature or vehicle. Root keeps the authored origin at ground level.
func actor(sp: String) -> Node3D:
	var r := Node3D.new(); r.name = sp; var b: Node3D = actors[sp].duplicate(); r.add_child(b); return r
## Belt item meshes: shared shape, own colours.
var item_mesh := {}
func load_items() -> void:
	load_machines("items")
	for id in items:
		var it = items[id]; var sh: String = it.shape
		if it.fluid or not meshes.has(sh): continue
		var m: ArrayMesh = meshes[sh].duplicate()
		for i in m.get_surface_count():
			var slot := String(_slot(sh, i))
			if slot in ["a", "b", "glowb"]: m.surface_set_material(i, _item_mat(id, slot, sh))
		item_mesh[id] = m
var _slots := {}
func _slot(sh: String, i: int) -> String: return _slots.get(sh, [])[i] if _slots.has(sh) and i < _slots[sh].size() else ""
func _item_mat(id: String, slot: String, sh: String) -> Material:
	var c := C(items[id][("b" if slot != "a" else "a")]); var tier: int = items[id].tier
	if slot == "glowb": return mach({"base": c.darkened(0.5), "glow": c.lightened(0.15), "glow_k": 1.6, "mode": 3, "rough": 0.2, "metal": 0.2, "wear_k": 0.0, "grime": 0.0})
	if sh == "crystal" or id in ["cantite", "tuned_cantite", "raw_quartz", "quartz_crystal"]: return sm("crystal", {"ca": C(items[id].a), "cb": C(items[id].b), "glow_k": 1.8 if "cant" in id else 0.3, "clear": 0.5, "day_k": 0.5})
	var met := 0.9 if sh in ["ingot", "plate", "sheet", "rplate", "screw", "gear", "bearing", "rotor", "stator", "beam", "pipe", "spring", "frame", "hframe", "rod", "sink", "ring", "coil", "spool"] else 0.25
	if id in ["concrete", "timber", "reedpulp", "biomass", "rubber", "plastic", "gasket", "glass", "biobrick", "ceramic"]: met = 0.0
	return mach({"base": c, "metal": met, "rough": 0.38 if met > 0.5 else 0.6, "layer": 0.0 if sh != "ore" else 2.0, "scl": 2.0, "tex_k": 0.45, "grime": 0.25 if sh != "ore" else 0.5, "wear_c": c.lightened(0.4), "wear_k": 0.5, "irid_k": 0.8 if "irid" in id else (0.35 if tier >= 7 else 0.0)})
func ore_mats(res: String) -> Dictionary:
	var c: Array = {"crude": ["100c12", "2a2030"], "geyser": ["e8f0f0", "a0a8a8"], "nitrogen": ["c8e8ff", "90b0d0"], "stillwater": ["0c0c1c", "3a3a6a"], "murmur": ["8a40d0", "c080ff"], "mycel": ["8a5a9a", "e0a0d0"]}.get(res, [items[res].a, items[res].b] if items.has(res) else ["808080", "a0a0a0"])
	var cr := res in ["raw_quartz", "cantite", "iridine", "sulfur"]
	var f := func(q: String, k: float): return cached("ore:%s:%s" % [res, q], func(): return (sm("crystal", {"ca": C(c[0]), "cb": C(c[1]), "glow_k": k * (0.9 if res == "cantite" else 0.2), "clear": 0.5, "day_k": 0.5}) if cr and res != "sulfur" else mach({"base": C(q), "metal": 0.45 if res.ends_with("ore") or res in ["bauxite", "ilmenite"] else 0.0, "rough": 0.65 if res != "crude" else 0.04, "layer": 2.0, "scl": 0.5, "tex_k": 0.7, "grime": 0.3, "wear_k": 0.3, "wear_c": C(q).lightened(0.35), "nstr": 1.4, "glow": C(c[1]), "glow_k": 1.2 if res in ["murmur", "nitrogen"] else 0.0, "mode": 3})))
	return {"orea": f.call(c[0], 1.0), "oreb": f.call(c[1], 1.4)}
func mach_mat(m: String) -> Material:
	return cached("m:" + m, func():
		if m == "glass": return sm("mglass")
		if m == "fluid": return sm("mglass", {"liquid": 1.0, "tint": C("0c3a48"), "alpha": 0.82, "glow_k": 2.4})
		var d := {}
		var src: Dictionary = MM.get(m, MM.dark)
		for k in src: d[k] = C(src[k]) if src[k] is String else src[k]
		return mach(d))
## Same materials for extruded belts, pipes and rails, which carry no motion or wear data.
func path_mat(m: String) -> Material:
	return cached("p:" + m, func(): var q: ShaderMaterial = mach_mat(m).duplicate(); q.set_shader_parameter("plain", 1.0); return q)
func load_machines(file: String) -> void:
	var s: Node = load("res://assets/models/%s.glb" % file).instantiate()
	for n in s.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = n.mesh
		meshes[String(n.name)] = m; _slots[String(n.name)] = []
		for i in m.get_surface_count():
			var q: String = m.surface_get_material(i).resource_name; _slots[String(n.name)].append(q)
			m.surface_set_material(i, hide_mat("glasshound", q) if q in ["shard", "bio", "shell"] else mach_mat(q))
	s.free()
