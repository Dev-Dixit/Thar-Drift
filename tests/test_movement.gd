extends Check
## Unit, determinism, flip and forgiveness checks.

const DT: float = RunSim.DT

var tuning: Tuning = Tuning.load_default()
var _bad: PackedStringArray = PackedStringArray()
var _asserts: int = 0


func _initialize() -> void:
	match arg("only", "fast"):
		"determinism":
			_determinism()
		_:
			_unit()
			_flip()
			_forgiveness()
	done()


func expect(ok: bool, what: String) -> void:
	_asserts += 1
	if not ok:
		_bad.append(what)


func _run_at(seed_in: int, at: float, speed: float) -> RunSim:
	var run: RunSim = RunSim.new(seed_in, tuning)
	run.terrain.ensure(at + 260.0, at)
	run.rider.place(at, speed)
	return run


## A run on a perfectly even slope with nothing on it.
func _flat_run(slope: float, speed: float) -> RunSim:
	var run: RunSim = RunSim.new(1, tuning)
	run.terrain.elements.clear()
	for i: int in range(-100, 1500):
		run.terrain._y[i & Terrain.MASK] = float(i) * slope
		run.terrain._s[i & Terrain.MASK] = slope
	run.terrain.generated_to = 1500
	run.rider.place(0.0, speed)
	return run


func _unit() -> void:
	for key: String in tuning.ranges:
		expect(tuning.get(key) != null, "tuning has " + key)
		var entry: Dictionary = tuning.ranges[key]
		expect(float(entry["value"]) >= float(entry["min"]) and float(entry["value"]) <= float(entry["max"]), key + " in range")
	# Cruise speed on the average slope, minimum speed uphill, never above maximum.
	var run: RunSim = _flat_run(0.15, 14.0)
	for i: int in 2400:
		run.step(false, false, false)
		run.events.clear()
	expect(absf(run.rider.speed - tuning.speed_cruise) < 0.6, "cruise speed is %.1f" % run.rider.speed)
	run = _flat_run(-0.3, 19.0)
	for i: int in 900:
		run.step(false, false, false)
	expect(run.rider.speed > tuning.speed_min - 0.3, "uphill speed is %.1f" % run.rider.speed)
	run = _flat_run(0.7, 30.0)
	for i: int in 900:
		run.step(false, false, false)
	expect(run.rider.speed <= tuning.speed_max + 0.001, "top speed is %.1f" % run.rider.speed)
	# Speed is smooth on real ground when nothing is pressed. Only a touch-down
	# may change it at once, because dunes are pumped, and only so much.
	var worst: float = 0.0
	var landing: float = 0.0
	for s: int in 12:
		run = RunSim.new(s, tuning)
		run.set_calm(true)
		run.terrain.elements.clear()
		run.rider.place(10.0, 17.0)
		var last: float = run.rider.vx
		while run.rider.x < 1200.0:
			var flying: bool = run.rider.is_flying()
			run.step(false, false, false)
			run.terrain.elements.clear()
			if flying and run.rider.is_grounded():
				landing = maxf(landing, absf(run.rider.vx - last))
			else:
				worst = maxf(worst, absf(run.rider.vx - last))
			last = run.rider.vx
			run.events.clear()
	expect(worst < 1.2, "largest speed change in one step is %.2f" % worst)
	expect(landing < 8.0, "largest speed change in a landing is %.2f" % landing)
	# Crashing: a bad landing angle, a rock, and breaking rocks with two ribbons.
	run = _flat_run(0.15, 19.0)
	run.step(true, false, true)
	run.rider.angle = 2.2
	run.rider.spin = 0.0
	for i: int in 150:
		run.rider.angle = 2.2
		run.step(false, false, false)
	expect(run.rider.state == RiderSim.State.CRASH, "a bad landing crashes")
	for rich: bool in [false, true]:
		run = _flat_run(0.15, 19.0)
		var rock: Element = Element.new()
		rock.kind = Element.Kind.ROCK
		rock.x0 = 20.0
		rock.x1 = 21.6
		run.terrain.elements.append(rock)
		run.rider.boost_time = 5.0
		if rich:
			for i: int in 6:
				run.tricks.add(Tricks.Trick.FLIP)
		for i: int in 200:
			run.step(false, false, false)
		expect((run.rider.state == RiderSim.State.CRASH) != rich, "rock with ribbons %s" % rich)
	# Combo rules: ribbons multiply, then fade one by one.
	run = _flat_run(0.15, 19.0)
	run.tricks.add(Tricks.Trick.FLIP)
	run.tricks.add(Tricks.Trick.ROPE)
	run.tricks.bank(false)
	expect(run.stats.score == 320, "two tricks score %d" % run.stats.score)
	run.tricks.step(tuning.ribbon_fade + 0.01, true)
	expect(run.tricks.ribbons == 1, "ribbons fade one at a time")
	run.tricks.step(tuning.ribbon_fade + 0.01, true)
	expect(run.tricks.ribbons == 0 and run.tricks.chain_mask == 0, "the chain ends with the last ribbon")
	# Glide: quick tap in the air with a full kite, up to 6 seconds.
	run = _flat_run(0.3, 24.0)
	run.tricks.charge = 1.0
	run.step(true, false, true)
	run.step(false, true, false)
	for i: int in 40:
		run.step(false, false, false)
	run.step(true, false, true)
	for i: int in 8:
		run.step(false, false, true)
	run.step(false, true, false)
	expect(run.rider.state == RiderSim.State.GLIDE, "quick tap starts the glide")
	var glide_steps: int = 0
	while run.rider.state == RiderSim.State.GLIDE and glide_steps < 2000:
		run.step(false, false, true)
		glide_steps += 1
	expect(glide_steps * DT <= tuning.glide_time + 0.05 and glide_steps * DT > 2.5, "glide lasted %.1f s" % (glide_steps * DT))
	run = _flat_run(0.3, 24.0)
	run.step(true, false, true)
	run.step(false, true, false)
	for i: int in 40:
		run.step(false, false, false)
	run.step(true, false, true)
	run.step(false, true, false)
	expect(run.rider.state == RiderSim.State.AIR, "no glide without a full kite")
	# Second chance works exactly once.
	run = _flat_run(0.15, 19.0)
	run.second_chances = 1
	run.rider.crash(RiderSim.Fall.ROCK)
	for i: int in 200:
		run.step(false, false, false)
	expect(not run.over and run.second_chances == 0, "second chance")
	run.rider.crash(RiderSim.Fall.ROCK)
	for i: int in 200:
		run.step(false, false, false)
	expect(run.over, "second crash ends the run")
	# Day clock mapping.
	expect(Ambience.time_index(Ambience.from_clock(12.0)) == 1, "noon is day")
	expect(Ambience.time_index(Ambience.from_clock(23.0)) == 4, "23:00 is night")
	expect(Ambience.time_index(Ambience.from_clock(6.5)) == 0, "6:30 is dawn")
	_more_units()
	report("unit", _bad.is_empty(), "%d assertions%s" % [_asserts, "" if _bad.is_empty() else ", failed: " + "; ".join(_bad)])


