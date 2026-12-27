extends SceneTree
func _init() -> void:
	for f in DirAccess.get_files_at("res://scripts"): if f.ends_with(".gd"): load("res://scripts/" + f)
	for f in DirAccess.get_files_at("res://shaders"): if f.ends_with(".gdshader"): load("res://shaders/" + f)
	quit()
