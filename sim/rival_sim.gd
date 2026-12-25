class_name RivalSim
extends RefCounted
## Rival kites. Flying through the string while flipping cuts it, flying
## through it any other way costs all ribbons. On the sand she is always safe.

const HUNT_TIME: float = 3.0
const HUNT_FROM: float = 46.0
## From here his call can be heard. Each kind of rival has its own.
const CALL_FROM: float = 40.0
const HUNT_SPEED: float = 15.0
## How long she may touch the string before it is decided.
const GRACE: float = 0.11
const CUT_RIBBONS: int = 2
## A turn that ended this moment ago still cuts.
const SPIN_GRACE: float = 0.09

var _tuning: Tuning
var _terrain: Terrain
var _events: SimEvents
var _tricks: Tricks
var _stats: RunStats
## Strings cut since she last stood on something.
var _air_cuts: int = 0


func _init(tuning: Tuning, terrain: Terrain, events: SimEvents, tricks: Tricks, stats: RunStats) -> void:
	_tuning = tuning
	_terrain = terrain
	_events = events
	_tricks = tricks
	_stats = stats


func step(dt: float, rider: RiderSim) -> void:
	if not rider.is_flying():
		_air_cuts = 0
	for e: Element in _terrain.elements:
		if e.x0 > rider.x + 90.0:
			break
		if e.kind != Element.Kind.RIVAL or e.x1 < rider.x - 60.0:
			continue
		_move(dt, e, rider)
		if not e.used and rider.x > e.x0 - 2.0:
			_meet(dt, e, rider)


func _move(dt: float, e: Element, rider: RiderSim) -> void:
	e.last_kite = e.kite
	e.clock = maxf(e.clock, 0.0) + dt
	if e.cut:
		# It tumbles away on the wind.
		e.touch += dt
		e.kite += Vector2(-3.5 + 2.5 * sin(e.touch * 3.0), -2.0 + 3.2 * e.touch) * dt
		return
	var goal: Vector2 = Terrain.rival_kite(e, e.clock)
	if e.mood != Element.Mood.HUNTER:
		e.kite = goal
		if e.bounce_age > 90.0 and e.hand.x - rider.x < CALL_FROM:
			e.bounce_age = 0.0
			_events.add(SimEvents.Type.CALL, float(e.mood))
		return
	var gap: float = e.hand.x - rider.x
	if e.bounce_age > 90.0:
		if gap < HUNT_FROM and gap > 0.0:
			e.bounce_age = 0.0
			_events.add(SimEvents.Type.HUNT)
	elif e.bounce_age < HUNT_TIME:
		e.bounce_age += dt
		# It keeps to her height, but never comes down to the sand.
		var floor_y: float = minf(_terrain.y_at(e.hand.x - 8.0) - 3.9, e.hand.y + 0.4)
		goal = Vector2(e.hand.x - 10.2, clampf(rider.y - 1.2, e.hand.y - 9.0, floor_y))
	e.kite = e.kite.move_toward(goal, HUNT_SPEED * dt)


func _meet(dt: float, e: Element, rider: RiderSim) -> void:
	if rider.x > e.x1 + 2.5:
		e.used = true
		return
	var free: bool = rider.is_flying() and rider.height() > 1.0
	var off: float = e.string_distance(rider.middle()) if free else 1.0e9
	var near: bool = off < _tuning.string_reach
	if off < rider.cut_reach() and rider.since_spin <= SPIN_GRACE:
		e.used = true
		e.cut = true
		e.touch = 0.0
		reward(_tricks, _stats)
		_air_cuts += 1
		_stats.cuts_in_jump = maxi(_stats.cuts_in_jump, _air_cuts)
		if e.theme == MomentSim.FESTIVAL + 1:
			# At the festival the loose kite pulls her up, on to the next string.
			rider.lift(_tuning.festival_lift)
		_events.add(SimEvents.Type.CUT, float(_air_cuts))
	elif near or e.touch > 0.0:
		e.touch += dt
		if e.touch >= GRACE:
			e.used = true
			e.touch = 0.0
			snap(rider, _tricks, _stats)
			_events.add(SimEvents.Type.SNAP)


static func reward(tricks: Tricks, stats: RunStats) -> void:
	stats.cuts += 1
	for i: int in CUT_RIBBONS:
		tricks.add(Tricks.Trick.CUT)


static func snap(rider: RiderSim, tricks: Tricks, stats: RunStats) -> void:
	stats.snaps += 1
	tricks.end_chain()
	rider.tug(0.92)
