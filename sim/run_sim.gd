class_name RunSim
extends RefCounted
## One complete run: ground, rider, tricks, chaser, weather and counters.
## Call step() exactly 120 times per simulated second.

const DT: float = 1.0 / 120.0
const GENERATE_AHEAD: float = 260.0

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


func _init(seed_in: int, tuning_in: Tuning, start_time: float = 0.3, only_region: int = -1, plan: PackedStringArray = PackedStringArray()) -> void:
	seed_value = seed_in
	tuning = tuning_in
	terrain = Terrain.new(seed_in, tuning, only_region, plan)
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
	rider.speed_factor = entry["speed"]
	rider.flip_factor = entry["flip"]
	rider.jump_factor = entry["jump"]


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
	stats.regions_seen |= 1 << region()


## A number that changes if anything about the run differs. Used by tests.
func fingerprint() -> int:
	return hash([
		rider.x, rider.y, rider.vx, rider.vy, rider.angle, rider.speed, rider.state,
		stats.score, stats.flowers, stats.flips, tricks.charge, chaser.x, ambience.day_time,
		ambience.weather, terrain.generated_to, chaser.second_x, duel.cuts, stats.cuts, stats.near_misses, terrain.elements.size(),
		moment.kind, moment.front, stats.moments, stats.camels,
	])
