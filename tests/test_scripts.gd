extends Check
## Loads every script, scene and shader. Warnings for untyped code and unused
## variables are errors in project.godot, so loading is enough to catch them.

var _count: int = 0


func _initialize() -> void:
	var bad: PackedStringArray = PackedStringArray()
	_walk("res://", bad)
	report("scripts", bad.is_empty(), "%d files load cleanly%s" % [_count, "" if bad.is_empty() else ", broken: " + ", ".join(bad)])
	done()


func _walk(path: String, bad: PackedStringArray) -> void:
	for dir: String in DirAccess.get_directories_at(path):
		if not dir.begins_with(".") and dir not in ["build", "release", "shots", "docs", "tools"]:
			_walk(path.path_join(dir), bad)
	for file: String in DirAccess.get_files_at(path):
		if file.get_extension() not in ["gd", "tscn", "gdshader"]:
			continue
		_count += 1
		var full: String = path.path_join(file)
		var res: Resource = load(full)
		if res == null or (res is GDScript and not (res as GDScript).can_instantiate()):
			bad.append(full)
