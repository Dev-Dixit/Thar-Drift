class_name RiderSim
extends RefCounted
## Mira's movement. Runs at a fixed 120 steps per second and uses no nodes.
## Angles are radians, clockwise on screen, so a backflip is negative.

enum State { SIT, PUSH, GROUND, AIR, ROPE, WALL, GLIDE, CRASH }
## What each rider can do that the others cannot.
enum Ability { REACH, BEAT, HOP, SMASH }
enum Fall { NONE, LANDING, ROCK, POT, RAVINE, CAUGHT, BEAM, CART, STORM }

const PUSH_TIME: float = 1.15
const HOLD_TO_FLIP_AFTER_JUMP: float = 0.17
const BODY: float = 0.9
const NEAR_WAIT: float = 6.0
const RIBBON_PRICE: int = 2
## From her board to the top of her head.
const TALL: float = 1.85

var state: State = State.SIT
var x: float = 0.0
var y: float = 0.0
var vx: float = 0.0
var vy: float = 0.0
## Speed along whatever she is riding on.
var speed: float = 0.0
var angle: float = 0.0
var spin: float = 0.0
var prev_x: float = 0.0
var prev_y: float = 0.0
var prev_angle: float = 0.0
var state_time: float = 0.0
var air_time: float = 0.0
var boost_time: float = 0.0
var glide_left: float = 0.0
var glide_pitch: float = 0.0
var safe_time: float = 0.0
var stumble: float = 0.0
var on_water: bool = false
var fall: Fall = Fall.NONE
var flips_in_air: int = 0
var ride: Element = null
## Seconds since she was last turning fast enough to cut a string.
var since_spin: float = 10.0
var _since_near: float = 10.0
## See content/riders.json. Dadi pays for her strength with slow flips.
var ability: Ability = Ability.REACH
var speed_factor: float = 1.0
var flip_factor: float = 1.0
var jump_factor: float = 1.0
var glide_factor: float = 1.0
var flower_factor: float = 1.0
var calm: bool = false
## Above 1 in crowded places, where there is more to see and to hit.
var drag_factor: float = 1.0

## The drum Kabir hears: seconds since the last beat, and between two.
var beat_age: float = 0.0
var beat_length: float = 1.1
## Jumps in the air that are left in this flight.
var air_jumps: int = 0

var _tuning: Tuning
var _terrain: Terrain
var _events: SimEvents
var _tricks: Tricks
var _stats: RunStats
var _since_press: float = 10.0
var _press_open: bool = false
var _press_flips: bool = false
var _held: bool = false
var _since_ground: float = 10.0
var _may_coyote: bool = false
var _rotation: float = 0.0
var _last_flower: float = -100.0
var _flower_row: int = 0
var _from_y: float = 0.0
var _carry_time: float = 0.0
## The camel she stands on or has just left, and camels in a row.
var _camel: Element = null
var camel_row: int = 0


func _init(tuning: Tuning, terrain: Terrain, events: SimEvents, tricks: Tricks, stats: RunStats) -> void:
	_tuning = tuning
	_terrain = terrain
	_events = events
	_tricks = tricks
	_stats = stats
	y = terrain.y_at(x)
	angle = atan(terrain.slope_at(x))
	_remember()


func is_grounded() -> bool:
	return state == State.GROUND or state == State.PUSH


## The middle of her body, the part that meets strings and flowers.
func middle() -> Vector2:
	return Vector2(x, y - BODY)


## How far her board is above the sand.
func height() -> float:
	return _terrain.y_at(x) - y


## The game keeps the beat together with the music that is playing.
func hear_beat(age: float, length: float) -> void:
	beat_length = maxf(length, 0.4)
	beat_age = fposmod(age, beat_length)


## How far from the string she still cuts it.
func cut_reach() -> float:
	return _tuning.string_reach + (_tuning.mira_reach if ability == Ability.REACH else 0.0)


func is_flying() -> bool:
	return state == State.AIR or state == State.GLIDE


## Mira stands up and pushes off. Control starts straight away.
func push_off() -> void:
	_set_state(State.PUSH)
	_events.add(SimEvents.Type.PUSH_OFF)


## Used by tests, "ride again" and the debug panel to start already moving.
func place(at: float, with_speed: float) -> void:
	x = at
	y = _terrain.y_at(at)
	speed = with_speed
	angle = atan(_terrain.slope_at(at))
	spin = 0.0
	_set_state(State.GROUND)
	_update_velocity_from_ground()
	_remember()


