class_name Bot
extends RefCounted
## Plays with the single button and only what is on the screen. It knows where
## the visible obstacles are, how fast it goes and which way the board points.

## How often it is willing to flip: 0 never, 1 whenever it looks possible.
var daring: float = 0.8
var pressed: bool = false
var released: bool = false
var held: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _plan_flip: bool = false
var _flip_left: float = 0.0
var _tap_left: int = 0
var _was_flying: bool = false
var _think: int = 0
var _idle: float = 0.0


func _init(seed_in: int, daring_in: float = 0.8) -> void:
	_rng.seed = hash([seed_in, "bot"])
	daring = daring_in


## Decides the button for the next step. view_right is the right screen edge.
func step(run: RunSim, view_right: float) -> void:
	var rider: RiderSim = run.rider
	var want: bool = false
	_idle += RunSim.DT
	if _tap_left > 0:
		_tap_left -= 1
		want = _tap_left > 0
	else:
		match rider.state:
			RiderSim.State.GROUND, RiderSim.State.ROPE:
				_was_flying = false
				if _should_jump(run, rider, view_right):
					_tap(4)
					want = true
			RiderSim.State.AIR:
				want = _fly(run, rider, view_right)
			RiderSim.State.WALL:
				want = held and rider.state_time < 0.05
				if rider.state_time > 1.1 and not held:
					_tap(4)
					want = true
			RiderSim.State.GLIDE:
				want = rider.vy > 6.0 and rider.glide_left > 1.0
	pressed = want and not held
	released = held and not want
	held = want


func _tap(steps: int) -> void:
	_tap_left = steps
	_idle = 0.0


## Nearest visible danger ahead of x.
func _danger(run: RunSim, x: float, view_right: float) -> Element:
	for e: Element in run.terrain.elements:
		if e.x0 > view_right:
			break
		if e.is_hazard() and not e.broken and e.x1 > x:
			return e
	return null


func _should_jump(run: RunSim, rider: RiderSim, view_right: float) -> bool:
	var danger: Element = _danger(run, rider.x, view_right)
	if danger != null and rider.state == RiderSim.State.GROUND:
		var gap: float = danger.x0 - rider.x
		if danger.kind == Element.Kind.RAVINE:
			if gap < 1.4 + rider.vx * 0.05:
				return true
		elif rider.boost_time < gap / rider.vx + 0.05 and gap < rider.vx * 0.34:
			return true
		if gap < rider.vx * 1.6:
			return false
	_think += 1
	if _think % 12 != 0:
		return false
	# On a crest with room below: jump for a trick, or to reach something fun.
	var here: float = run.terrain.slope_at(rider.x)
	var soon: float = run.terrain.slope_at(minf(rider.x + rider.vx * 0.7, view_right))
	if rider.state == RiderSim.State.GROUND and soon - here > 0.22 and _idle > 1.0:
		var land: float = _landing_time(run, rider, -run.tuning.jump_velocity, view_right)
		if land > 1.0 and not _bad_landing(run, rider, land, view_right):
			return _rng.randf() < 0.6
	return false


## Seconds until the ground, from a rough look at the visible slope.
func _landing_time(run: RunSim, rider: RiderSim, extra_vy: float, view_right: float) -> float:
	var t: float = 0.0
	var vy: float = rider.vy + extra_vy
	while t < 2.6:
		t += 0.05
		var px: float = rider.x + rider.vx * t
		if px > view_right:
			break
		if rider.y + vy * t + 0.5 * run.tuning.gravity * t * t > run.terrain.y_at(px):
			break
	return t


func _bad_landing(run: RunSim, rider: RiderSim, t: float, view_right: float) -> bool:
	var px: float = rider.x + rider.vx * t
	var danger: Element = _danger(run, px - rider.vx * 0.12, view_right)
	return danger != null and danger.x0 < px + rider.vx * 0.5


func _fly(run: RunSim, rider: RiderSim, view_right: float) -> bool:
	var land: float = _landing_time(run, rider, 0.0, view_right)
	if not _was_flying:
		_was_flying = true
		_plan_flip = _rng.randf() < daring
	if run.tricks.charge >= 1.0 and rider.air_time > 0.4 and land > 0.5 and not held:
		_tap(5)
		return true
	if _near_wall(run, rider):
		return true
	var turn: float = deg_to_rad(run.tuning.flip_speed) * rider.flip_factor
	if held and _flip_left > 0.0:
		_flip_left -= RunSim.DT
		return _flip_left > 0.0
	if _plan_flip and rider.air_time > 0.05 and land > TAU / turn + 0.24:
		_flip_left = (TAU - 0.45) / turn + 0.03
		return true
	return false


func _near_wall(run: RunSim, rider: RiderSim) -> bool:
	if rider.flips_in_air > 0 or _flip_left > 0.0:
		return false
	for e: Element in run.terrain.elements:
		if e.x0 > rider.x + 3.0:
			break
		if e.kind == Element.Kind.WALL and not e.used and rider.x < e.x1 - 9.0:
			return true
	return false