func _more_units() -> void:
	_goal_units()
	_calm_units()
	_contrast_units()


func _goal_units() -> void:
	var goals: Goals = Goals.new()
	expect(goals.levels.size() == Goals.LEVELS, "%d goal levels" % goals.levels.size())
	var words: Dictionary = {}
	var plain: int = 0
	for level: int in range(1, Goals.LEVELS + 1):
		expect(goals.for_level(level).size() == 3, "level %d has not 3 goals" % level)
		for goal: Dictionary in goals.for_level(level):
			var id: String = "%s of level %d" % [goal["text"], level]
			expect(not words.has(goal["text"]), id + " appears twice")
			words[goal["text"]] = true
			# Every goal can be reached: a run with huge counters finishes it.
			var stats: RunStats = RunStats.new()
			if goal.has("chain"):
				stats.add_chain_mask(int(goal["chain"]))
			elif goal.has("all"):
				for name: String in goal["all"]:
					expect(stats.get(name) != null, id + " counts something unknown")
					expect(Goals.progress(goal, stats, {}) < Goals.target(goal), id + " is done with only a part")
					stats.set(name, 999999)
			else:
				expect(stats.get(goal["stat"]) != null, id + " counts something unknown")
				stats.set(goal["stat"], 999999)
				if (goal["stat"] == "distance" or goal["stat"] == "flowers") and not goal.has("without"):
					plain += 1
				if goal.has("total"):
					expect(Goals.TOTALS.has(goal["stat"]), id + " is never added up")
				if goal.has("without"):
					var broken: RunStats = RunStats.new()
					expect(broken.get(goal["without"]) != null, id + " forbids something unknown")
					broken.set(goal["stat"], 999999)
					broken.set(goal["without"], 1)
					expect(Goals.progress(goal, broken, {}) < Goals.target(goal), id + " does not mind what it forbids")
			expect(Goals.progress(goal, RunStats.new(), {}) < Goals.target(goal), id + " is done at the start")
			expect(Goals.progress(goal, stats, {}) >= Goals.target(goal), id + " cannot be done")
	expect(plain <= 15, "%d goals only count distance or marigolds" % plain)
	var profile: Profile = Profile.new()
	expect(goals.level_up(profile) == 0, "level up without goals")
	profile.goals_done = ["travel_400", "first_backflip", "marigolds_15"]
	expect(goals.level_up(profile) == 55 and profile.level == 2 and profile.goals_done.is_empty(), "level up is wrong")
	for i: int in 3:
		profile.glide_level = i
		expect(WorkshopScreen.price_of("glide", profile) > 0, "glide step %d has no price" % i)
	profile.glide_level = 3
	expect(WorkshopScreen.price_of("glide", profile) == -1, "a full upgrade can still be bought")


