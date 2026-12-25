extends Check
## The rules of the upgrade that numbers in the fun report cannot show: lips,
## split routes, the first minute, prices, landings, guard habits, kite fights.

const DT: float = RunSim.DT

var tuning: Tuning = Tuning.load_default()
var _bad: PackedStringArray = PackedStringArray()
var _count: int = 0


func _initialize() -> void:
	_pieces()
	_routes()
	_first_minute()
	_prices()
	_landings()
	_guards()
	_strings()
	_duels()
	_moment_rhythm()
	_moment_rides()
	_moment_rules()
	_calm()
	report("moments", _bad.is_empty(), "%d rules hold%s" % [_count - _bad.size(), "" if _bad.is_empty() else ", broken: " + "; ".join(_bad)])
	done()


func expect(ok: bool, what: String) -> void:
	_count += 1
	if not ok:
		_bad.append(what)


## An even slope with nothing on it.
func _flat(slope: float, speed: float) -> RunSim:
	var run: RunSim = RunSim.new(1, tuning)
	run.terrain.elements.clear()
	for i: int in range(-100, 1500):
		run.terrain._y[i & Terrain.MASK] = float(i) * slope
		run.terrain._s[i & Terrain.MASK] = slope
	run.terrain.generated_to = 1500
	run.rider.place(0.0, speed)
	return run


func _had(run: RunSim, type: SimEvents.Type) -> bool:
	for i: int in run.events.count:
		if run.events.types[i] == type:
			return true
	return false


func _pieces() -> void:
	var data: Dictionary = Content.read(Terrain.PIECES_PATH)
	var lips: int = 0
	for piece: Dictionary in data["pieces"]:
		lips += 1 if piece.has("lips") and not piece.has("group") else 0
	expect(lips >= 6, "%d lip pieces" % lips)
	var openings: Dictionary = {}
	for list: Array in data["openings"]:
		openings[str(list)] = true
	expect(openings.size() >= 5, "%d openings" % openings.size())


func _routes() -> void:
	var widest: float = 0.0
	var shortest: float = 1.0e9
	var longest: float = 0.0
	var first_post: float = 1.0e9
	var duel_low: float = 1.0e9
	var duel_high: float = 0.0
	for s: int in 60:
		var terrain: Terrain = Terrain.new(s, tuning)
		var x: float = 0.0
		var last: float = 0.0
		var last_duel: float = 0.0
		var seen: int = 0
		while x < 8000.0:
			terrain.ensure(x + 300.0, x)
			for r: Vector2 in terrain.routes:
				if r.x > last:
					widest = maxf(widest, r.x - last)
					shortest = minf(shortest, r.y - r.x)
					longest = maxf(longest, r.y - r.x)
					last = r.x
			for e: Element in terrain.elements:
				if e.id <= seen:
					continue
				if e.kind == Element.Kind.POST:
					first_post = minf(first_post, e.x0)
				elif e.kind == Element.Kind.DUEL:
					duel_low = minf(duel_low, e.x0 - last_duel)
					duel_high = maxf(duel_high, e.x0 - last_duel)
					last_duel = e.x0
			for e: Element in terrain.elements:
				seen = maxi(seen, e.id)
			x += 50.0
	expect(widest <= 400.0, "%d m without a new split route" % int(widest))
	expect(shortest >= 100.0 and longest <= 250.0, "routes of %d to %d m" % [int(shortest), int(longest)])
	expect(first_post >= 900.0 and first_post < 1300.0, "first guard at %d m" % int(first_post))
	expect(duel_low >= 1400.0 and duel_high <= 2060.0, "duels every %d to %d m" % [int(duel_low), int(duel_high)])


## Every opening, ridden from the title without touching the screen.
func _first_minute() -> void:
	var data: Dictionary = Content.read(Terrain.PIECES_PATH)
	var worst: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0])
	for k: int in (data["openings"] as Array).size():
		var run: RunSim = RunSim.new(k, tuning, 0.4, -1, PackedStringArray(data["openings"][k]))
		run.second_chances = 99
		run.rider.push_off()
		var times: PackedFloat32Array = PackedFloat32Array([99, 99, 99, 99])
		while run.time < 60.0:
			run.step(false, false, false)
			if _had(run, SimEvents.Type.LAUNCH):
				times[0] = minf(times[0], run.time)
			run.events.clear()
			for e: Element in run.terrain.elements:
				if e.x0 > run.rider.x:
					break
				if e.kind == Element.Kind.ROPE or e.kind == Element.Kind.AWNING:
					times[1] = minf(times[1], run.time)
				elif e.kind == Element.Kind.RIVAL:
					times[2] = minf(times[2], run.time)
			for r: Vector2 in run.terrain.routes:
				if run.rider.x > r.x:
					times[3] = minf(times[3], run.time)
		for i: int in 4:
			worst[i] = maxf(worst[i], times[i])
	expect(worst[0] <= 6.0, "first launch after %.1f s" % worst[0])
	expect(worst[1] <= 15.0, "first rope or awning after %.1f s" % worst[1])
	expect(worst[2] <= 30.0, "first rival after %.1f s" % worst[2])
	expect(worst[3] <= 45.0, "first split route after %.1f s" % worst[3])


