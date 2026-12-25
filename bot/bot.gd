class_name Bot
extends RefCounted
## Plays with the single button and only what is on the screen. It knows where
## the visible things are, how fast it goes and which way the board points,
## and it imagines where a jump would take it.

const LOOK: float = 0.05
const FAR: float = 99.0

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
# What the last imagined flight met.
var _land: float = 0.0
var _land_angle: float = 0.0
var _string: float = FAR
var _blocked: bool = false
var _far_side: Element = null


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
				_flip_left = 0.0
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


## Nearest visible danger ahead of x that wants a jump.
func _danger(run: RunSim, x: float, view_right: float) -> Element:
	for e: Element in run.terrain.elements:
		if e.x0 > view_right:
			break
		if e.needs_jump() and not e.broken and not e.used and e.x1 > x:
			return e
	return null


func _should_jump(run: RunSim, rider: RiderSim, view_right: float) -> bool:
	var chaser: ChaserSim = run.chaser
	if chaser.state == ChaserSim.State.CHASE:
		if chaser.noose() > 0.25 and rider.state == RiderSim.State.GROUND:
			return true
		if chaser.ahead and chaser.x > rider.x:
			return chaser.x - rider.x - 1.5 < (rider.vx - chaser.speed) * 0.30
	_think += 1
	if rider.state == RiderSim.State.ROPE and rider.ride != null and rider.ride.kind == Element.Kind.CAMEL:
		# On a camel: a press on the beat, though not always in time.
		return rider.state_time > 0.03 and _rng.randf() < 0.11
	if rider.state == RiderSim.State.ROPE:
		return _leave_line(run, rider, view_right)
	var danger: Element = _danger(run, rider.x, view_right)
	if danger != null:
		var gap: float = danger.x0 - rider.x
		if danger.kind == Element.Kind.CRUMBLE and gap <= 0.0:
			# On ground that gives way: leave as soon as the jump reaches firm sand.
			if _think % 3 != 0:
				return false
			_imagine(run, rider, -run.tuning.jump_velocity * rider.jump_factor, view_right)
			return rider.x + rider.vx * _land > danger.x1 + 0.5 or danger.clock > 0.5
		if danger.kind == Element.Kind.RAVINE:
			if gap < 1.4 + rider.vx * 0.05:
				return true
		elif danger.kind != Element.Kind.CRUMBLE:
			var pair: bool = _has_pair(run, danger)
			if gap < rider.vx * (0.16 if pair else 0.34 if danger.kind != Element.Kind.CART else 0.26):
				return true
		if gap < rider.vx * 1.6:
			return false
	if run.terrain.is_deep(rider.x) and rider.x > run.terrain.tunnel_start(rider.x):
		return false
	if _think % 12 != 0:
		return false
	_imagine(run, rider, -run.tuning.jump_velocity * rider.jump_factor, view_right)
	if _blocked:
		return false
	var flip: float = _flip_time(run, rider) + 0.17
	var duel: DuelSim = run.duel
	if duel.state == DuelSim.State.FIGHT and _idle > 0.4 and rider.speed < run.tuning.speed_max:
		return duel.striking and _land > flip + 0.16
	# A rival's string: jump when it can be met in the middle of a flip.
	if _string < FAR:
		return _string > 0.32 and _string < flip - 0.05 and _land > flip + 0.2
	# The storm is behind her: any trick that fits is worth it now.
	if run.moment.kind == MomentSim.STORM and _idle > 0.35 and _land > flip + 0.14:
		return _rng.randf() < daring
	# On a crest with room below: jump for a trick, or to reach something fun.
	if _far_side != null and _idle > 0.8:
		return _rng.randf() < 0.5
	if _idle > 1.0 and _land > flip + 0.18:
		return _rng.randf() < 0.6
	return false


func _has_pair(run: RunSim, first: Element) -> bool:
	for e: Element in run.terrain.elements:
		if e.x0 > first.x0:
			return e.paired and e.x0 - first.x0 < 20.0 if e.is_hazard() else _has_pair(run, e)
	return false


