extends Node
## The load gate (ADR 0013). Godot exits 0 on script errors, so this scene loads
## every script and resource, puts every other scene in the tree for one frame,
## and exits 1 when anything failed to load or the engine logged an error.

const SKIP_DIRS: Array[String] = ["res://addons", "res://.godot"]
const EXTENSIONS: Array[String] = ["gd", "tscn", "tres"]
const SELF_PATH: String = "res://tools/ci/load_all.tscn"

var _errors: ErrorCounter = ErrorCounter.new()


func _init() -> void:
	OS.add_logger(_errors)


func _ready() -> void:
	var failures: int = 0
	for path: String in _collect("res://"):
		failures += await _check(path)
	failures += _errors.count()
	print("load_all: %d failures" % failures)
	get_tree().quit(1 if failures > 0 else 0)


func _collect(dir_path: String) -> Array[String]:
	var found: Array[String] = []
	if dir_path in SKIP_DIRS or FileAccess.file_exists(dir_path.path_join(".gdignore")):
		return found
	for file: String in DirAccess.get_files_at(dir_path):
		if file.get_extension() in EXTENSIONS:
			found.append(dir_path.path_join(file))
	for sub: String in DirAccess.get_directories_at(dir_path):
		found.append_array(_collect(dir_path.path_join(sub)))
	return found


func _check(path: String) -> int:
	var failures: int = 0
	var resource: Resource = null
	if path != SELF_PATH:
		resource = ResourceLoader.load(path)
		if resource == null:
			printerr("load_all: cannot load %s" % path)
			failures = 1
	if resource is Script:
		failures = _check_script(path, resource as Script)
	elif resource is PackedScene:
		failures = await _check_scene(path, resource as PackedScene)
	return failures


func _check_script(path: String, script: Script) -> int:
	if script.can_instantiate():
		return 0
	printerr("load_all: script does not compile: %s" % path)
	return 1


func _check_scene(path: String, scene: PackedScene) -> int:
	var node: Node = scene.instantiate()
	if node == null:
		printerr("load_all: scene does not instantiate: %s" % path)
		return 1
	add_child(node)
	await get_tree().process_frame
	remove_child(node)
	node.free()
	return 0
