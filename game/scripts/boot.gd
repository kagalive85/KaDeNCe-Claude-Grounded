extends Node
## First thing to run. If update.pck lies beside the game, its files replace the shipped ones before any other script is read,
## so a fix is a small file instead of a whole new download.
func _init() -> void:
	if OS.has_feature("editor"): return
	var p := OS.get_executable_path().get_base_dir().path_join("update.pck")
	if FileAccess.file_exists(p): print("Update applied: ", ProjectSettings.load_resource_pack(p, true))
