class_name ChaserSim
extends RefCounted
## The grumpy guard on his camel. A bell rings first, then he gives chase until
## he catches up, is left far behind, meets a ravine, or simply gets tired.
## Every chase he tries one of three habits: a lasso to jump over, a short cut
## that puts him in front of her, or a friend on a second camel.

enum State { OFF, BELL, CHASE, LOST }

enum Habit { LASSO, SHORTCUT, PAIR }

const FAIR: float = 0.4
const FROM_DISTANCE: float = 900.0
const BELL_TIME: float = 1.6
const START_GAP: float = 24.0
const LOSE_GAP: float = 46.0
const CATCH_GAP: float = 1.6
## While she flies he stays a little behind, so a landing is never the end.
const AIR_GAP: float = 4.5
const PATIENCE: float = 28.0
## Close enough to be in the picture when he starts to swing.
const THROW_GAP: float = 18.0
const SPIN_TIME: float = 0.9
const FLY_TIME: float = 0.45
## She clears the camel in front if her board is this high.
const DUCK_HEIGHT: float = 1.7

var state: State = State.OFF
## Throws that went past her in this ride.
var lassos_dodged: int = 0
var habit: Habit = Habit.LASSO
var x: float = 0.0
var prev_x: float = 0.0
var y: float = 0.0
var speed: float = 0.0
var time: float = 0.0
## The friend on the second camel. Far away when there is none.
var second_x: float = -1000.0
var second_prev_x: float = -1000.0
var second_speed: float = 0.0
## Below 0 the lasso rests, up to SPIN_TIME he swings it, then it flies.
var lasso: float = -2.0
## He is in front of her, waiting to be jumped over.
var ahead: bool = false
## Where the sleeping guard was passed.
var post: Element = null
var _cut_in: float = 0.0
## How long she has been on the sand since he rode in front of her.
var _ready: float = 0.0
var _tuning: Tuning
var _terrain: Terrain
var _events: SimEvents


func _init(tuning: Tuning, terrain: Terrain, events: SimEvents) -> void:
	_tuning = tuning
	_terrain = terrain
	_events = events


func is_active() -> bool:
	return state == State.CHASE or state == State.BELL


func has_second() -> bool:
	return second_x > -900.0


## Where the noose is, as a share of the way from him to her. -1 when resting.
func noose() -> float:
	return clampf((lasso - SPIN_TIME) / FLY_TIME, 0.0, 1.0) if lasso >= 0.0 else -1.0


func start(rider: RiderSim, next: int = 0) -> void:
	state = State.BELL
	habit = (next % 3) as Habit
	time = 0.0
	x = rider.x - START_GAP - 14.0
	prev_x = x
	y = _terrain.y_at(x)
	lasso = -2.0
	ahead = false
	_cut_in = 0.0
	second_x = -1000.0
	_events.add(SimEvents.Type.BELL)


func step(dt: float, rider: RiderSim, stats: RunStats) -> void:
	prev_x = x
	second_prev_x = second_x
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
			second_speed = move_toward(second_speed, 0.0, 26.0 * dt)
			x += speed * dt
			second_x += second_speed * dt
			if time > 5.0 or (rider.x - x > 90.0 and rider.x - second_x > 90.0):
				state = State.OFF
				second_x = -1000.0
	y = _terrain.y_at(x)


## Something bigger begins: he loses sight of her.
func lose(rider: RiderSim, stats: RunStats) -> void:
	if is_active():
		_give_up(rider, stats)


func _watch_posts(rider: RiderSim) -> void:
	if rider.x < FROM_DISTANCE or rider.state == RiderSim.State.CRASH:
		return
	for e: Element in _terrain.elements:
		if e.x0 > rider.x:
			break
		if e.kind == Element.Kind.POST and not e.used and rider.x > e.x1 + 6.0:
			e.used = true
			post = e
			start(rider, e.variant)
			return


func _chase(dt: float, rider: RiderSim, stats: RunStats) -> void:
	match habit:
		Habit.LASSO:
			_throw(dt, rider)
		Habit.SHORTCUT:
			if _take_short_cut(dt, rider, stats):
				return
		Habit.PAIR:
			_send_friend(dt, rider)
	var gap: float = rider.x - x
	var top: float = _top(rider)
	# He closes in fast at first, then has to work for the last few metres.
	var want: float = top + clampf((gap - 16.0) * 0.35, 0.0, 5.0)
	speed = move_toward(speed, want, 9.0 * dt)
	x += speed * dt
	var gave_up: bool = time > PATIENCE or gap > LOSE_GAP or rider.state == RiderSim.State.CRASH
	if _terrain.ravine_at(x + 3.0) != null:
		speed = 0.0
		gave_up = true
	if gave_up:
		_give_up(rider, stats)
	elif gap < CATCH_GAP and rider.is_grounded():
		x = rider.x - CATCH_GAP
		_catch(rider)
	elif gap < AIR_GAP and not rider.is_grounded():
		x = rider.x - AIR_GAP


## Further out the camels are fresher: from 21 to 30 metres per second.
func _top(rider: RiderSim) -> float:
	return _tuning.chaser_speed + 9.8 * smoothstep(900.0, 3000.0, rider.x)


