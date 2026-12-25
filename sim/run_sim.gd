class_name RunSim
extends RefCounted
## One complete run: ground, rider, tricks, chaser, weather and counters.
## Call step() exactly 120 times per simulated second.

const DT: float = 1.0 / 120.0
const GENERATE_AHEAD: float = 260.0
const ABILITIES: PackedStringArray = ["reach", "beat", "hop", "smash"]

var tuning: Tuning
var terrain: Terrain
var rider: RiderSim
var tricks: Tricks
var chaser: ChaserSim
var ambience: Ambience
var rivals: RivalSim
var duel: DuelSim
var moment: MomentSim
var stats: RunStats = RunStats.new()
var events: SimEvents = SimEvents.new()
var seed_value: int = 0
var calm: bool = false
## Bought in the workshop: gets Mira back on her feet once per run.
var second_chances: int = 0
var time: float = 0.0
var over: bool = false
## The journey: how far from home she set off, and where the next places are.
var on_journey: bool = false
var start_metres: float = 0.0
var next_place: int = 0
var _marks: PackedFloat32Array = PackedFloat32Array()
var _route_end: float = -1.0
var _route_rides: int = 0
var _route_from: float = 0.0
var _route_high: int = 0


func _init(seed_in: int, tuning_in: Tuning, start_time: float = 0.3, only_region: int = -1, plan: PackedStringArray = PackedStringArray(), first_region: int = 0) -> void:
	seed_value = seed_in
	tuning = tuning_in
	terrain = Terrain.new(seed_in, tuning, only_region, plan, first_region)
	terrain.ensure(GENERATE_AHEAD, 0.0)
	tricks = Tricks.new(tuning, events, stats)
	rider = RiderSim.new(tuning, terrain, events, tricks, stats)
	chaser = ChaserSim.new(tuning, terrain, events)
	rivals = RivalSim.new(tuning, terrain, events, tricks, stats)
	duel = DuelSim.new(tuning, terrain, events, tricks, stats)
	moment = MomentSim.new(tuning, terrain, events, tricks, stats)
	ambience = Ambience.new(seed_in, start_time)


func set_calm(value: bool) -> void:
	calm = value
	rider.calm = value
	if value:
		terrain.make_calm(rider.x)


## Applies a rider entry from riders.json.
func set_rider(entry: Dictionary) -> void:
	rider.ability = maxi(ABILITIES.find(String(entry["ability"])), 0) as RiderSim.Ability
	rider.flip_factor = entry["flip"]


## This ride sets off from a place she has reached before. The big moment of
## the first place she has not seen yet comes just before it.
func set_journey(journey: Journey, place: int, reached: int = 7) -> void:
	on_journey = true
	start_metres = journey.metres(place)
	next_place = place + 1
	_marks.clear()
	for i: int in journey.count():
		_marks.append(journey.metres(i) - start_metres)
	var moment_there: int = journey.places[place]["moment"]
	var wanted: PackedInt32Array = PackedInt32Array()
	var ahead: bool = place + 1 < journey.count() and reached <= place
	if moment_there >= 0 and (not ahead or journey.leg(place) > 1000.0):
		wanted.append(moment_there)
	if ahead and int(journey.places[place + 1]["moment"]) >= 0:
		wanted.append(int(journey.places[place + 1]["moment"]))
	terrain.wanted_moments = wanted


## Where the next place stands on this track, or far away.
func next_place_at() -> float:
	return _marks[next_place] if on_journey and next_place < _marks.size() else 1.0e9


func region() -> int:
	return terrain.region_at(rider.x)


func step(pressed: bool, released: bool, held: bool) -> void:
	time += DT
	var before: float = rider.x
	rider.step(DT, pressed, released, held)
	terrain.ensure(rider.x + GENERATE_AHEAD, rider.x)
	terrain.step(DT, rider.x)
	rivals.step(DT, rider)
	if not calm:
		var was: int = moment.kind
		moment.step(DT, rider)
		if moment.kind != was and moment.is_active():
			# A big moment has the stage for itself.
			chaser.lose(rider, stats)
			duel.leave()
		if not moment.is_active():
			duel.step(DT, rider)
		elif duel.state != DuelSim.State.OFF:
			duel.step(DT, rider)
		if not duel.is_active() and not moment.is_active() or chaser.state == ChaserSim.State.LOST:
			chaser.step(DT, rider, stats)
	ambience.step(DT)
	if rider.state == RiderSim.State.CRASH:
		if rider.state_time > 0.75 and (calm or second_chances > 0):
			if not calm:
				second_chances -= 1
			rider.recover()
		elif rider.state_time > 1.0:
			over = true
	else:
		_count(rider.x - before)
		_follow_route()
		if not calm and rider.x >= next_place_at():
			stats.places += 1
			events.add(SimEvents.Type.PLACE, float(next_place))
			next_place += 1


func _count(moved: float) -> void:
	if rider.state == RiderSim.State.SIT:
		return
	stats.distance = maxf(stats.distance, rider.x)
	if ambience.storm > 0.5:
		stats.storm_metres += moved
	if ambience.rain > 0.5:
		stats.rain_metres += moved
	if ambience.is_night():
		stats.night_metres += moved
	stats.lassos = chaser.lassos_dodged
	stats.regions_seen |= 1 << region()


## The high road counts when she takes it early and never comes down before
## its end.
func _follow_route() -> void:
	var now: int = stats.roofs + stats.ropes + stats.awnings + stats.walls
	if rider.x > _route_end:
		if _route_high == 1:
			stats.high_routes += 1
		_route_high = 0
		_route_end = 1.0e9
		for route: Vector2 in terrain.routes:
			if route.y > rider.x + 40.0:
				_route_end = route.y - 4.0
				_route_rides = now
				_route_from = route.x
				break
		return
	if _route_end > 1.0e8:
		_route_end = -1.0
		return
	if rider.x < _route_from - 6.0:
		_route_rides = now
	elif _route_high == 0 and now > _route_rides:
		_route_high = 1 if rider.x < lerpf(_route_from, _route_end, 0.4) else 2
	elif _route_high == 1 and rider.is_grounded() and rider.x < _route_end - 14.0:
		_route_high = 2


## A number that changes if anything about the run differs. Used by tests.
func fingerprint() -> int:
	return hash([
		rider.x, rider.y, rider.vx, rider.vy, rider.angle, rider.speed, rider.state,
		stats.score, stats.flowers, stats.flips, tricks.charge, chaser.x, ambience.day_time,
		ambience.weather, terrain.generated_to, chaser.second_x, duel.cuts, stats.cuts, stats.near_misses, terrain.elements.size(),
		moment.kind, moment.front, stats.moments, stats.camels,
	])
