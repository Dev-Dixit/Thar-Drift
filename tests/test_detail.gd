extends Check
## The detail round (DETAIL_SPEC.md): old saves here, the rest is added part by
## part: her size on the screen, her falls, and feet that stay on the ground.

const OLD_SAVE: String = "res://tests/data/save_1_0.json"
const COPY: String = "user://test_detail_save.json"

## Uphill, over a crest, down a steep slope: falls must work everywhere.
const PLACES: PackedFloat32Array = [70.0, 95.0, 120.0, 145.0, 170.0, 195.0]

var _bad: PackedStringArray = PackedStringArray()
var _rules: int = 0


func expect(ok: bool, what: String) -> void:
	_rules += 1
	if not ok:
		_bad.append(what)


func _initialize() -> void:
	_old_saves()
	_height()
	_falls()
	_feet()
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
	var calm: int = 0
	var settled: float = 1.0
	var jump: float = 0.0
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
			var before: float = camera.width
			camera.update(1.0 / 60.0, run.terrain, run.rider.x, run.rider.y, run.rider.vx)
			if run.rider.x > 5.0:
				jump = maxf(jump, 1.0 - camera.width / before)
			var part: float = CameraRig.TALL / camera.height()
			frames += 1
			if part < 0.11:
				small += 1
			calm = calm + 1 if run.rider.state == RiderSim.State.GROUND and run.rider.speed < 22.0 and not run.chaser.is_active() else 0
			if calm > 30:
				settled = minf(settled, part)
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
	var inside: int = 0
	for part: float in normal:
		inside += 1 if part >= 0.1599 and part <= 0.2005 else 0
	var share: float = 100.0 * float(inside) / float(normal.size())
	expect(share >= 99.9, "she is between 16 and 20%% for only %.1f%% of normal riding" % share)
	expect(settled >= 0.1599, "she is only %.1f%% after half a second of normal riding" % (settled * 100.0))
	expect(jump <= 0.026, "the picture jumps closer by %.1f%% in one frame" % (jump * 100.0))
	expect(fastest[0] >= 0.11, "she is only %.1f%% at top speed" % (fastest[0] * 100.0))
	expect(float(small) / float(frames) < 0.03, "she is under 11%% for %.1f%% of the ride" % (100.0 * float(small) / float(frames)))
	var close: CameraRig = CameraRig.new(tuning)
	close.aspect = 20.0 / 9.0
	close.title = 1.0
	var land: Terrain = RunSim.new(1, tuning, 0.4).terrain
	close.snap(land, 8.0, land.y_at(8.0), 0.0)
	var big: float = CameraRig.TALL / close.height()
	expect(big > 0.27 and big < 0.33, "she is %.1f%% on the title" % (big * 100.0))
	print("NOTE her height: %.1f%% in normal riding, between 16 and 20%% for %.2f%% of it, never under %.1f%% after half a second, smallest at top speed on the sand %.1f%%, title %.1f%%, under 11%% in high flights for %.1f%% of the ride, closest jump in one frame %.1f%%" % [
		middle * 100.0, share, settled * 100.0, fastest[0] * 100.0, big * 100.0, 100.0 * float(small) / float(frames), jump * 100.0])