func step(dt: float, pressed: bool, released: bool, held: bool) -> void:
	_remember()
	state_time += dt
	_since_press += dt
	safe_time = maxf(safe_time - dt, 0.0)
	stumble = maxf(stumble - dt, 0.0)
	_since_near += dt
	beat_age = fposmod(beat_age + dt, beat_length)
	since_spin = 0.0 if state == State.AIR and spin < -deg_to_rad(_tuning.flip_speed) * flip_factor * 0.4 else since_spin + dt
	_held = held
	if pressed:
		_since_press = 0.0
		_press_open = true
	match state:
		State.PUSH:
			_step_push(dt)
		State.GROUND:
			_step_ground(dt)
		State.AIR:
			_step_air(dt, pressed, released)
		State.ROPE:
			_step_rope(dt)
		State.WALL:
			_step_wall(dt, pressed)
		State.GLIDE:
			_step_glide(dt, pressed)
		State.CRASH:
			_step_crash(dt)
	if state != State.CRASH and state != State.SIT:
		_touch_elements()
	_stats.top_speed = maxf(_stats.top_speed, speed)


# --------------------------------------------------------------- helpers

func _remember() -> void:
	prev_x = x
	prev_y = y
	prev_angle = angle


func _set_state(next: State) -> void:
	state = next
	state_time = 0.0


func _wants_jump() -> bool:
	return _press_open and _since_press <= _tuning.jump_buffer + 0.0001


func _update_velocity_from_ground() -> void:
	var s: float = _terrain.slope_at(x)
	var inv: float = 1.0 / sqrt(1.0 + s * s)
	vx = speed * inv
	vy = speed * s * inv


func _drag() -> float:
	var s: float = Terrain.JOIN_SLOPE / sqrt(1.0 + Terrain.JOIN_SLOPE * Terrain.JOIN_SLOPE)
	var cruise: float = _tuning.speed_cruise * speed_factor
	return drag_factor * _tuning.gravity * _tuning.slope_pull * s / (cruise * cruise)


## Shared by sand, water and rope: gravity along the slope against drag.
func _slide(dt: float, slope: float, drag: float, push: float) -> void:
	var inv: float = 1.0 / sqrt(1.0 + slope * slope)
	var top: float = _tuning.speed_max
	var a: float = _tuning.gravity * _tuning.slope_pull * slope * inv - drag * speed * speed + push
	if boost_time > 0.0:
		a += _tuning.boost_push * maxf(1.0 - speed / top, 0.0)
	var low: float = _tuning.speed_min * speed_factor
	if a < 0.0:
		a *= clampf((speed - low) / 3.0, 0.0, 1.0)
	if speed < low:
		a = maxf(a, 0.0) + (low - speed) * 2.5
	speed = minf(speed + a * dt, top)


# ----------------------------------------------------------------- ground

func _step_push(dt: float) -> void:
	# Standing up and hopping on takes a moment, then she builds up speed.
	var go: float = smoothstep(0.35, PUSH_TIME, state_time)
	speed += (6.0 + 9.0 * go) * go * dt
	x += speed * cos(angle) * dt
	y = _terrain.y_at(x)
	angle = atan(_terrain.slope_at(x))
	_update_velocity_from_ground()
	if state_time >= PUSH_TIME:
		_set_state(State.GROUND)
	if state_time > 0.5 and _wants_jump():
		_jump()


func _step_ground(dt: float) -> void:
	boost_time = maxf(boost_time - dt, 0.0)
	_tricks.step(dt, boost_time <= 0.0)
	var s: float = _terrain.slope_at(x)
	if _wants_jump():
		_jump()
		return
	var drag: float = _drag()
	if on_water:
		_slide(dt, s, drag * 0.8, _tuning.water_push)
		_stats.water_metres += speed * dt
	else:
		_slide(dt, s, drag, 0.0)
	var inv: float = 1.0 / sqrt(1.0 + s * s)
	var next_x: float = x + speed * inv * dt
	var bend: float = (_terrain.slope_at(x + 0.6) - _terrain.slope_at(x - 0.4)) * inv * inv * inv
	x = next_x
	_strain(dt)
	var in_gap: bool = _terrain.ravine_at(x) != null
	if in_gap or speed * speed * bend > _tuning.gravity * inv * _tuning.ground_stick:
		# The ground drops away faster than gravity pulls: she floats off.
		vx = speed * inv
		vy = speed * s * inv
		y += vy * dt
		_leave_ground(true)
		_events.add(SimEvents.Type.LAUNCH)
		return
	y = _terrain.y_at(x)
	angle = atan(_terrain.slope_at(x))
	_update_velocity_from_ground()