func _calm_units() -> void:
	# Calm mode never ends, and a second chance helps exactly once.
	var run: RunSim = RunSim.new(5, tuning)
	run.set_calm(true)
	run.rider.place(20.0, 15.0)
	for k: int in 3:
		run.rider.crash(RiderSim.Fall.ROCK)
		for i: int in 360:
			run.step(false, false, false)
			run.events.clear()
		expect(not run.over and run.rider.state != RiderSim.State.CRASH, "a calm ride ended")
	run = RunSim.new(5, tuning)
	run.second_chances = 1
	run.rider.place(20.0, 15.0)
	run.rider.crash(RiderSim.Fall.ROCK)
	for i: int in 180:
		run.step(false, false, false)
	expect(not run.over and run.second_chances == 0, "the second chance did not help")
	run.rider.crash(RiderSim.Fall.ROCK)
	for i: int in 180:
		run.step(false, false, false)
	expect(run.over, "the second chance helped twice")


## All text is at least 4.5 to 1 on the lightest thing behind its panel.
func _contrast_units() -> void:
	var palette: Palette = Palette.new()
	var lightest: Color = Color.BLACK
	for i: int in 100:
		palette.update(float(i) / 100.0, 0.0, 0.0, 0.0, 0.0)
		for k: int in [Palette.TOP, Palette.HORIZON, Palette.SUN, Palette.FAR]:
			if Style.luminance(palette.colors[k]) > Style.luminance(lightest):
				lightest = palette.colors[k]
	var pill: Color = lightest.lerp(Color(Style.PILL, 1.0), Style.PILL.a)
	var panel: Color = lightest.lerp(Color(Style.PANEL, 1.0), Style.PANEL.a)
	for entry: Array in [["cream on a pill", Style.CREAM, pill], ["marigold on a pill", Style.MARIGOLD, pill], ["cream on a panel", Style.CREAM, panel], ["soft on a panel", Style.SOFT, panel], ["marigold on a panel", Style.MARIGOLD, panel], ["ink on marigold", Style.INK, Style.MARIGOLD]]:
		var ratio: float = Style.contrast(entry[1], entry[2])
		expect(ratio >= 4.5, "%s has contrast %.1f" % [entry[0], ratio])


