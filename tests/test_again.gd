extends Check
## Reasons to ride again: the journey, the daily ride with its ghost, what
## each rider can do, and the line that says what was nearly reached.

var tuning: Tuning = Tuning.load_default()
var journey: Journey = Journey.new()
var riders: Array = Content.read("res://content/riders.json")["riders"]
var _bad: PackedStringArray = PackedStringArray()
var _rules: int = 0


func expect(ok: bool, what: String) -> void:
	_rules += 1
	if not ok:
		_bad.append(what)


func _initialize() -> void:
	_journey()
	_daily()
	_riders()
	_routes()
	_nearly()
	report("again", _bad.is_empty(), "%d rules hold%s" % [_rules, "" if _bad.is_empty() else ", broken: " + "; ".join(_bad)])
	done()


func _had(run: RunSim, type: SimEvents.Type) -> bool:
	for i: int in run.events.count:
		if run.events.types[i] == type:
			return true
	return false


func _flat(slope: float, speed: float, rider: int = 0) -> RunSim:
	var run: RunSim = RunSim.new(1, tuning)
	run.terrain.elements.clear()
	run.terrain.postpone_moments()
	for i: int in range(0, Terrain.RING):
		run.terrain._y[i] = float(i) * slope
		run.terrain._s[i] = slope
	run.terrain.generated_to = Terrain.RING - 1
	run.set_rider(riders[rider])
	run.rider.place(100.0, speed)
	return run


func _journey() -> void:
	expect(journey.count() == 8, "%d places" % journey.count())
	for i: int in journey.count():
		expect(i == 0 or journey.leg(i - 1) >= 500.0 and journey.leg(i - 1) <= 1800.0, "place %d is too near or too far" % i)
		expect(journey.place_at(journey.metres(i)) == i and journey.place_at(journey.metres(i) + 10.0) == i, "place_at %d" % i)
	for from: int in 3:
		var run: RunSim = RunSim.new(4 + from, tuning, 0.3, -1, PackedStringArray(), int(journey.places[from]["region"]))
		run.set_journey(journey, from)
		expect(run.terrain.region_at(50.0) == int(journey.places[from]["region"]), "a ride from place %d begins in another land" % from)
		var at: float = journey.leg(from)
		run.rider.place(at - 30.0, 22.0)
		run.terrain.ensure(at + 300.0, at - 30.0)
		run.rider.place(at - 30.0, 22.0)
		run.rider.safe_time = 9.0
		var reached: int = -1
		for i: int in 400:
			run.step(false, false, false)
			for k: int in run.events.count:
				if run.events.types[k] == SimEvents.Type.PLACE:
					reached = int(run.events.values[k])
			run.events.clear()
		expect(reached == from + 1 and run.stats.places == 1, "place %d is not reached from %d" % [from + 1, from])
	var town: RunSim = RunSim.new(9, tuning)
	town.set_journey(journey, 1)
	town.terrain.ensure(900.0, 0.0)
	var first: int = -1
	for e: Element in town.terrain.elements:
		if e.kind == Element.Kind.MOMENT and first < 0:
			first = e.variant
	expect(first == MomentSim.ROOFTOPS, "the Blue Town does not begin with its rooftops")


## The track must not depend on how it is ridden.
func _daily() -> void:
	expect(Daily.seed_of("2026-01-14") == Daily.seed_of("2026-01-14") and Daily.seed_of("2026-01-14") != Daily.seed_of("2026-01-15"), "the seed of a day")
	var seeds: Dictionary = {}
	for i: int in 365:
		seeds[Daily.seed_of("day %d" % i)] = true
	expect(seeds.size() >= 364, "days share a track")
	var tracks: Array = []
	for skill: float in [0.0, 1.0]:
		var run: RunSim = RunSim.new(Daily.seed_of("2026-01-14"), tuning, 0.3)
		run.second_chances = 99
		run.rider.place(3.0, 13.0)
		var bot: Bot = Bot.new(int(skill * 7.0) + 1, skill)
		while run.rider.x < 2600.0 and run.time < 400.0:
			bot.step(run, run.rider.x + 45.0)
			run.step(bot.pressed, bot.released, bot.held)
			run.events.clear()
		var heights: PackedFloat32Array = PackedFloat32Array()
		for i: int in 200:
			heights.append(run.terrain.y_at(2600.0 + float(i)))
		tracks.append(heights)
	expect(tracks[0] == tracks[1], "the same day gives two players different tracks")
	# A ghost survives being saved, and a broken file is ignored.
	var daily: Daily = Daily.new()
	daily.day = "2026-01-14"
	daily.begin()
	var ride: RunSim = RunSim.new(3, tuning)
	ride.rider.place(3.0, 13.0)
	for i: int in 600:
		daily.write(ride.rider)
		ride.step(false, false, false)
	daily.keep()
	var path: String = "user://test_ghost.bin"
	expect(daily.save(path), "the ghost is not saved")
	var again: Daily = Daily.new()
	again.day = "2026-01-14"
	again.load_ghost(path)
	expect(again.ghost == daily.ghost and again.ghost.size() == 50 * Daily.SIZE, "the ghost has changed")
	var pose: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0])
	expect(again.pose(2.0, pose) and pose[0] > 20.0 and pose[0] < 70.0, "the ghost is at %.1f m" % pose[0])
	expect(not again.pose(20.0, pose), "the ghost never ends")
	again.day = "2026-01-15"
	again.load_ghost(path)
	expect(again.ghost.is_empty(), "yesterday's ghost rides today")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("not a ghost at all, only some words")
	file.close()
	again.load_ghost(path)
	expect(again.ghost.is_empty(), "a broken ghost was read")
	DirAccess.remove_absolute(path)