## Crumbling ground gives way when she stays on it too long.
func _strain(dt: float) -> void:
	for e: Element in _terrain.elements:
		if e.x0 > x:
			return
		if e.kind != Element.Kind.CRUMBLE or x > e.x1 or e.open:
			continue
		if e.clock < 0.0:
			e.clock = 0.0
			_events.add(SimEvents.Type.CRUMBLE_CRACK)
		if safe_time <= 0.0:
			e.clock += dt
		if e.clock >= _tuning.crumble_time:
			e.open = true


func _jump() -> void:
	var s: float = tan(angle)
	var inv: float = 1.0 / sqrt(1.0 + s * s)
	var up: Vector2 = Vector2(s * inv, -inv).lerp(Vector2.UP, _tuning.jump_up_blend).normalized()
	var power: float = _tuning.jump_velocity * jump_factor
	vx = speed * inv + up.x * power
	vy = speed * s * inv + up.y * power
	_aim(x, vx * 0.76, vx * 1.24)
	_after_jump()


func _after_jump() -> void:
	_press_open = false
	_press_flips = true
	_stats.jumps += 1
	_leave_ground(false)
	_events.add(SimEvents.Type.JUMP)


func _leave_ground(natural: bool) -> void:
	_set_state(State.AIR)
	on_water = false
	air_time = 0.0
	flips_in_air = 0
	_rotation = 0.0
	spin = 0.0
	ride = null
	_since_ground = 0.0
	_may_coyote = natural
	air_jumps = 1 if ability == Ability.HOP else 0
	if natural:
		_press_flips = false


# -------------------------------------------------------------------- air

func _will_land_within(t: float) -> bool:
	var px: float = x + vx * t
	if _terrain.ravine_at(px) != null:
		return false
	return y + vy * t + 0.5 * _tuning.gravity * t * t >= _terrain.y_at(px)


func _step_air(dt: float, pressed: bool, released: bool) -> void:
	air_time += dt
	_since_ground += dt
	boost_time = maxf(boost_time - dt, 0.0)
	if pressed:
		if _may_coyote and _since_ground <= _tuning.coyote_time + 0.0001:
			speed = sqrt(vx * vx + vy * vy)
			if _camel != null:
				_hop()
			else:
				_jump()
			return
		# A tap just before touching down is meant as a jump, not a flip.
		_press_flips = not _will_land_within(_tuning.jump_buffer + 0.05)
	if released and _press_flips and air_time > _since_press and _since_press < _tuning.quick_tap:
		if air_jumps > 0:
			_jump_in_air()
		elif _tricks.charge >= 1.0:
			_start_glide()
			return
	vy += _tuning.gravity * dt
	_turn(dt)
	_move_air(dt)
	_check_ceiling()
	if state == State.AIR:
		_check_surfaces()
	if state == State.AIR:
		_check_ground()


## Tara jumps once more from nothing but air.
func _jump_in_air() -> void:
	air_jumps -= 1
	_stats.air_jumps += 1
	vy = minf(vy, 0.0) * 0.5 - _tuning.air_jump
	_events.add(SimEvents.Type.AIR_JUMP)


func _turn(dt: float) -> void:
	var top: float = deg_to_rad(_tuning.flip_speed) * flip_factor
	var flipping: bool = _held and _press_flips
	if flipping and _since_press >= air_time - 0.0001 and air_time < HOLD_TO_FLIP_AFTER_JUMP:
		flipping = false
	var rate: float = top / maxf(_tuning.flip_ramp, 0.01)
	if flipping:
		spin = move_toward(spin, -top, rate * dt)
	else:
		var goal: float = atan(_terrain.slope_at(x + vx * 0.22))
		var error: float = angle_difference(angle, goal)
		var settle: float = deg_to_rad(_tuning.settle_speed)
		var help: float = 1.0 - smoothstep(1.7, 2.7, absf(error))
		var want: float = clampf(error * _tuning.settle_gain, -settle, settle) * help
		spin = move_toward(spin, want, rate * 0.55 * dt)
	angle += spin * dt
	_rotation -= spin * dt
	var done: int = floori((_rotation + deg_to_rad(42.0)) / TAU)
	if done > flips_in_air:
		flips_in_air = done
		_stats.flips += 1
		_stats.best_flip = maxi(_stats.best_flip, done)
		if done == 1:
			_tricks.add(Tricks.Trick.FLIP)
		elif done == 2:
			_stats.doubles += 1
			_tricks.add(Tricks.Trick.DOUBLE)
		else:
			_stats.triples += 1
			_tricks.add(Tricks.Trick.TRIPLE)
		_events.add(SimEvents.Type.FLIP, float(done))


func _move_air(dt: float) -> void:
	_from_y = y
	x += vx * dt
	y += vy * dt
	speed = minf(sqrt(vx * vx + vy * vy), _tuning.speed_max)


