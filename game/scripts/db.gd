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
		"glass": return cached(key, func(): return sm("crystal", {"ca": C("bfe8ea"), "cb": C("ffd8ec"), "glow_k": 0.55, "clear": 0.9, "day_k": 0.12}))
		"cantite": return cached(key, func(): return sm("crystal", {"ca": C("18c8b4"), "cb": C("d8a0ff"), "glow_k": 2.4, "clear": 0.35, "day_k": 0.5}))
		"quartz": return cached(key, func(): return sm("crystal", {"ca": C("dfeaf4"), "cb": C("a8b8d8"), "glow_k": 0.1, "clear": 0.8, "day_k": 0.3}))
		"ice": return cached(key, func(): return sm("crystal", {"ca": C("7ac0e0"), "cb": C("e0f4ff"), "glow_k": 0.25, "clear": 0.7, "day_k": 0.5}))
		"iridine": return cached(key, func(): return rock(5.0, {"irid_k": 0.95, "metal": 0.95, "rough_k": 0.45, "top_k": 0.0, "scl": 0.2}))
		"basalt": return cached(key, func(): return rock(3.0, {"tint_c": Vector3(2.2, 2.4, 3.0), "sat": 0.2, "scl": 0.12, "top": C("51706a"), "top_k": 0.55}))
		"char": return cached(key, func(): return rock(3.0, {"tint_c": Vector3(2.6, 1.7, 1.4), "sat": 0.3, "scl": 0.2, "top_k": 0.1, "glow": C("ff4a10"), "glow_k": 3.5}))
		"monolith": return cached(key, func(): return rock(4.0, {"tint_c": Vector3(0.42, 0.40, 0.46), "sat": 0.2, "scl": 0.07, "metal": 0.35, "rough_k": 0.55, "top_k": 0.0, "glow_k": 2.6}))
		"rockmat": return cached(key, func(): return rock(1.0, {"tint_c": Vector3(0.95, 0.90, 0.92), "sat": 0.3, "scl": 0.05, "top": C("5f8478"), "top_k": 0.9}))
	return null