func _determinism() -> void:
	var prints: PackedInt64Array = PackedInt64Array()
	var inputs: PackedByteArray = PackedByteArray()
	var end: float = 0.0
	for turn: int in 2:
		var run: RunSim = RunSim.new(77, tuning)
		# A real ride with every danger, guard and duel. Falls are part of it.
		run.second_chances = 1000
		run.rider.push_off()
		var bot: Bot = Bot.new(77)
		var step: int = 0
		var value: int = 0
		while run.rider.x < 10000.0 and step < 200000:
			if turn == 0:
				bot.step(run, run.rider.x + 40.0)
				inputs.append(int(bot.pressed) | (int(bot.released) << 1) | (int(bot.held) << 2))
			var b: int = inputs[step] if step < inputs.size() else 0
			run.step(b & 1 != 0, b & 2 != 0, b & 4 != 0)
			run.events.clear()
			if step % 60 == 0:
				value = hash([value, run.fingerprint()])
			step += 1
		end = run.rider.x
		prints.append(hash([value, run.fingerprint()]))
	report("determinism", prints[0] == prints[1] and end >= 10000.0, "%d m replayed, fingerprints %x and %x" % [int(end), prints[0], prints[1]])


## Finds dune crests on real ground, jumps there and holds for one flip.
func _flip() -> void:
	var tried: int = 0
	var landed: int = 0
	var shortest: float = 99.0
	for s: int in 30:
		var probe: RunSim = _run_at(s, 40.0, 19.0)
		var at: float = 60.0
		while at < 700.0:
			probe.terrain.ensure(at + 260.0, at - 40.0)
			var crest: bool = probe.terrain.slope_at(at) <= 0.0 and probe.terrain.slope_at(at + 1.0) > 0.0
			if crest and probe.terrain.slope_at(at + 14.0) > 0.25:
				tried += 1
				var result: float = _try_flip(s, at)
				if result > 0.0:
					landed += 1
					shortest = minf(shortest, result)
				at += 40.0
			at += 1.0
	report("flip", tried >= 20 and landed == tried, "%d of %d crest jumps held one full flip and landed cleanly, shortest air time %.2f s" % [landed, tried, shortest])


func _try_flip(seed_in: int, crest: float) -> float:
	var run: RunSim = RunSim.new(seed_in, tuning)
	run.terrain.ensure(crest + 200.0, crest - 60.0)
	run.terrain.elements.clear()
	run.rider.place(crest - 1.0, tuning.speed_cruise)
	run.step(true, false, true)
	var holding: bool = true
	var air: float = 0.0
	while run.rider.state == RiderSim.State.AIR and air < 5.0:
		var release: bool = holding and run.rider._rotation > TAU - 0.75
		run.step(false, release, holding and not release)
		if release:
			holding = false
		air += DT
	return air if run.rider.state == RiderSim.State.GROUND and run.stats.flips == 1 else 0.0


func _buffer_jumps(steps_before: int) -> bool:
	# First find the exact landing step, then tap just before it.
	var land_step: int = 0
	for turn: int in 2:
		var run: RunSim = _flat_run(0.15, 19.0)
		run.step(true, false, true)
		run.step(false, true, false)
		var i: int = 0
		while run.rider.state == RiderSim.State.AIR and i < 400:
			var tap: bool = turn == 1 and i == land_step - steps_before
			var up: bool = turn == 1 and i == land_step - steps_before + 3
			run.step(tap, up, turn == 1 and i >= land_step - steps_before and i < land_step - steps_before + 3)
			i += 1
		if turn == 0:
			land_step = i
		else:
			for k: int in 3:
				run.step(false, false, false)
			return run.stats.jumps == 2 and run.rider.state == RiderSim.State.AIR
	return false


func _coyote_jumps(steps_after: int) -> bool:
	var run: RunSim = _flat_run(0.15, 19.0)
	var gap: Element = Element.new()
	gap.kind = Element.Kind.RAVINE
	gap.x0 = 10.0
	gap.x1 = 18.0
	run.terrain.elements.append(gap)
	var i: int = 0
	while run.rider.state == RiderSim.State.GROUND and i < 400:
		run.step(false, false, false)
		i += 1
	for k: int in steps_after - 1:
		run.step(false, false, false)
	run.step(true, false, true)
	return run.stats.jumps == 1


func _forgiveness() -> void:
	var buffer_ok: bool = _buffer_jumps(14) and _buffer_jumps(5) and not _buffer_jumps(17)
	var coyote_ok: bool = _coyote_jumps(10) and _coyote_jumps(4) and not _coyote_jumps(12)
	report("forgiveness", buffer_ok and coyote_ok, "jump buffer works at 117 ms and not at 142 ms: %s, coyote works at 83 ms and not at 100 ms: %s" % [buffer_ok, coyote_ok])