## Ropes, awnings and walls can all be met in the air.
func _check_surfaces() -> void:
	for e: Element in _terrain.elements:
		if e.x0 > x:
			break
		if e.x1 < x:
			continue
		if (e.kind == Element.Kind.ROPE or e.kind == Element.Kind.ROOF or e.kind == Element.Kind.CAMEL) and vy > 0.0 and x < e.x1 - (1.0 if e.kind != Element.Kind.CAMEL else 0.2):
			var line: float = e.line_y(x, _tuning.rope_sag)
			if y >= line and _from_y <= e.line_y(maxf(prev_x, e.x0), _tuning.rope_sag) + 0.05:
				var tilt: float = absf(angle_difference(angle, atan2(vy, vx)))
				if tilt < deg_to_rad(80.0):
					_catch_rope(e)
					return
		elif e.kind == Element.Kind.AWNING and vy > 0.0:
			var cloth: float = e.awning_y(x)
			if y >= cloth and _from_y <= e.awning_y(prev_x) + 0.05:
				_bounce(e)
				return
		elif e.kind == Element.Kind.WALL and _held and not e.used and x < e.x1 - 8.0:
			var ground: float = _terrain.y_at(x)
			if y > ground - e.h + 1.8 and y < ground - 1.3 and air_time > 0.12:
				_catch_wall(e)
				return


## Under the ground a high jump ends at the ceiling and costs the ribbons.
func _check_ceiling() -> void:
	for e: Element in _terrain.elements:
		if e.x0 > x:
			return
		if e.kind != Element.Kind.TUNNEL or x > e.x1:
			continue
		var top: float = _terrain.y_at(x) - e.h + TALL
		if y < top:
			y = minf(top, y + 0.16)
			if vy < -0.5:
				_tricks.end_chain()
				tug(0.94)
				_events.add(SimEvents.Type.BONK)
			vy = maxf(vy, 1.0)


func _check_ground() -> void:
	var gap: Element = _terrain.ravine_at(x)
	var ground: float = _terrain.y_at(x)
	if gap != null:
		if y > ground + 0.5 and safe_time <= 0.0:
			_check_far_side(gap, ground)
		return
	if y < ground:
		return
	if y - ground > 1.1 and _terrain.ravine_at(prev_x) != null:
		crash(Fall.RAVINE)
		return
	y = ground
	_land()


func _check_far_side(gap: Element, ground: float) -> void:
	if y > ground + 5.0 or x + vx * 0.02 > gap.x1:
		crash(Fall.RAVINE)


func _land() -> void:
	_camel = null
	camel_row = 0
	var s: float = _terrain.slope_at(x)
	var inv: float = 1.0 / sqrt(1.0 + s * s)
	var goal: float = atan(s)
	var off: float = absf(angle_difference(angle, goal))
	var force: float = maxf((vy - vx * s) * inv, 0.0)
	if off > deg_to_rad(_tuning.crash_angle) and safe_time <= 0.0:
		crash(Fall.LANDING)
		return
	# Pumping: a downhill turns the fall into speed, flat or rising sand eats some.
	var flight: float = clampf(air_time / 0.9, 0.0, 1.0)
	var downhill: float = clampf((s - 0.2) / 0.3, 0.0, 1.0)
	var blunt: float = clampf((0.14 - s) / 0.25, 0.0, 1.0)
	speed = maxf(vx * inv + vy * s * inv, vx * 0.985) * (1.0 - _tuning.pump_loss * blunt * flight)
	speed = clampf(speed + _tuning.pump_gain * downhill * flight * (1.0 - speed / (_tuning.speed_max * 1.15)), 0.0, _tuning.speed_max)
	if downhill > 0.5 and flight > 0.5:
		_events.add(SimEvents.Type.PUMP, downhill * flight)
	angle = goal
	spin = 0.0
	if air_time > 0.5:
		_stats.big_airs += 1
	if off > deg_to_rad(_tuning.clean_angle) and safe_time <= 0.0:
		_land_sloppy(force)
		return
	var worth: bool = _tricks.pending > 0
	var perfect: bool = off <= deg_to_rad(_tuning.perfect_angle) and worth
	_set_state(State.GROUND)
	if worth:
		var count: int = mini(_tricks.ribbons, Tricks.MAX_RIBBONS)
		speed = minf(speed + (_tuning.boost_perfect if perfect else _tuning.boost_clean), _tuning.speed_max)
		boost_time = maxf(boost_time, _tuning.boost_time * (1.4 if perfect else 1.0) + _tuning.boost_ribbon * float(count))
		_stats.count_perfect(perfect)
		_tricks.bank(perfect)
		_events.add(SimEvents.Type.LAND_PERFECT if perfect else SimEvents.Type.LAND_CLEAN, force)
	elif air_time > 0.2:
		_events.add(SimEvents.Type.LAND, force)
	if ability == Ability.BEAT and air_time > 0.35 and minf(beat_age, beat_length - beat_age) <= _tuning.beat_window:
		speed = minf(speed + _tuning.beat_boost, _tuning.speed_max)
		boost_time = maxf(boost_time, 1.2)
		_stats.beats += 1
		_events.add(SimEvents.Type.BEAT)
	_update_velocity_from_ground()


