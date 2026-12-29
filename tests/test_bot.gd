extends Check
## The bot plays 100 seeds. The first 50 runs also collect what was seen.

const GOAL: float = 2000.0
const RUNS: int = 100


func _initialize() -> void:
	var tuning: Tuning = Tuning.load_default()
	var reached: int = 0
	var falls: Dictionary = {}
	var seen: Dictionary = {}
	var shortest_view: float = 99.0
	var launches: int = 0
	var speed_sum: float = 0.0
	for s: int in RUNS:
		var start_rng: RandomNumberGenerator = RandomNumberGenerator.new()
		start_rng.seed = s
		var run: RunSim = RunSim.new(s, tuning, start_rng.randf())
		var bot: Bot = Bot.new(s)
		var camera: CameraRig = CameraRig.new(tuning)
		camera.aspect = float(arg("aspect", str(20.0 / 9.0)))
		camera.snap(run.terrain, 0.0, run.rider.y, 0.0)
		run.rider.push_off()
		var first_seen: Dictionary = {}
		var steps: int = 0
		while not run.over and run.rider.x < GOAL and steps < 40000:
			bot.step(run, camera.right())
			run.step(bot.pressed, bot.released, bot.held)
			for i: int in run.events.count:
				if run.events.types[i] == SimEvents.Type.LAUNCH:
					launches += 1
			run.events.clear()
			steps += 1
			if steps % 2 == 0:
				camera.follow(1.0 / 60.0, run)
				camera.update(1.0 / 60.0, run.terrain, run.rider.x, run.rider.y, run.rider.vx)
				shortest_view = minf(shortest_view, _watch(run, camera, first_seen))
			if s < 50 and steps % 30 == 0:
				_note(run, camera, seen)
		if run.rider.x >= GOAL:
			reached += 1
		else:
			var why: String = RiderSim.Fall.keys()[run.rider.fall]
			falls[why] = int(falls.get(why, 0)) + 1
		speed_sum += run.rider.x / run.time
	if arg("aspect", "") != "":
		# Tablets and very wide phones get the same warning. Steps are 1/120 s,
		# the small margin is only for adding them up.
		report("shapes", shortest_view >= 1.2 - 0.001, "shortest warning %.2f s at %.2f : 1" % [shortest_view, float(arg("aspect", "2"))])
		done()
		return
	report("bot", reached >= 55 and shortest_view >= 1.2, "%d of %d seeds reached %d m, falls %s, average %.1f m/s, %d natural launches, shortest warning %.2f s" % [
		reached, RUNS, int(GOAL), falls, speed_sum / RUNS, launches, shortest_view])
	var missing: PackedStringArray = PackedStringArray()
	for name: String in _wanted():
		if not seen.has(name):
			missing.append(name)
	report("variety", missing.is_empty(), "%d of %d kinds seen in 50 runs%s" % [
		_wanted().size() - missing.size(), _wanted().size(), "" if missing.is_empty() else ", missing " + ", ".join(missing)])
	done()


func _wanted() -> PackedStringArray:
	var all: PackedStringArray = PackedStringArray(["region 0", "region 1", "region 2", "chaser"])
	for name: String in Element.SCORABLE_NAMES:
		all.append(name)
	for name: String in Ambience.TIME_NAMES:
		all.append("time " + name)
	for name: String in Ambience.WEATHER_NAMES:
		all.append("weather " + name)
	return all


func _note(run: RunSim, camera: CameraRig, seen: Dictionary) -> void:
	seen["region %d" % run.region()] = true
	seen["time " + Ambience.TIME_NAMES[Ambience.time_index(run.ambience.day_time)]] = true
	seen["weather " + Ambience.WEATHER_NAMES[run.ambience.weather]] = true
	if run.chaser.state == ChaserSim.State.CHASE:
		seen["chaser"] = true
	for e: Element in run.terrain.elements:
		if e.x0 < camera.right() and e.x1 > camera.left():
			seen[Element.SCORABLE_NAMES[e.kind]] = true


## Returns the shortest time an obstacle was on screen before she reached it.
func _watch(run: RunSim, camera: CameraRig, first_seen: Dictionary) -> float:
	var shortest: float = 99.0
	for e: Element in run.terrain.elements:
		if e.x0 > camera.right() + 3.0:
			break
		if not e.is_hazard():
			continue
		var y: float = run.terrain.y_at(e.x0)
		if not first_seen.has(e.id):
			# The picture leans, so its corners count and not a box around it.
			if camera.sees(Vector2(e.x0, y)):
				first_seen[e.id] = run.time
			elif run.rider.x > e.x0:
				first_seen[e.id] = -1.0
				return 0.0
		elif float(first_seen[e.id]) >= 0.0 and run.rider.x >= e.x0:
			shortest = minf(shortest, run.time - float(first_seen[e.id]))
			first_seen[e.id] = -1.0
	return shortest
