class_name ChaserSim
extends RefCounted
## The grumpy guard on his camel. A bell rings first, then he gives chase until
## he catches up, is left far behind, meets a ravine, or simply gets tired.

enum State { OFF, BELL, CHASE, LOST }

const FROM_DISTANCE: float = 1500.0
const BELL_TIME: float = 1.6
const START_GAP: float = 24.0
const LOSE_GAP: float = 46.0
const CATCH_GAP: float = 1.6
const PATIENCE: float = 24.0

var state: State = State.OFF
var x: float = 0.0
var prev_x: float = 0.0
var y: float = 0.0
var speed: float = 0.0
var time: float = 0.0
## Where the sleeping guard was passed.
var post: Element = null
var _tuning: Tuning
var _terrain: Terrain
var _events: SimEvents


func _init(tuning: Tuning, terrain: Terrain, events: SimEvents) -> void:
	_tuning = tuning
	_terrain = terrain
	_events = events


func is_active() -> bool:
	return state == State.CHASE or state == State.BELL


func start(rider: RiderSim) -> void:
	state = State.BELL
	time = 0.0
	x = rider.x - START_GAP - 14.0
	prev_x = x
	y = _terrain.y_at(x)
	_events.add(SimEvents.Type.BELL)


func step(dt: float, rider: RiderSim, stats: RunStats) -> void:
	prev_x = x
	if state == State.OFF:
		_watch_posts(rider)
		return
	time += dt
	match state:
		State.BELL:
			x = rider.x - START_GAP - 14.0
			if time >= BELL_TIME:
				state = State.CHASE
				speed = rider.speed + 4.0
				time = 0.0
				_events.add(SimEvents.Type.CHASE_ON)
		State.CHASE:
			_chase(dt, rider, stats)
		State.LOST:
			speed = move_toward(speed, 0.0, 26.0 * dt)
			x += speed * dt
			if time > 5.0 or rider.x - x > 90.0:
				state = State.OFF
	y = _terrain.y_at(x)


func _watch_posts(rider: RiderSim) -> void:
	if rider.x < FROM_DISTANCE or rider.state == RiderSim.State.CRASH:
		return
	for e: Element in _terrain.elements:
		if e.x0 > rider.x:
			break
		if e.kind == Element.Kind.POST and not e.used and rider.x > e.x1 + 6.0:
			e.used = true
			post = e
			start(rider)
			return


func _chase(dt: float, rider: RiderSim, stats: RunStats) -> void:
	var gap: float = rider.x - x
	var top: float = _tuning.chaser_speed + 1.2 * Terrain.difficulty(rider.x)
	# He closes in fast at first, then has to work for the last few metres.
	var want: float = top + clampf((gap - 16.0) * 0.35, 0.0, 5.0)
	speed = move_toward(speed, want, 9.0 * dt)
	x += speed * dt
	var gave_up: bool = time > PATIENCE or gap > LOSE_GAP or rider.state == RiderSim.State.CRASH
	if _terrain.ravine_at(x + 3.0) != null:
		speed = 0.0
		gave_up = true
	if gave_up:
		if rider.state != RiderSim.State.CRASH:
			stats.escapes += 1
		_lose()
	elif rider.x - x < CATCH_GAP:
		x = rider.x - CATCH_GAP
		if rider.is_grounded():
			rider.crash(RiderSim.Fall.CAUGHT)
			_lose()


func _lose() -> void:
	state = State.LOST
	time = 0.0
	_events.add(SimEvents.Type.CHASE_OFF)