## Still on the board, but the chain, its points and a lot of speed are gone.
func _land_sloppy(force: float) -> void:
	_set_state(State.GROUND)
	speed = maxf(speed * _tuning.sloppy_speed, _tuning.speed_min * 0.8)
	boost_time = 0.0
	stumble = 0.7
	_tricks.end_chain()
	_stats.count_perfect(false)
	_stats.sloppies += 1
	_events.add(SimEvents.Type.LAND_SLOPPY, force)
	_update_velocity_from_ground()


# ------------------------------------------------------------------- rope

func _catch_rope(e: Element) -> void:
	ride = e
	e.load_x = x
	e.load_amount = 0.0
	speed = clampf(maxf(sqrt(vx * vx + vy * vy) * 0.96, vx), 0.0, _tuning.speed_max)
	spin = 0.0
	_set_state(State.ROPE)
	if e.kind == Element.Kind.CAMEL:
		_ride_camel(e)
		return
	var is_rope: bool = e.kind == Element.Kind.ROPE
	if not e.used:
		e.used = true
		if is_rope:
			_stats.ropes += 1
		else:
			_stats.roofs += 1
		_tricks.add(Tricks.Trick.ROPE if is_rope else Tricks.Trick.ROOF)
	_events.add(SimEvents.Type.ROPE_ON if is_rope else SimEvents.Type.ROOF_ON, vy)


## Every back in a row is worth more and rings the next note of the tune.
func _ride_camel(e: Element) -> void:
	_camel = e
	e.bounce_age = 0.0
	if not e.used:
		e.used = true
		camel_row += 1
		_stats.camels += 1
		_stats.camel_row = maxi(_stats.camel_row, camel_row)
		if camel_row % 3 == 1:
			_tricks.add(Tricks.Trick.CAMEL)
		else:
			_tricks.add_bonus(Tricks.Trick.CAMEL)
		_tricks.add_points(20.0 * float(camel_row))
	_events.add(SimEvents.Type.CAMEL, float(camel_row))


## From one back to the next. A press in time always carries her there: what
## counts is the beat, not the distance.
func _hop() -> void:
	vx = speed
	vy = -_tuning.camel_hop
	_aim(_camel.x1, 0.0, 34.0)
	_after_jump()


## Bends a jump a little so that it comes down on the next back after from, if
## the speed that needs is within the limits.
func _aim(from: float, low: float, high: float) -> void:
	for e: Element in _terrain.elements:
		if e.kind != Element.Kind.CAMEL or e.x0 <= from:
			continue
		var time: float = 1.0
		for i: int in 3:
			var drop: float = e.y0 + _terrain.slope_at(e.x0) * _tuning.camel_speed * time - y
			var root: float = vy * vy + 2.0 * _tuning.gravity * drop
			if root < 1.0:
				return
			time = (-vy + sqrt(root)) / _tuning.gravity
		var want: float = ((e.x0 + e.x1) * 0.5 + _tuning.camel_speed * time - x) / time
		if want >= low and want <= high:
			vx = want
			return
		if want > high:
			return


func _step_rope(dt: float) -> void:
	var e: Element = ride
	if e.kind == Element.Kind.CAMEL and _wants_jump():
		_leave_ride(SimEvents.Type.ROPE_OFF)
		_hop()
		return
	if _wants_jump():
		_leave_ride(SimEvents.Type.ROPE_OFF)
		var power: float = _tuning.jump_velocity * jump_factor
		vy = minf(vy, 2.0) - power * 0.95
		_after_jump()
		return
	var sag: float = _tuning.rope_sag
	var is_rope: bool = e.kind == Element.Kind.ROPE
	_tricks.step(dt, true, 1)
	e.load_amount = move_toward(e.load_amount, 1.0, dt * 5.0)
	var s: float = clampf((e.line_y(x + 0.5, sag) - e.line_y(x - 0.5, sag)), -0.6, 0.8)
	_slide(dt, s, _drag() * (0.8 if is_rope else 0.9), 0.6)
	var inv: float = 1.0 / sqrt(1.0 + s * s)
	x += speed * inv * dt
	if is_rope:
		_stats.rope_metres += speed * dt
	elif e.kind == Element.Kind.ROOF:
		_stats.roof_metres += speed * dt
	_tricks.add_points(_carry(dt))
	if x >= e.x1:
		vx = speed * inv
		vy = speed * s * inv
		y += vy * dt
		_leave_ride(SimEvents.Type.ROPE_OFF)
		_leave_ground(true)
		return
	e.load_x = x
	y = e.line_y(x, sag)
	vx = speed * inv
	vy = speed * s * inv
	angle = lerp_angle(angle, atan(s), 1.0 - exp(-14.0 * dt))