func _add(run: RunSim, kind: Element.Kind, x0: float, x1: float, h: float = 1.0) -> Element:
	var e: Element = Element.new()
	e.kind = kind
	e.x0 = x0
	e.x1 = x1
	e.h = h
	run.terrain.elements.append(e)
	return e


func _prices() -> void:
	# Two ribbons buy a way through, fewer do not, and boost alone never helps.
	for ribbons: int in [0, 1, 2, 5]:
		for kind: Element.Kind in [Element.Kind.ROCK, Element.Kind.POT, Element.Kind.CART] as Array[Element.Kind]:
			var run: RunSim = _flat(0.15, 19.0)
			_add(run, kind, 20.0, 21.6)
			for i: int in ribbons:
				run.tricks.add(Tricks.Trick.FLIP)
			run.rider.boost_time = 5.0
			for i: int in 160:
				run.step(false, false, false)
			var fell: bool = run.rider.state == RiderSim.State.CRASH
			expect(fell == (ribbons < 2), "%s with %d ribbons" % [Element.Kind.keys()[kind], ribbons])
			if ribbons == 5:
				expect(run.stats.ribbons_spent == 2 and run.tricks.ribbons <= 3, "a broken %s costs 2 ribbons" % Element.Kind.keys()[kind])
	# A low beam: safe on the sand, not in a jump.
	for jump: bool in [false, true]:
		var run: RunSim = _flat(0.15, 19.0)
		_add(run, Element.Kind.BEAM, 26.0, 26.7, 2.45)
		var beam: bool = false
		for i: int in 200:
			run.step(jump and i == 80, false, false)
			beam = beam or _had(run, SimEvents.Type.BEAM)
			run.events.clear()
		expect((run.rider.state == RiderSim.State.CRASH) == jump and beam != jump, "beam with jump %s" % jump)
	# Crumbling ground holds for a moment, not for the whole way.
	for jump: bool in [false, true]:
		var run: RunSim = _flat(0.15, 19.0)
		_add(run, Element.Kind.CRUMBLE, 20.0, 44.0)
		for i: int in 420:
			run.step(jump and run.rider.x > 27.0 and run.stats.jumps == 0, false, false)
		expect((run.rider.state == RiderSim.State.CRASH) != jump and (not jump or run.stats.crumbles == 1), "crumbling ground with jump %s" % jump)
	# Close over a rock counts, far over it does not.
	var near: int = 0
	for at: int in range(4, 60, 4):
		var run: RunSim = _flat(0.15, 19.0)
		_add(run, Element.Kind.ROCK, 20.0, 21.6)
		for i: int in 200:
			run.step(i == at, false, false)
		near += run.stats.near_misses
		expect(run.stats.near_misses == 0 or run.rider.state != RiderSim.State.CRASH, "near miss and crash")
	expect(near > 0 and near < 8, "%d of 14 jumps were near misses" % near)


func _landings() -> void:
	for entry: Array in [[4.0, SimEvents.Type.LAND_PERFECT], [18.0, SimEvents.Type.LAND_CLEAN], [30.0, SimEvents.Type.LAND_SLOPPY], [42.0, SimEvents.Type.CRASH]]:
		var run: RunSim = _flat(0.15, 19.0)
		run.tricks.add(Tricks.Trick.FLIP)
		run.tricks.add(Tricks.Trick.ROPE)
		run.step(true, false, false)
		var found: bool = false
		var speed: float = 0.0
		for i: int in 200:
			run.rider.angle = atan(0.15) + deg_to_rad(float(entry[0]))
			run.rider.spin = 0.0
			speed = run.rider.vx
			run.events.clear()
			run.step(false, false, false)
			if not run.rider.is_flying():
				found = _had(run, entry[1])
				break
		expect(found, "landing %d degrees off" % int(entry[0]))
		if int(entry[0]) == 30:
			expect(run.tricks.ribbons == 0 and run.stats.score == 0 and run.rider.speed < speed * 0.85 and run.rider.state == RiderSim.State.GROUND, "a sloppy landing keeps too much")
		if int(entry[0]) == 42:
			expect(run.stats.score == 0 and run.tricks.pending == 0, "a crash banked the points")
	# Downhill pays, flat sand costs.
	var gain: PackedFloat32Array = PackedFloat32Array()
	for slope: float in [0.5, 0.0]:
		var run: RunSim = _flat(slope, 22.0)
		run.step(true, false, false)
		var before: float = 0.0
		while run.rider.is_flying():
			before = run.rider.vx
			run.step(false, false, false)
		gain.append(run.rider.speed * cos(run.rider.angle) - before)
	expect(gain[0] > 1.5 and gain[1] < -0.5, "pumping gives %.1f downhill and %.1f on the flat" % [gain[0], gain[1]])