func _riders() -> void:
	# Only Dadi differs in a number, everything else is an ability.
	for entry: Dictionary in riders:
		var run: RunSim = _flat(0.15, 20.0, riders.find(entry))
		expect(run.rider.speed_factor == 1.0 and run.rider.jump_factor == 1.0, "%s has percentages" % entry["name"])
		expect((run.rider.flip_factor < 1.0) == (entry["id"] == "dadi"), "%s and the flips" % entry["name"])
	# Mira cuts from a distance where Kabir misses, and is not caught more easily.
	var far: PackedInt32Array = PackedInt32Array()
	for who: int in 2:
		var run: RunSim = _flat(0.15, 20.0, who)
		far.append(roundi(run.rider.cut_reach() * 100.0))
	expect(far[0] >= far[1] + 30, "Mira cuts at %d cm, Kabir at %d" % [far[0], far[1]])
	# Kabir: landing on the beat is a burst, landing between beats is not.
	var gains: PackedFloat32Array = PackedFloat32Array()
	for off: float in [0.0, 0.5]:
		var run: RunSim = _flat(0.15, 20.0, 1)
		run.step(true, false, false)
		var twin: RunSim = _flat(0.15, 20.0, 1)
		twin.step(true, false, false)
		var steps: int = 0
		while twin.rider.is_flying():
			twin.step(false, false, false)
			steps += 1
		run.rider.hear_beat((off + 4.0) * 1.1 - float(steps) / 120.0, 1.1)
		var hit: bool = false
		for i: int in steps + 3:
			run.step(false, false, false)
		hit = _had(run, SimEvents.Type.BEAT)
		expect(hit == (off == 0.0) and run.stats.beats == int(off == 0.0), "the drum beat, %.1f off" % off)
		gains.append(run.rider.speed)
	expect(gains[0] > gains[1] + 3.0, "the beat gives no speed")
	# Tara: one tap in the air is one more jump. Nobody else can.
	for who: int in [0, 2]:
		var run: RunSim = _flat(0.15, 20.0, who)
		run.step(true, false, true)
		run.step(false, true, false)
		for tapped: int in 2:
			for i: int in 45:
				run.step(false, false, false)
			run.step(true, false, true)
			for i: int in 5:
				run.step(false, false, true)
			run.step(false, true, false)
		expect(run.stats.air_jumps == (1 if who == 2 else 0), "%s jumped %d times in the air" % [riders[who]["name"], run.stats.air_jumps])
	# Dadi rides through a rock without a ribbon. Mira falls.
	for who: int in [0, 3]:
		var run: RunSim = _flat(0.15, 20.0, who)
		var rock: Element = run.terrain._new_element(Element.Kind.ROCK, 120.0, 122.0)
		rock.h = 1.2
		for i: int in 240:
			run.step(false, false, false)
		expect((run.rider.state == RiderSim.State.CRASH) == (who == 0) and run.stats.smashes == int(who == 3), "%s and the rock" % riders[who]["name"])


## The high road counts from its start to its end, the low road never does.
func _routes() -> void:
	var high: int = 0
	var low: int = 0
	for s: int in 24:
		var run: RunSim = RunSim.new(s, tuning, 0.3, -1, PackedStringArray(["go_lip", "route_roofs"]))
		run.rider.place(3.0, 13.0)
		var bot: Bot = Bot.new(s)
		while run.rider.x < 620.0 and run.rider.state != RiderSim.State.CRASH:
			bot.step(run, run.rider.x + 45.0)
			run.step(bot.pressed, bot.released, bot.held)
			run.events.clear()
		high += run.stats.high_routes
		run = RunSim.new(s, tuning, 0.3, -1, PackedStringArray(["go_lip", "route_roofs"]))
		run.rider.place(3.0, 13.0)
		while run.rider.x < 480.0 and run.rider.state != RiderSim.State.CRASH:
			run.step(false, false, false)
			run.events.clear()
		low += run.stats.high_routes
	expect(high >= 1 and low == 0, "the high road was ridden %d times, and %d times from below" % [high, low])


func _nearly() -> void:
	var goals: Goals = Goals.new()
	var profile: Profile = Profile.new()
	profile.goals_done = ["travel_400", "first_backflip", "marigolds_15"]
	var run: RunSim = _flat(0.15, 20.0)
	run.set_journey(journey, 0)
	run.stats.distance = 640.0
	expect(Nearly.line(run, profile, goals, journey, 0.0) == "Only 60 m from the Blue Town", "nearly the Blue Town: " + Nearly.line(run, profile, goals, journey, 0.0))
	expect(Nearly.line(run, profile, goals, journey, 650.0).contains("best ride"), "nearly the best ride")
	profile.goals_done.clear()
	run.stats.distance = 100.0
	run.stats.flowers = 14
	expect(Nearly.line(run, profile, goals, journey, 0.0).begins_with("14 of 15"), "nearly a goal: " + Nearly.line(run, profile, goals, journey, 0.0))
	profile.place = 7
	profile.level = 21
	run.on_journey = false
	for metres: int in range(0, 5000, 37):
		run.stats.distance = float(metres)
		expect(Nearly.line(run, profile, goals, journey, 0.0) != "", "nothing nearly reached at %d m" % metres)
