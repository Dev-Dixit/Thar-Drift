class_name Goals
extends RefCounted
## Twenty levels of three goals. A goal looks at one counter of the ride or at
## the total over all rides, wants several counters together, or a set of tricks
## in one chain. "without" names a counter that has to stay at 0.

const PATH: String = "res://content/goals.json"
const LEVELS: int = 20
const TOTALS: PackedStringArray = ["distance", "flowers", "flips", "ropes", "rope_metres", "walls", "awnings", "ravines", "pots", "perfects", "glide_seconds", "escapes", "score", "rocks_broken", "cuts", "duels_won", "moments"]

var levels: Array = []


func _init() -> void:
	levels = Content.read(PATH)["levels"]


func for_level(level: int) -> Array:
	return levels[level - 1] if level <= levels.size() else []


## The permanent name of a goal. Its place in the list may change, this not.
static func id_of(goal: Dictionary) -> String:
	return goal["id"]


## How many goals of the current level are finished.
func count_done(profile: Profile) -> int:
	var count: int = 0
	for goal: Dictionary in for_level(profile.level):
		count += int(profile.goals_done.has(id_of(goal)))
	return count


## How far along a goal is, from 0 to its target.
static func progress(goal: Dictionary, stats: RunStats, totals: Dictionary) -> float:
	var wanted: float = goal.get("target", 1.0)
	if goal.has("chain"):
		return 1.0 if stats != null and stats.has_chain(int(goal["chain"])) else 0.0
	if goal.has("all"):
		var wants: Dictionary = goal["all"]
		var part: float = 0.0
		for name: String in wants:
			part += minf(float(stats.get(name)) / float(wants[name]), 1.0) if stats != null else 0.0
		return floorf(part + 0.001) if part >= float(wants.size()) - 0.001 else part
	if goal.has("without") and stats != null and float(stats.get(String(goal["without"]))) > 0.0:
		return 0.0
	var stat: String = goal["stat"]
	var value: float = float(stats.get(stat)) if stats != null else 0.0
	if goal.get("total", false):
		value += float(totals.get(stat, 0.0))
	return minf(value, wanted)


static func target(goal: Dictionary) -> float:
	if goal.has("all"):
		return float((goal["all"] as Dictionary).size())
	return 1.0 if goal.has("chain") else float(goal["target"])


## Marks newly finished goals and returns their indexes.
func check(profile: Profile, stats: RunStats) -> PackedInt32Array:
	var fresh: PackedInt32Array = PackedInt32Array()
	var list: Array = for_level(profile.level)
	for i: int in list.size():
		var id: String = id_of(list[i])
		if profile.goals_done.has(id):
			continue
		if progress(list[i], stats, profile.totals) >= target(list[i]):
			profile.goals_done.append(id)
			fresh.append(i)
	return fresh


## Adds the run to the totals. Call once, when the run has ended.
func bank(profile: Profile, stats: RunStats) -> void:
	for stat: String in TOTALS:
		profile.totals[stat] = float(profile.totals.get(stat, 0.0)) + float(stats.get(stat))


## Moves on when all three are done. Returns the marigolds earned, or 0.
func level_up(profile: Profile) -> int:
	if profile.level > LEVELS or count_done(profile) < 3:
		return 0
	var reward: int = 40 + profile.level * 15
	profile.level += 1
	profile.goals_done.clear()
	profile.flowers += reward
	return reward