## Spreads whole points over time so nothing is lost to rounding.
func _carry(dt: float) -> float:
	_carry_time += dt
	if _carry_time > 0.25:
		_carry_time = 0.0
		return 10.0
	return 0.0


func _leave_ride(event: SimEvents.Type) -> void:
	if ride != null and ride.kind != Element.Kind.CAMEL:
		_camel = null
	if ride != null:
		ride.load_amount = 0.0
	_events.add(event)
	ride = null


# ------------------------------------------------------------------- wall

func _catch_wall(e: Element) -> void:
	ride = e
	e.used = true
	speed = clampf(maxf(vx, speed * 0.97), 0.0, _tuning.speed_max)
	spin = 0.0
	_set_state(State.WALL)
	_stats.walls += 1
	_tricks.add(Tricks.Trick.WALL)
	_events.add(SimEvents.Type.WALL_ON)


func _step_wall(dt: float, pressed: bool) -> void:
	var e: Element = ride
	if pressed:
		_leave_ride(SimEvents.Type.WALL_OFF)
		vy = minf(vy, 1.0) - _tuning.jump_velocity * jump_factor
		_after_jump()
		return
	var s: float = _terrain.slope_at(x)
	_tricks.step(dt, true, 1)
	_slide(dt, maxf(s, 0.05), _drag(), 1.5)
	vx = move_toward(vx, speed, 20.0 * dt)
	vy = lerpf(vy, vx * s + 0.9, 1.0 - exp(-7.0 * dt))
	_move_air(dt)
	speed = vx
	_stats.wall_metres += vx * dt
	_tricks.add_points(_carry(dt))
	angle = lerp_angle(angle, atan2(vy, vx) - 0.12, 1.0 - exp(-10.0 * dt))
	if y > _terrain.y_at(x) - 0.4 or x > e.x1 - 0.8:
		_leave_ride(SimEvents.Type.WALL_OFF)
		_leave_ground(true)


func _bounce(e: Element) -> void:
	y = e.awning_y(x)
	vy = -_tuning.awning_bounce * sqrt(jump_factor)
	e.bounce_age = 0.0
	_stats.awnings += 1
	_leave_ground(false)
	_press_flips = _held
	_tricks.add(Tricks.Trick.AWNING)
	_events.add(SimEvents.Type.AWNING)


# ------------------------------------------------------------------ glide

func _start_glide() -> void:
	_set_state(State.GLIDE)
	glide_left = _tuning.glide_time * glide_factor
	glide_pitch = clampf(atan2(vy, vx), -0.5, 0.5)
	spin = 0.0
	_stats.glides += 1
	_tricks.add(Tricks.Trick.GLIDE)
	_events.add(SimEvents.Type.GLIDE_ON)


func _step_glide(dt: float, pressed: bool) -> void:
	air_time += dt
	glide_left -= dt
	if _terrain.is_deep(x):
		# There is no wind to carry a kite at the bottom of a well.
		glide_left = 0.0
	_stats.glide_seconds += dt
	_tricks.step(dt, true, 1)
	_tricks.charge = clampf(glide_left / (_tuning.glide_time * glide_factor), 0.0, 0.99)
	_tricks.add_points(_carry(dt))
	if pressed:
		_press_open = _will_land_within(_tuning.jump_buffer + 0.05)
	var goal: float = -deg_to_rad(_tuning.glide_up) if _held else deg_to_rad(_tuning.glide_down)
	var v: float = sqrt(vx * vx + vy * vy)
	# Too slow to climb: the nose drops by itself, like a real kite.
	goal = lerpf(0.16, goal, smoothstep(8.0, 13.0, v))
	glide_pitch = lerpf(glide_pitch, goal, 1.0 - exp(-4.0 * dt))
	v += (_tuning.gravity * 0.5 * sin(glide_pitch) - 0.0075 * v * v + 1.2) * dt
	v = clampf(v, 7.0, _tuning.speed_max)
	var blend: float = 1.0 - exp(-6.0 * dt)
	vx = lerpf(vx, v * cos(glide_pitch), blend)
	vy = lerpf(vy, v * sin(glide_pitch), blend)
	angle = lerp_angle(angle, glide_pitch, 1.0 - exp(-7.0 * dt))
	_move_air(dt)
	if glide_left <= 0.0:
		_tricks.charge = 0.0
		_set_state(State.AIR)
		_press_flips = false
		_may_coyote = false
		_rotation = 0.0
		_events.add(SimEvents.Type.GLIDE_OFF)
		return
	_check_surfaces()
	if state == State.GLIDE:
		_check_ground()
	if state != State.GLIDE:
		_tricks.charge = 0.0
		_events.add(SimEvents.Type.GLIDE_OFF)


