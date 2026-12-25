class_name DuelSim
extends RefCounted
## A kite master rides ahead of Mira. His string hangs high above her and dips
## low when he strikes. Three cuts in time win his kite.

enum State { OFF, ENTER, FIGHT, WON, LOST }

const NEEDED: int = 3
const LIMIT: float = 25.0
const ENTER_TIME: float = 1.6
const LEAVE_TIME: float = 3.5
const LEAD: float = 13.0
## Height of the string above the sand under it, resting and striking.
const HIGH: float = 9.5
const LOW: float = 3.5
const STRIKE_TIME: float = 1.8

var state: State = State.OFF
var time: float = 0.0
var left: float = 0.0
var cuts: int = 0
var variant: int = 0
## The master on his board, and his kite.
var x: float = 0.0
var prev_x: float = 0.0
var kite: Vector2 = Vector2.ZERO
var last_kite: Vector2 = Vector2.ZERO
var hand: Vector2 = Vector2.ZERO
var last_hand: Vector2 = Vector2.ZERO
var striking: bool = false
var low: float = 0.0
var _marker: Element = null
var _strike_time: float = 0.0
var _touch: float = 0.0
var _met: bool = false
var _tuning: Tuning
var _terrain: Terrain
var _events: SimEvents
var _tricks: Tricks
var _stats: RunStats


func _init(tuning: Tuning, terrain: Terrain, events: SimEvents, tricks: Tricks, stats: RunStats) -> void:
	_tuning = tuning
	_terrain = terrain
	_events = events
	_tricks = tricks
	_stats = stats


func is_active() -> bool:
	return state == State.ENTER or state == State.FIGHT


func start(rider: RiderSim, kind: int) -> void:
	state = State.ENTER
	variant = kind
	time = 0.0
	cuts = 0
	left = LIMIT
	x = rider.x + 34.0
	prev_x = x
	low = 0.0
	striking = false
	_strike_time = 0.0
	_place(rider)
	last_kite = kite
	last_hand = hand
	_events.add(SimEvents.Type.DUEL_ON)


func step(dt: float, rider: RiderSim) -> void:
	if state == State.OFF:
		_watch(rider)
		return
	time += dt
	prev_x = x
	last_kite = kite
	last_hand = hand
	if state == State.WON or state == State.LOST:
		x += (rider.vx + 11.0 * smoothstep(0.2, 1.6, time)) * dt
		low = move_toward(low, 0.0, dt)
		_place(rider)
		if state == State.LOST:
			kite.y -= 3.0 * time * time
		else:
			kite += Vector2(-6.0 * time, 2.0 * time * time)
		if time > LEAVE_TIME:
			state = State.OFF
		return
	var goal: float = rider.x + LEAD + 1.5 * sin(time * 0.9)
	x += rider.vx * dt + (goal - x) * minf(2.4 * dt, 1.0)
	if state == State.ENTER:
		if time >= ENTER_TIME:
			state = State.FIGHT
			time = 0.0
	else:
		_fight(dt, rider)
	_place(rider)


func _watch(rider: RiderSim) -> void:
	if rider.state == RiderSim.State.CRASH:
		return
	for e: Element in _terrain.elements:
		if e.x0 > rider.x:
			break
		if e.kind == Element.Kind.DUEL and not e.used:
			e.used = true
			_marker = e
			start(rider, e.variant)
			return


## His string passes over her at the same height above the sand everywhere.
func _place(rider: RiderSim) -> void:
	hand = Vector2(x, _terrain.y_at(x) - 2.3)
	var over: float = _terrain.y_at(rider.x) - lerpf(HIGH, LOW, smoothstep(0.0, 1.0, low))
	var run: float = (over - hand.y) / minf(rider.x - hand.x, -4.0)
	var end: float = rider.x - 5.0
	kite = Vector2(end, hand.y + run * (end - hand.x))


func _fight(dt: float, rider: RiderSim) -> void:
	left -= dt
	if rider.state == RiderSim.State.CRASH:
		_leave(State.LOST, SimEvents.Type.DUEL_LOST)
		return
	if left <= 0.0:
		_leave(State.LOST, SimEvents.Type.DUEL_LOST)
		return
	_strike_time += dt
	if striking:
		low = move_toward(low, 1.0, dt / 0.35)
		if _strike_time > STRIKE_TIME:
			_rest()
	else:
		low = move_toward(low, 0.0, dt / 0.4)
		if _strike_time > 0.9 and (_strike_time > 2.4 or _chance_ahead(rider)):
			striking = true
			_strike_time = 0.0
			_met = false
			_touch = 0.0
			_events.add(SimEvents.Type.DUEL_STRIKE)
	_meet(dt, rider)


func _rest() -> void:
	striking = false
	_strike_time = 0.0


## He likes to strike where she is about to fly.
func _chance_ahead(rider: RiderSim) -> bool:
	var ahead: float = rider.x + rider.vx * 0.55
	return _terrain.slope_at(ahead + 8.0) - _terrain.slope_at(ahead) > 0.18


func string_y(at: float) -> float:
	return lerpf(hand.y, kite.y, (at - hand.x) / minf(kite.x - hand.x, -1.0))


func _meet(dt: float, rider: RiderSim) -> void:
	if _met or not striking or low < 0.5:
		return
	var off: float = absf(string_y(rider.x) - rider.middle().y)
	var free: bool = rider.is_flying() and rider.height() > 1.0
	var near: bool = free and off < _tuning.string_reach + 0.15
	if free and off < rider.cut_reach() + 0.15 and rider.since_spin <= RivalSim.SPIN_GRACE:
		_met = true
		cuts += 1
		RivalSim.reward(_tricks, _stats)
		_events.add(SimEvents.Type.DUEL_CUT, float(cuts))
		_rest()
		if cuts >= NEEDED:
			_stats.duels_won += 1
			_leave(State.WON, SimEvents.Type.DUEL_WON)
	elif near or _touch > 0.0:
		_touch += dt
		if _touch >= RivalSim.GRACE + 0.08:
			_met = true
			RivalSim.snap(rider, _tricks, _stats)
			_events.add(SimEvents.Type.SNAP)
			_rest()


## Something bigger begins: he rides off with his kite.
func leave() -> void:
	if is_active():
		_leave(State.LOST, SimEvents.Type.DUEL_LOST)


func _leave(next: State, event: SimEvents.Type) -> void:
	state = next
	time = 0.0
	striking = false
	# Nothing more to reach here once he has gone.
	if _marker != null:
		_marker.x1 = x
		_marker = null
	_events.add(event)