func _guards() -> void:
	# The lasso takes speed on the sand and misses her in the air.
	for jump: bool in [false, true]:
		var run: RunSim = _flat(0.15, 21.0)
		run.chaser.start(run.rider, ChaserSim.Habit.LASSO)
		var result: int = 0
		for i: int in 1500:
			run.step(jump and run.chaser.noose() > 0.2 and run.rider.is_grounded(), false, false)
			if _had(run, SimEvents.Type.LASSO_HIT):
				result = 1
			elif _had(run, SimEvents.Type.LASSO_MISS):
				result = 2
			run.events.clear()
			if result != 0:
				break
		expect(result == (2 if jump else 1), "lasso with jump %s gave %d" % [jump, result])
	# The short cut puts him in front, in plain sight, to be jumped over.
	for jump: bool in [false, true]:
		var run: RunSim = _flat(0.15, 21.0)
		run.chaser.start(run.rider, ChaserSim.Habit.SHORTCUT)
		var warning: float = 0.0
		var passed: bool = false
		for i: int in 2400:
			var gap: float = run.chaser.x - run.rider.x
			run.step(jump and run.chaser.ahead and gap < 5.5 and run.rider.is_grounded(), false, false)
			if _had(run, SimEvents.Type.SHORTCUT):
				warning = run.time
			if _had(run, SimEvents.Type.SHORTCUT_PASSED):
				passed = true
			run.events.clear()
			if passed or run.rider.state == RiderSim.State.CRASH:
				warning = run.time - warning
				break
		expect(passed == jump and warning > 1.2, "short cut with jump %s, warning %.1f s" % [jump, warning])
	var run: RunSim = _flat(0.15, 21.0)
	run.chaser.start(run.rider, ChaserSim.Habit.PAIR)
	for i: int in 500:
		run.step(false, false, false)
	expect(run.chaser.has_second(), "the second rider did not come")


func _rival(run: RunSim, at: float, mood: Element.Mood) -> Element:
	var e: Element = _add(run, Element.Kind.RIVAL, at - 11.6, at + 1.5, 3.7)
	e.mood = mood
	e.hand = Vector2(at, run.terrain.y_at(at) - e.h)
	e.kite = Terrain.rival_kite(e, 0.0)
	return e


func _strings() -> void:
	for mood: Element.Mood in [Element.Mood.STILL, Element.Mood.SWAY, Element.Mood.HUNTER] as Array[Element.Mood]:
		# On the sand: nothing happens, at any moment of its movement.
		for wait: int in 6:
			var run: RunSim = _flat(0.15, 21.0)
			var e: Element = _rival(run, 40.0 + 4.0 * float(wait), mood)
			run.tricks.add(Tricks.Trick.FLIP)
			for i: int in 420:
				run.step(false, false, false)
			expect(run.stats.cuts == 0 and run.stats.snaps == 0 and not e.cut, "string touched on the sand, kind %d" % mood)
		# In the air: a flip cuts, anything else costs all ribbons.
		for flip: bool in [false, true]:
			var hit: int = 0
			for start: int in range(40, 200, 8):
				var run: RunSim = _flat(0.35, 21.0)
				_rival(run, 40.0, mood)
				for i: int in 300:
					if i == start:
						for k: int in 3:
							run.tricks.add(Tricks.Trick.FLIP)
					run.step(i == start, i == start + 110, flip and i >= start and i < start + 110)
					if run.stats.cuts + run.stats.snaps > 0:
						break
				if run.stats.cuts + run.stats.snaps == 0:
					continue
				hit += 1
				expect(run.stats.cuts == 0 or flip, "cut without a flip")
				if run.stats.snaps > 0:
					expect(run.tricks.ribbons == 0 and run.rider.state != RiderSim.State.CRASH, "a snap must take the ribbons and nothing else")
				else:
					expect(run.tricks.ribbons >= 5, "%d ribbons after a cut" % run.tricks.ribbons) # must give 2 ribbons")
			expect(hit >= 3, "kind %d met only %d times" % [mood, hit])