## Every reason has a fall of its own, and landing, rock and pot three. No foot
## and no board is ever more than 5 cm inside the sand. Two falls count as
## different when her joints are far apart for a good part of the time.
func _falls() -> void:
	var tuning: Tuning = Tuning.load_default()
	var paths: Dictionary = {}
	var worst: float = 0.0
	var worst_in: String = ""
	for entry: Dictionary in Content.read("res://content/riders.json")["riders"]:
		for reason: int in range(1, RiderSim.Fall.size()):
			var kinds: int = FallBody.VARIANTS.get(reason, 0)
			expect(kinds >= (3 if reason in [RiderSim.Fall.LANDING, RiderSim.Fall.ROCK, RiderSim.Fall.POT] else 1), "%s has only %d falls" % [RiderSim.Fall.keys()[reason], kinds])
			for turn: int in kinds * (PLACES.size() if entry["id"] == "mira" else 1):
				var v: int = turn % kinds
				var place: float = PLACES[floori(float(turn) / float(kinds))]
				var land: Terrain = Terrain.new(3, tuning)
				land.ensure(400.0, 0.0)
				var events: SimEvents = SimEvents.new()
				var stats: RunStats = RunStats.new()
				var rider: RiderSim = RiderSim.new(tuning, land, events, Tricks.new(tuning, events, stats), stats)
				var view: RiderView = RiderView.new()
				view.wear(entry)
				var fall: FallBody = FallBody.new()
				fall.terrain = land
				fall.forced = v
				view.terrain = land
				view.fall = fall
				rider.x = place
				rider.vx = 20.0
				rider.speed = 20.0
				rider.y = land.y_at(rider.x) - (1.5 if reason == RiderSim.Fall.BEAM else 0.0)
				rider.state = RiderSim.State.GROUND
				for i: int in 20:
					view.update(1.0 / 60.0, rider, Vector2(rider.x, rider.y), 0.0, false)
				rider.crash(reason as RiderSim.Fall)
				var path: PackedVector2Array = PackedVector2Array()
				for i: int in int(float((FallBody.LENGTHS[reason] as Array)[v]) * 60.0) + 30:
					if i < 60:
						rider.step(1.0 / 120.0, false, false, false)
						rider.step(1.0 / 120.0, false, false, false)
						rider.fall = reason as RiderSim.Fall
					view.update(1.0 / 60.0, rider, Vector2(rider.x, rider.y), rider.angle, false)
					for k: int in FallBody.JOINTS:
						expect(fall.p[k].is_finite(), "a joint has left the world")
					for k: int in [FallBody.Joint.FOOT_B, FallBody.Joint.FOOT_F, FallBody.Joint.TAIL, FallBody.Joint.NOSE] as Array[int]:
						if reason == RiderSim.Fall.RAVINE and i < 175:
							continue
						var sole: float = (0.085 if k < FallBody.Joint.TAIL else 0.05) * view.figure_size
						var deep: float = fall.p[k].y + sole - land.y_at(fall.p[k].x)
						if deep > worst:
							worst = deep
							worst_in = "%s of %s %d of %s at %.1f s" % [FallBody.Joint.keys()[k], RiderSim.Fall.keys()[reason], v + 1, entry["id"], fall.clock]
					if i % 6 == 0:
						for k: int in [FallBody.Joint.HEAD, FallBody.Joint.FOOT_F, FallBody.Joint.HAND_F] as Array[int]:
							path.append(fall.p[k] - fall.p[FallBody.Joint.HIP])
				expect(fall.is_done(), "%s %d never ends, %s %.2f of %.2f" % [RiderSim.Fall.keys()[reason], v + 1, fall.active, fall.clock, fall.length()])
				# On the hay and in the hay she touches no sand, everywhere else she does.
				var gap: float = 9.0
				for k: int in FallBody.BODY:
					gap = minf(gap, land.y_at(fall.p[k].x) - fall.p[k].y - FallBody.RADIUS[k] * view.figure_size)
				if reason != RiderSim.Fall.CART:
					expect(gap < 0.10, "%s floats %.0f cm above the sand after %s %d at %.0f m" % [entry["id"], gap * 100.0, RiderSim.Fall.keys()[reason], v + 1, place])
				if entry["id"] == "mira" and turn < kinds:
					paths["%s %d" % [RiderSim.Fall.keys()[reason], v + 1]] = path
				view.fall = null
				fall.free()
				view.free()
	expect(worst <= 0.05, "%.0f cm inside the sand in %s" % [worst * 100.0, worst_in])
	var names: Array = paths.keys()
	var closest: float = 99.0
	var pair: String = ""
	for a: int in names.size():
		for b: int in a:
			var one: PackedVector2Array = paths[names[a]]
			var two: PackedVector2Array = paths[names[b]]
			var sum: float = 0.0
			var count: int = mini(one.size(), two.size())
			for i: int in count:
				sum += one[i].distance_to(two[i])
			if sum / float(count) < closest:
				closest = sum / float(count)
				pair = "%s and %s" % [names[a], names[b]]
	expect(closest > 0.22, "%s look the same (%.2f m apart)" % [pair, closest])
	print("NOTE falls: %d different ones, the two most alike are %s (joints %.2f m apart on average), deepest foot or board %.1f cm" % [names.size(), pair, closest, worst * 100.0])


## Feet and board while she rides.
func _feet() -> void:
	var tuning: Tuning = Tuning.load_default()
	var worst: float = 0.0
	for s: int in 4:
		var run: RunSim = RunSim.new(s, tuning, 0.4)
		var bot: Bot = Bot.new(s, 0.8)
		var view: RiderView = RiderView.new()
		view.wear(Content.read("res://content/riders.json")["riders"][s])
		view.terrain = run.terrain
		run.rider.push_off()
		var steps: int = 0
		while run.rider.x < 1500.0 and not run.over and steps < 20000:
			steps += 1
			bot.step(run, run.rider.x + 40.0)
			run.step(bot.pressed, bot.released, bot.held)
			run.events.clear()
			if steps % 2 == 1:
				continue
			view.update(1.0 / 60.0, run.rider, Vector2(run.rider.x, run.rider.y), run.rider.angle, bot.held)
			if run.rider.state != RiderSim.State.GROUND or run.rider.state_time < 0.05 or run.rider.on_water:
				continue
			for k: int in [FallBody.Joint.FOOT_B, FallBody.Joint.FOOT_F, FallBody.Joint.TAIL, FallBody.Joint.NOSE] as Array[int]:
				var at: Vector2 = view.joints[k]
				if run.terrain.ravine_at(at.x) == null and run.terrain.ravine_at(run.rider.x) == null:
					worst = maxf(worst, at.y + (0.085 * view.figure_size if k < FallBody.Joint.TAIL else 0.0) - run.terrain.y_at(at.x))
		view.free()
	expect(worst <= 0.05, "a foot or the board is %.0f cm inside the sand while riding" % (worst * 100.0))