func _give_up(rider: RiderSim, stats: RunStats) -> void:
	if rider.state != RiderSim.State.CRASH:
		stats.escapes += 1
	_lose()


func _catch(rider: RiderSim) -> void:
	if rider.is_grounded() and rider.safe_time <= 0.0:
		rider.crash(RiderSim.Fall.CAUGHT)
		_lose()


## Swings the rope over his head, throws it, and hauls her back if she is on
## the sand when it arrives.
func _throw(dt: float, rider: RiderSim) -> void:
	var gap: float = rider.x - x
	if lasso < 0.0:
		lasso = minf(lasso + dt, -0.001)
		if lasso > -0.002 and gap < THROW_GAP and gap > 4.0 and _is_clear(rider.x, 6.0, rider.x + rider.vx * 1.9):
			lasso = 0.0
			_events.add(SimEvents.Type.LASSO_SPIN)
		return
	var before: float = lasso
	lasso += dt
	if before < SPIN_TIME and lasso >= SPIN_TIME:
		_events.add(SimEvents.Type.LASSO_THROW)
	if lasso < SPIN_TIME + FLY_TIME:
		return
	lasso = -3.2
	if rider.is_flying() or rider.state == RiderSim.State.ROPE or rider.state == RiderSim.State.WALL:
		lassos_dodged += 1
		_events.add(SimEvents.Type.LASSO_MISS)
	else:
		rider.tug(0.62)
		_events.add(SimEvents.Type.LASSO_HIT)


## No obstacle between two places, so two answers are never needed at once.
func _is_clear(from: float, before: float, to: float) -> bool:
	for e: Element in _terrain.elements:
		if e.x0 > to:
			break
		if e.is_hazard() and e.x1 > from - before and not e.broken:
			return false
	return true


## Returns true while he is off the road or in front of her.
func _take_short_cut(dt: float, rider: RiderSim, stats: RunStats) -> bool:
	if _cut_in < 0.0:
		return false
	_cut_in += dt
	if _cut_in < 0.8:
		return false
	if rider.state == RiderSim.State.CRASH:
		_give_up(rider, stats)
		return true
	if not ahead:
		# Behind the dune, out of sight, until the road in front is free.
		x = rider.x - 60.0
		prev_x = x
		var place: float = rider.x + maxf(rider.vx, 14.0) * 1.7 + 6.0
		if _cut_in > 1.6 and _is_clear(place, 34.0, place + 44.0) and _is_plain(place - 8.0, place + 24.0):
			ahead = true
			x = place
			prev_x = x
			speed = 9.0
			_ready = FAIR if rider.is_grounded() else 0.0
			_events.add(SimEvents.Type.SHORTCUT)
		elif _cut_in > 7.6:
			_give_up(rider, stats)
		return true
	x += speed * dt
	speed = move_toward(speed, 6.0, 4.0 * dt)
	if rider.is_grounded():
		_ready += dt
	# Whoever comes down from a long flight right behind him is let through.
	var gap: float = x - rider.x
	if _ready >= FAIR and gap < 1.5 and gap > -1.8 and rider.height() < DUCK_HEIGHT and rider.state != RiderSim.State.ROPE and rider.safe_time <= 0.0:
		rider.crash(RiderSim.Fall.CAUGHT)
		_lose()
	elif gap <= -1.8:
		ahead = false
		_cut_in = -1.0
		time = 10.0
		speed = 14.0
		_events.add(SimEvents.Type.SHORTCUT_PASSED)
	return true


## Even sand without a lip, where nobody is thrown into him by surprise, and
## without a rival's string: one question at a time.
func _is_plain(from: float, to: float) -> bool:
	for e: Element in _terrain.elements:
		if e.kind == Element.Kind.RIVAL and e.x1 > from - 34.0 and e.x0 < to + 10.0:
			return false
	for lip: Vector2 in _terrain.lips:
		if lip.y > from - 34.0 and lip.x < to:
			return false
	return true


func _send_friend(dt: float, rider: RiderSim) -> void:
	if not has_second():
		if time < 1.5:
			return
		second_x = x - 12.0
		second_prev_x = second_x
		second_speed = speed + 3.0
		_events.add(SimEvents.Type.SECOND_RIDER)
	# The friend sprints and tires in turns, so they swap places.
	var gap: float = rider.x - second_x
	var want: float = _top(rider) + 1.6 * sin(time * 0.8) + clampf((gap - 12.0) * 0.35, 0.0, 5.0)
	if _terrain.ravine_at(second_x + 3.0) != null:
		want = 0.0
		second_speed = 0.0
	second_speed = move_toward(second_speed, want, 9.0 * dt)
	second_x += second_speed * dt
	if gap < (CATCH_GAP if rider.is_grounded() else AIR_GAP):
		second_x = rider.x - (CATCH_GAP if rider.is_grounded() else AIR_GAP)
		if gap < CATCH_GAP:
			_catch(rider)


func _lose() -> void:
	state = State.LOST
	time = 0.0
	lasso = -2.0
	ahead = false
	_events.add(SimEvents.Type.CHASE_OFF)