## Runs with a duel right after the start: the bot wins some of them, and one
## who never touches the screen loses in time, and only the duel.
func _duels() -> void:
	var won: int = 0
	var worst_left: float = 99.0
	for s: int in 30:
		var run: RunSim = RunSim.new(s, tuning)
		run.terrain.postpone_moments()
		run.rider.place(300.0, 20.0)
		run.terrain.ensure(560.0, 300.0)
		run.duel.start(run.rider, 0)
		run.second_chances = 9
		var bot: Bot = Bot.new(s)
		while run.duel.is_active():
			bot.step(run, run.rider.x + 40.0)
			run.step(bot.pressed, bot.released, bot.held)
			if _had(run, SimEvents.Type.DUEL_WON):
				won += 1
				worst_left = minf(worst_left, run.duel.left)
				expect(run.duel.cuts == DuelSim.NEEDED and run.stats.duels_won == 1, "a duel won with %d cuts" % run.duel.cuts)
			run.events.clear()
	expect(won >= 6 and won <= 27 and worst_left > 0.0, "the bot won %d of 30 duels" % won)
	var idle: RunSim = _flat(0.15, 21.0)
	idle.duel.start(idle.rider, 0)
	while idle.duel.is_active() and idle.time < 40.0:
		idle.rider.speed = 20.0
		idle.step(false, false, false)
	expect(idle.duel.state == DuelSim.State.LOST and idle.time > 25.0 and idle.time < 28.0 and idle.stats.snaps == 0 and idle.rider.state != RiderSim.State.CRASH, "an ignored duel ended after %.1f s" % idle.time)


## Big moments come about every 700 to 900 m, all six before one returns.
func _moment_rhythm() -> void:
	var first_low: float = 1.0e9
	var first_high: float = 0.0
	var gaps: PackedFloat32Array = PackedFloat32Array()
	var twice: int = 0
	var rude: int = 0
	for s: int in 40:
		var terrain: Terrain = Terrain.new(s, tuning)
		var x: float = 0.0
		var last: Vector2 = Vector2(-1.0, -1.0)
		var seen: int = 0
		var six: Dictionary = {}
		var amount: int = 0
		while x < 6500.0:
			terrain.ensure(x + 300.0, x)
			for e: Element in terrain.elements:
				if e.kind != Element.Kind.MOMENT or e.id <= seen:
					continue
				seen = e.id
				amount += 1
				if amount <= MomentSim.COUNT:
					six[e.variant] = true
				if last.x < 0.0:
					first_low = minf(first_low, e.x0)
					first_high = maxf(first_high, e.x0)
					rude += 1 if e.variant == MomentSim.STORM or e.variant == MomentSim.BRIDGE else 0
				else:
					gaps.append(e.x0 - last.x)
					twice += 1 if int(last.y) == e.variant else 0
				last = Vector2(e.x0, e.variant)
			x += 60.0
		expect(six.size() == MomentSim.COUNT, "only %d different big moments in six" % six.size())
	gaps.sort()
	var total: float = 0.0
	for gap: float in gaps:
		total += gap
	expect(first_low >= 480.0 and first_high <= 760.0, "first big moment at %d to %d m" % [int(first_low), int(first_high)])
	expect(gaps[0] >= 540.0 and gaps[-1] <= 1300.0 and total / float(gaps.size()) <= 950.0, "big moments every %d to %d m, %d on average" % [int(gaps[0]), int(gaps[-1]), int(total / float(gaps.size()))])
	expect(twice == 0 and rude == 0, "%d big moments twice in a row, %d wild ones first" % [twice, rude])


## Every one, ridden by the bot: it lasts 20 to 35 seconds, can be survived,
## and ends.
func _moment_rides() -> void:
	for kind: int in MomentSim.COUNT:
		var total: float = 0.0
		var done_rides: int = 0
		for s: int in 14:
			var run: RunSim = RunSim.new(s, tuning, 0.4)
			run.terrain.wanted_moments = PackedInt32Array([kind])
			run.rider.place(3.0, 13.0)
			var bot: Bot = Bot.new(s)
			var from: float = -1.0
			while not run.over and run.stats.moments == 0 and run.time < 90.0:
				bot.step(run, run.rider.x + maxf(run.rider.vx * CameraRig.SEE_AHEAD, 23.0))
				run.step(bot.pressed, bot.released, bot.held)
				run.events.clear()
				if from < 0.0 and run.moment.kind == kind:
					from = run.time
			if run.stats.moments > 0:
				done_rides += 1
				total += run.time - from
				expect(run.stats.score >= MomentSim.REWARD, "no reward for the %s" % MomentSim.NAMES[kind])
		var average: float = total / float(maxi(done_rides, 1))
		expect(done_rides >= 7, "the bot got through the %s %d of 14 times" % [MomentSim.NAMES[kind], done_rides])
		expect(average >= 19.5 and average <= 35.0, "the %s last %.1f s" % [MomentSim.NAMES[kind], average])


