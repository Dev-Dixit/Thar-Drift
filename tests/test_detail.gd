extends Check
## The detail round (DETAIL_SPEC.md): old saves here, the rest is added part by
## part: her size on the screen, her falls, and feet that stay on the ground.

const OLD_SAVE: String = "res://tests/data/save_1_0.json"
const COPY: String = "user://test_detail_save.json"

var _bad: PackedStringArray = PackedStringArray()
var _rules: int = 0


func expect(ok: bool, what: String) -> void:
	_rules += 1
	if not ok:
		_bad.append(what)


func _initialize() -> void:
	_old_saves()
	_height()
	report("detail", _bad.is_empty(), "%d rules hold%s" % [_rules, "" if _bad.is_empty() else ", broken: " + "; ".join(_bad)])
	done()


## A save that version 1.0 really wrote keeps everything except goals that
## were ticked under their old numbers.
func _old_saves() -> void:
	var goals: Goals = Goals.new()
	var text: String = FileAccess.get_file_as_string(OLD_SAVE)
	var old: Dictionary = JSON.parse_string(text)
	expect((old["goals_done"] as Array).size() > 0, "the old save has no finished goal to drop")
	for case: int in 2:
		if case == 1:
			# What the owner had: level 2 with the third goal ticked.
			old["level"] = 2.0
			old["goals_done"] = ["2-2"]
		var file: FileAccess = FileAccess.open(COPY, FileAccess.WRITE)
		file.store_string(JSON.stringify(old))
		file.close()
		var p: Profile = Profile.load_from(COPY)
		expect(not p.was_reset, "the old save was thrown away")
		for key: String in old:
			if key != "version" and key != "goals_done":
				expect(str(JSON.parse_string(JSON.stringify(p.get(key)))) == str(old[key]), "%s was %s and is %s now" % [key, old[key], p.get(key)])
		expect(p.goals_done.is_empty() and goals.count_done(p) == 0, "goals nobody did are ticked: %s" % str(p.goals_done))
		expect(goals.level_up(p) == 0, "a level for nothing")
		# From here on goals are kept, also over a restart.
		var first: String = Goals.id_of(goals.for_level(p.level)[0])
		p.goals_done.append(first)
		expect(p.save() and Profile.load_from(COPY).goals_done == [first], "a finished goal is lost after a restart")
		expect(int(JSON.parse_string(FileAccess.get_file_as_string(COPY))["version"]) == 2, "the save has not become version 2")
	DirAccess.remove_absolute(COPY)
	var seen: Dictionary = {}
	for level: int in range(1, Goals.LEVELS + 1):
		for goal: Dictionary in goals.for_level(level):
			expect(goal.has("id") and not seen.has(goal["id"]) and not Profile._is_position(goal["id"]), "%s has no name of its own" % goal["text"])
			seen[goal["id"]] = true


## How big she is on a 20:9 phone, over whole rides. Normal riding is 16 to 20
## percent of the height, at top speed on the sand never less than 11.
func _height() -> void:
	var tuning: Tuning = Tuning.load_default()
	var normal: PackedFloat32Array = PackedFloat32Array()
	var fastest: PackedFloat32Array = PackedFloat32Array()
	var small: int = 0
	var frames: int = 0
	for s: int in 14:
		var run: RunSim = RunSim.new(s, tuning, 0.4)
		var bot: Bot = Bot.new(s, 0.8)
		var camera: CameraRig = CameraRig.new(tuning)
		camera.aspect = 20.0 / 9.0
		camera.snap(run.terrain, 0.0, run.rider.y, 0.0)
		run.rider.push_off()
		var steps: int = 0
		while run.rider.x < 3000.0 and not run.over and steps < 40000:
			steps += 1
			bot.step(run, camera.right())
			run.step(bot.pressed, bot.released, bot.held)
			run.events.clear()
			if steps % 2 == 1:
				continue
			camera.follow_chase(1.0 / 60.0, run.chaser.is_active())
			camera.update(1.0 / 60.0, run.terrain, run.rider.x, run.rider.y, run.rider.vx)
			var part: float = CameraRig.TALL / camera.height()
			frames += 1
			if part < 0.11:
				small += 1
			if run.rider.state != RiderSim.State.GROUND:
				continue
			if run.rider.speed < 22.0:
				normal.append(part)
			elif run.rider.speed > 28.0 and run.rider.state_time > 0.3:
				fastest.append(part)
	normal.sort()
	fastest.sort()
	var middle: float = normal[normal.size() / 2]
	expect(middle >= 0.16 and middle <= 0.20, "she is %.1f%% of the height in normal riding" % (middle * 100.0))
	expect(fastest[0] >= 0.11, "she is only %.1f%% at top speed" % (fastest[0] * 100.0))
	expect(float(small) / float(frames) < 0.03, "she is under 11%% for %.1f%% of the ride" % (100.0 * float(small) / float(frames)))
	var close: CameraRig = CameraRig.new(tuning)
	close.aspect = 20.0 / 9.0
	close.title = 1.0
	var land: Terrain = RunSim.new(1, tuning, 0.4).terrain
	close.snap(land, 8.0, land.y_at(8.0), 0.0)
	var big: float = CameraRig.TALL / close.height()
	expect(big > 0.27 and big < 0.33, "she is %.1f%% on the title" % (big * 100.0))
	print("NOTE her height: %.1f%% in normal riding (from %.1f to %.1f), smallest at top speed on the sand %.1f%%, title %.1f%%, under 11%% in high flights for %.1f%% of the ride" % [
		middle * 100.0, normal[normal.size() / 10] * 100.0, normal[normal.size() * 9 / 10] * 100.0, fastest[0] * 100.0, big * 100.0, 100.0 * float(small) / float(frames)])