# ------------------------------------------------------- things she touches

func _touch_elements() -> void:
	var water: bool = false
	var reach: float = _tuning.flower_radius * flower_factor
	for e: Element in _terrain.elements:
		if e.x0 > x + reach:
			break
		if e.x1 < prev_x - reach:
			continue
		match e.kind:
			Element.Kind.FLOWERS:
				_pick_flowers(e, reach)
			Element.Kind.WATER:
				if state == State.GROUND and x > e.x0 and x < e.x1:
					water = true
			Element.Kind.RAVINE:
				if not e.used and x > e.x1 and state != State.CRASH:
					e.used = true
					_stats.ravines += 1
					if state == State.AIR or state == State.GLIDE:
						_tricks.add(Tricks.Trick.RAVINE)
					_events.add(SimEvents.Type.RAVINE)
			Element.Kind.ROCK, Element.Kind.POT, Element.Kind.CART:
				_hit(e)
			Element.Kind.BEAM:
				_pass_beam(e)
			Element.Kind.CRUMBLE:
				if not e.used and x > e.x1:
					e.used = true
					if e.clock >= 0.0 and state != State.CRASH:
						_stats.crumbles += 1
						if is_flying():
							_tricks.add(Tricks.Trick.CRUMBLE)
						_events.add(SimEvents.Type.CRUMBLE)
	if water != on_water:
		on_water = water
		_events.add(SimEvents.Type.WATER_ON if water else SimEvents.Type.WATER_OFF)


func _pick_flowers(e: Element, reach: float) -> void:
	var r2: float = reach * reach
	var cy: float = y - BODY
	for i: int in e.points.size():
		if e.taken[i] != 0:
			continue
		var p: Vector2 = e.points[i]
		var dx: float = p.x - x
		var dy: float = p.y - cy
		if dx * dx + dy * dy > r2:
			continue
		e.taken[i] = 1
		_flower_row = _flower_row + 1 if x - _last_flower < 14.0 else 1
		_last_flower = x
		_stats.flowers += 1
		_stats.flower_row = maxi(_stats.flower_row, _flower_row)
		_stats.score += 5
		_tricks.add_charge(_tuning.charge_flower)
		_events.add(SimEvents.Type.FLOWER, float(_flower_row))


## Rocks, pots and carts. Two ribbons buy a way through, otherwise she falls.
func _hit(e: Element) -> void:
	if e.broken or e.used or x < e.x0 or state == State.CRASH:
		return
	if prev_x > e.x1:
		e.used = true
		if e.closest < _tuning.near_gap and _since_near >= NEAR_WAIT and is_flying():
			_since_near = 0.0
			_stats.near_misses += 1
			_tricks.add_bonus(Tricks.Trick.NEAR)
			_events.add(SimEvents.Type.NEAR_MISS)
		return
	var top: float = _terrain.y_at(x) - e.h
	if e.kind != Element.Kind.CART:
		# The rock is round: its edges are lower than its middle.
		var f: float = clampf(absf(x - (e.x0 + e.x1) * 0.5) / ((e.x1 - e.x0) * 0.5), 0.0, 1.0)
		top = _terrain.y_at(x) - e.h * 0.85 * sqrt(1.0 - f * f)
	e.closest = minf(e.closest, top - y)
	if y < top:
		return
	if e.kind == Element.Kind.CART and vy > 1.0 and is_flying() and prev_y <= top + 0.45:
		_bounce_on_hay(e, top)
		return
	if _pay(e):
		return
	match e.kind:
		Element.Kind.ROCK:
			crash(Fall.ROCK)
		Element.Kind.POT:
			e.broken = true
			crash(Fall.POT)
		_:
			crash(Fall.CART)