func _moment_rules() -> void:
	# The storm takes one who only waits, and every trick pushes it back.
	for tricks: bool in [false, true]:
		var run: RunSim = _flat(0.17, 22.0)
		_add(run, Element.Kind.MOMENT, 5.0, 460.0).variant = MomentSim.STORM
		for i: int in 120 * 14:
			run.rider.speed = 23.5
			if tricks and i % 200 == 0:
				run.tricks.add(Tricks.Trick.FLIP)
			run.step(false, false, false)
			if run.rider.state == RiderSim.State.CRASH:
				break
		expect((run.rider.fall == RiderSim.Fall.STORM) != tricks and (run.rider.state == RiderSim.State.CRASH) != tricks, "storm with tricks %s" % tricks)
	# The bridge falls under one who is slow, and holds for one who is quick.
	for quick: bool in [false, true]:
		var run: RunSim = _flat(0.17, 22.0)
		_add(run, Element.Kind.MOMENT, 2.0, 460.0).variant = MomentSim.BRIDGE
		_add(run, Element.Kind.BRIDGE, 10.0, 420.0).load_x = 10.0
		for i: int in 120 * 14:
			run.rider.speed = 27.0 if quick else 15.0
			run.step(false, false, false)
			if run.rider.state == RiderSim.State.CRASH:
				break
		expect((run.rider.state == RiderSim.State.CRASH) != quick, "bridge with speed %s" % quick)
	# A tap on every back carries her through the whole tune.
	var best: int = 0
	for s: int in 6:
		var run: RunSim = RunSim.new(s, tuning, 0.4)
		run.second_chances = 9
		run.terrain.wanted_moments = PackedInt32Array([MomentSim.CARAVAN])
		run.rider.place(3.0, 13.0)
		var bot: Bot = Bot.new(s)
		while run.stats.moments == 0 and run.time < 90.0:
			bot.step(run, run.rider.x + 45.0)
			var on: bool = run.rider.state == RiderSim.State.ROPE and run.rider.ride != null and run.rider.ride.kind == Element.Kind.CAMEL
			var hop: bool = run.moment.kind == MomentSim.CARAVAN and run.stats.camels > 0 and run.rider.camel_row > 0
			run.step(on if hop else bot.pressed, not hop and bot.released, not hop and bot.held)
			run.events.clear()
		best = maxi(best, run.stats.camel_row)
	expect(best >= MomentSim.TUNE, "the longest row of camels is %d" % best)
	# A low ceiling takes the ribbons, never the ride.
	var run: RunSim = _flat(0.15, 20.0)
	_add(run, Element.Kind.TUNNEL, 10.0, 120.0, 3.4)
	run.tricks.add(Tricks.Trick.FLIP)
	var bonk: bool = false
	for i: int in 500:
		run.step(i == 100, false, false)
		bonk = bonk or _had(run, SimEvents.Type.BONK)
		run.events.clear()
	expect(bonk and run.tricks.ribbons == 0 and run.rider.state == RiderSim.State.GROUND, "the ceiling of the tunnel")
	# Two strings in one jump at the festival.
	var most: int = 0
	for at: int in range(10, 150, 8):
		var fest: RunSim = _flat(0.3, 23.0)
		_rival(fest, 40.0, Element.Mood.STILL).theme = MomentSim.FESTIVAL + 1
		_rival(fest, 58.0, Element.Mood.STILL).theme = MomentSim.FESTIVAL + 1
		for i: int in 420:
			fest.step(i == at, false, i >= at and i < at + 300)
		most = maxi(most, fest.stats.cuts_in_jump)
	expect(most >= 2, "%d cuts in one jump at the festival" % most)


## Calm rides keep the gentle style of the first version.
func _calm() -> void:
	var wild: int = 0
	for s: int in 10:
		var run: RunSim = RunSim.new(s, tuning)
		run.set_calm(true)
		run.terrain.ensure(3000.0, 2800.0)
		for e: Element in run.terrain.elements:
			wild += 1 if e.kind >= Element.Kind.BEAM and e.kind != Element.Kind.ROOF else 0
	expect(wild == 0, "%d wild things in calm rides" % wild)