## Near the end of a rope or roof: jump if there is something to reach, or
## room for a flip.
func _leave_line(run: RunSim, rider: RiderSim, view_right: float) -> bool:
	if rider.ride == null or rider.state_time < 0.15:
		return false
	var rest: float = rider.ride.x1 - rider.x
	if rest > rider.vx * 0.5 or _think % 6 != 0:
		return false
	_imagine(run, rider, -run.tuning.jump_velocity * 0.95 * rider.jump_factor - rider.vy, view_right)
	if _blocked:
		return false
	if _far_side != null:
		return rest < rider.vx * 0.22
	return _string > _flip_time(run, rider) and rest < rider.vx * 0.12 and _land > _flip_time(run, rider) + 0.4


func _flip_time(run: RunSim, rider: RiderSim) -> float:
	return (TAU - 0.45) / (deg_to_rad(run.tuning.flip_speed) * rider.flip_factor) + 0.08


## Follows a flight over the visible world: when it lands, when it meets a
## string, whether it ends badly and which rope, roof or awning it reaches.
func _imagine(run: RunSim, rider: RiderSim, extra_vy: float, view_right: float) -> void:
	_land = 0.0
	_string = FAR
	_blocked = false
	_far_side = null
	var vy: float = rider.vy + extra_vy
	var t: float = 0.0
	while t < 2.8:
		t += LOOK
		var px: float = rider.x + rider.vx * t
		var py: float = rider.y + vy * t + 0.5 * run.tuning.gravity * t * t
		var falling: bool = vy + run.tuning.gravity * t > 0.0
		if px > view_right:
			break
		var ground: float = run.terrain.y_at(px)
		for e: Element in run.terrain.elements:
			if e.x0 > px:
				break
			if e.x1 < px - 1.0 or e.used or e.broken:
				continue
			match e.kind:
				Element.Kind.RIVAL:
					if _string >= FAR and ground - py > 1.0 and e.string_distance(Vector2(px, py - RiderSim.BODY)) < run.tuning.string_reach:
						_string = t
				Element.Kind.BEAM:
					if ground - py < e.h + 0.9 and ground - py > 0.2:
						_blocked = true
				Element.Kind.ROPE, Element.Kind.ROOF:
					if falling and _far_side == null and e != rider.ride and px < e.x1 - 2.0 and absf(py - e.line_y(px, 0.7)) < 0.9:
						_far_side = e
				Element.Kind.CAMEL:
					# It walks on while she is in the air.
					var there: float = px - (run.tuning.camel_speed * t if e.clock >= 0.0 else 0.0)
					if falling and _far_side == null and there > e.x0 and there < e.x1 and absf(py - e.awning_y(there)) < 0.9:
						_far_side = e
				Element.Kind.AWNING:
					if falling and _far_side == null and px < e.x1 and absf(py - e.awning_y(px)) < 0.9:
						_far_side = e
		_land = t
		if py > ground - 0.3 and (falling or t > 0.3):
			break
	var end: float = rider.x + rider.vx * _land
	_land_angle = atan(run.terrain.slope_at(end))
	var danger: Element = _danger(run, end - rider.vx * 0.12, view_right)
	if danger != null and danger.x0 < end + rider.vx * 0.4 and _far_side == null:
		_blocked = true


func _fly(run: RunSim, rider: RiderSim, view_right: float) -> bool:
	if held and _flip_left > 0.0:
		_flip_left -= RunSim.DT
		return _flip_left > 0.0
	_imagine(run, rider, 0.0, view_right)
	if not _was_flying:
		_was_flying = true
		_plan_flip = _rng.randf() < daring
	if run.tricks.charge >= 1.0 and rider.air_time > 0.4 and _land > 0.5 and not held and _string >= FAR:
		_tap(5)
		return true
	if _near_wall(run, rider):
		return true
	var duel: bool = run.duel.state == DuelSim.State.FIGHT and run.duel.striking
	# How far the board still has to turn to come down flat on the sand there.
	var turn: float = fposmod(rider.angle - _land_angle, TAU)
	if turn < 1.5:
		turn += TAU
	var flip: float = (turn - 0.45) / (deg_to_rad(run.tuning.flip_speed) * rider.flip_factor) + 0.08
	# A flip has to be under way when the string arrives, not over before.
	var good_time: bool = _string >= FAR or _string < flip + 0.02
	if (_plan_flip or _string < FAR or duel) and good_time and rider.air_time > 0.05 and _land > flip + (0.18 if rider.flips_in_air == 0 else 0.3) and _far_side == null:
		_flip_left = flip - 0.05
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