## Breaks an obstacle for two ribbons. False means she could not pay.
func _pay(e: Element) -> bool:
	if safe_time > 0.0:
		e.broken = true
		return true
	if e.kind == Element.Kind.ROCK and ability == Ability.SMASH:
		_stats.smashes += 1
	elif not _tricks.spend(RIBBON_PRICE):
		e.broken = calm
		return false
	e.broken = true
	match e.kind:
		Element.Kind.ROCK:
			_stats.rocks_broken += 1
			_tricks.add_bonus(Tricks.Trick.ROCK)
			_events.add(SimEvents.Type.ROCK_BREAK)
		Element.Kind.POT:
			_stats.pots += 1
			_tricks.add_bonus(Tricks.Trick.POT)
			_events.add(SimEvents.Type.POT)
		_:
			_events.add(SimEvents.Type.CART_BREAK, 1.0 if e.kind == Element.Kind.BEAM else 0.0)
	if state == State.GROUND:
		_tricks.bank(false)
	return true


func _bounce_on_hay(e: Element, top: float) -> void:
	y = top
	vy = -_tuning.cart_bounce * sqrt(jump_factor)
	e.used = true
	e.bounce_age = 0.0
	_stats.carts += 1
	_leave_ground(false)
	_press_flips = _held
	_tricks.add(Tricks.Trick.CART)
	_events.add(SimEvents.Type.CART)


## A low beam: fine on the sand, bad for anyone in the middle of a jump.
func _pass_beam(e: Element) -> void:
	if e.used or e.broken or x < e.x0:
		return
	var up: float = height()
	if is_flying() and up > 0.45 and up < e.h + 0.65:
		if not _pay(e):
			crash(Fall.BEAM)
		return
	if x > e.x1:
		e.used = true
		_stats.beams += 1
		_events.add(SimEvents.Type.BEAM)


## A yank from behind: the guard's lasso, or a rival's string.
func tug(keep: float) -> void:
	speed *= keep
	vx *= keep
	stumble = 0.7
	boost_time = 0.0
	if state == State.GROUND:
		_update_velocity_from_ground()


# ------------------------------------------------------------------ crash

func crash(reason: Fall) -> void:
	fall = reason
	camel_row = 0
	if ride != null:
		_leave_ride(SimEvents.Type.ROPE_OFF)
	_tricks.end_chain()
	_stats.count_perfect(false)
	boost_time = 0.0
	on_water = false
	if reason == Fall.BEAM:
		vx *= 0.4
	_set_state(State.CRASH)
	if reason == Fall.RAVINE:
		vx = minf(vx, 1.0) * 0.1
		spin = -1.5
	else:
		vx *= 0.62
		vy = -minf(absf(vy) * 0.25 + 3.2, 6.5)
		spin = 7.5
	_events.add(SimEvents.Type.CRASH, float(reason))


func _step_crash(dt: float) -> void:
	vy += _tuning.gravity * dt
	x += vx * dt
	y += vy * dt
	angle += spin * dt
	speed = absf(vx)
	if fall == Fall.RAVINE:
		if state_time > 1.2:
			vy = 0.0
			vx = 0.0
			spin = 0.0
		return
	var ground: float = _terrain.y_at(x)
	if y >= ground and _terrain.ravine_at(x) == null:
		y = ground
		vy = -vy * 0.3 if vy > 3.0 else 0.0
		vx *= exp(-2.4 * dt)
		var lying: float = atan(_terrain.slope_at(x)) + TAU * ceilf((angle - 0.5) / TAU)
		spin = (lying - angle) * 7.0
		if absf(vx) < 0.25:
			vx = 0.0


## A gust from below, in the middle of a flight.
func lift(power: float) -> void:
	vy = minf(vy, -power)
	air_time = minf(air_time, 0.4)


## Second chance and calm mode: the kite lifts her back onto the sand.
func recover() -> void:
	var gap: bool = fall == Fall.RAVINE
	fall = Fall.NONE
	safe_time = 3.0
	stumble = 0.9
	angle = wrapf(angle, -PI, PI)
	if gap:
		_set_state(State.GLIDE)
		var e: Element = _terrain.ravine_at(x)
		var edge: float = e.x1 if e != null else x
		if e != null and e.kind == Element.Kind.BRIDGE:
			# The planks here hang on for one more moment.
			e.load_x = x - 24.0
			edge = x
		vx = clampf((edge - x) * 0.9 + 10.0, 10.0, 17.0)
		vy = -20.0
		y = minf(y, _terrain.y_at(x) + 3.0)
		glide_left = 1.6
		glide_pitch = -0.6
		angle = -0.3
	else:
		angle = atan(_terrain.slope_at(x))
		speed = maxf(vx, 7.0)
		if y >= _terrain.y_at(x) - 0.05 and _terrain.ravine_at(x) == null:
			_set_state(State.GROUND)
			y = _terrain.y_at(x)
		else:
			_leave_ground(true)
			_may_coyote = false
	spin = 0.0
	_events.add(SimEvents.Type.RECOVER)
