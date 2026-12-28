class_name Profile
extends RefCounted
## Everything that survives a restart. One JSON file, written to a temporary
## file and then renamed, so a crash never leaves half a save.

## 2: goals are remembered by their permanent id. Before, "2-2" meant the third
## goal of level 2, and the goals behind those numbers have changed.
const VERSION: int = 2
const DEFAULT_PATH: String = "user://save.json"

var path: String = DEFAULT_PATH
var flowers: int = 0
var best_distance: float = 0.0
var best_score: int = 0
var runs: int = 0
var level: int = 1
## Goals finished in the current level, by id.
var goals_done: Array[String] = []
var totals: Dictionary = {}
var rider: String = "mira"
var kite: String = "patang"
var kites: Array[String] = ["patang"]
var glide_level: int = 0
var pull_level: int = 0
var second_chance: bool = false
var music: float = 0.8
var effects: float = 0.9
var vibration: bool = true
var reduced_motion: bool = false
var left_handed: bool = false
## The furthest place of the journey reached, and where rides begin.
var place: int = 0
var start_place: int = 0
var saw_story: bool = false
## Today's daily ride.
var daily_day: String = ""
var daily_tries: int = 0
var daily_best: float = 0.0
var knows_jump: bool = false
var knows_flip: bool = false
var knows_string: bool = false
## True when a broken save was found and set aside.
var was_reset: bool = false


static func load_from(file: String = DEFAULT_PATH) -> Profile:
	var p: Profile = Profile.new()
	p.path = file
	if not FileAccess.file_exists(file):
		return p
	var json: JSON = JSON.new()
	var ok: bool = json.parse(FileAccess.get_file_as_string(file)) == OK and json.data is Dictionary
	if ok:
		ok = p._read(json.data as Dictionary)
	if not ok:
		DirAccess.rename_absolute(file, file + ".broken")
		p = Profile.new()
		p.path = file
		p.was_reset = true
	return p


func to_dict() -> Dictionary:
	return {
		"version": VERSION, "flowers": flowers, "best_distance": best_distance, "best_score": best_score,
		"runs": runs, "level": level, "goals_done": goals_done, "totals": totals, "rider": rider,
		"kite": kite, "kites": kites, "glide_level": glide_level, "pull_level": pull_level,
		"second_chance": second_chance, "music": music, "effects": effects, "vibration": vibration,
		"reduced_motion": reduced_motion, "left_handed": left_handed, "knows_jump": knows_jump, "knows_flip": knows_flip,
		"knows_string": knows_string, "place": place, "start_place": start_place, "saw_story": saw_story,
		"daily_day": daily_day, "daily_tries": daily_tries, "daily_best": daily_best,
	}


## Accepts only values of the right type and in range.
func _read(d: Dictionary) -> bool:
	if not (d.get("version") is float) or int(d["version"]) > VERSION or int(d["version"]) < 1:
		return false
	var fresh: Dictionary = to_dict()
	for key: String in fresh:
		if key == "version" or not d.has(key):
			continue
		var value: Variant = d[key]
		var is_number: bool = fresh[key] is int or fresh[key] is float
		if is_number and value is float and is_finite(float(value)) and float(value) >= 0.0:
			set(key, value)
		elif fresh[key] is bool and value is bool:
			set(key, value)
		elif fresh[key] is String and value is String:
			set(key, value)
		elif fresh[key] is Dictionary and value is Dictionary:
			for amount: Variant in (value as Dictionary).values():
				if not (amount is float):
					return false
			set(key, value)
		elif fresh[key] is Array and value is Array:
			var list: Array[String] = []
			for item: Variant in value:
				if key != "goals_done" or not _is_position(str(item)):
					list.append(str(item))
			set(key, list)
		else:
			return false
	music = minf(music, 1.0)
	effects = minf(effects, 1.0)
	level = clampi(level, 1, Goals.LEVELS + 1)
	glide_level = mini(glide_level, 3)
	pull_level = mini(pull_level, 3)
	place = mini(place, 7)
	start_place = mini(start_place, place)
	return kites.has("patang")


## The old kind of goal id: two numbers with a dash.
static func _is_position(id: String) -> bool:
	var parts: PackedStringArray = id.split("-")
	return parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int()


func save() -> bool:
	var temporary: String = path + ".tmp"
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	return DirAccess.rename_absolute(temporary, path) == OK


## Clears the progress but keeps the settings.
func reset_progress() -> void:
	var fresh: Profile = Profile.new()
	for key: String in ["flowers", "best_distance", "best_score", "runs", "level", "goals_done", "totals", "rider", "kite", "kites", "glide_level", "pull_level", "second_chance", "knows_jump", "knows_flip", "knows_string", "place", "start_place", "daily_day", "daily_tries", "daily_best"]:
		set(key, fresh.get(key))
	save()
