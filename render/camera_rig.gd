class_name CameraRig
extends RefCounted
## Decides what part of the world is on screen. Pure numbers, no nodes, so the
## fairness tests can use exactly the camera the player sees.

## Every danger must be seen for 1.2 seconds. The camera works out where she will
## be this much later, slope and speed included, so it needs no wide reserve.
const SEE_AHEAD: float = 1.31
## A danger that will need its warning soon is fetched into the picture this
## early, so staying close over empty sand never costs a warning.
const FETCH: float = 1.55
## The same at top speed, where there is no room to spare.
const FETCH_FAST: float = 1.38
## Her height standing on the board, in metres.
const TALL: float = 2.75
## She is never smaller than this part of the picture height (20:9 and wider).
const SMALLEST: float = 0.1145
## In normal riding she stays at least this big. Only dangers may widen the picture.
const NORMAL: float = 0.175
const EARLY: float = 0.6
const CLOSE_TIME: float = 0.9
## The same after a high flight or a slowdown.
## How fast the picture closes in before a landing, and the most it ever may,
## as a share of its width per second.
const CLOSE_RATE: float = 0.4
const MOST_CLOSING: float = 1.4
const BACK_TIME: float = 0.22
## In the air it waits: she may come down much faster than she went up.
const BACK_TIME_AIR: float = 0.6
const SHAKE_TIME: float = 0.14

## Centre of the view in metres, and the visible width in metres.
var x: float = 0.0
var y: float = 0.0
var width: float = 40.0
var aspect: float = 1600.0 / 720.0
## 1 on the title, 0 during a run.
var title: float = 0.0
var reduced_motion: bool = false
## 1 while the guard is behind her: she moves towards the middle so he shows.
var chase: float = 0.0
## The same for a storm or falling planks at her heels.
var pursued: float = 0.0
var goal_width: float = 40.0
var goal_y: float = 0.0
## The kite of a duel, kept in the picture. Far below when there is none.
var duel_y: float = 1.0e9
var _kick: float = 0.0
var _width_v: float = 0.0
var _offset: float = 0.0
var _offset_v: float = 0.0
var _dip: float = 0.0
var _dip_v: float = 0.0
var _shake: float = 0.0
var _pace: float = 0.0
var _goal_before: float = 0.0
var _x_before: float = 0.0
var _lead: float = 0.0
## How fast she comes down, in metres per second.
var _fall_speed: float = 0.0
var _y_before: float = 0.0
var _breath: float = 0.0
var _breath_time: float = 0.0
## 0 to 1 while she lies in the sand: the camera wants to see what happens.
var interest: float = 0.0
var _tuning: Tuning


func _init(tuning: Tuning) -> void:
	_tuning = tuning


func height() -> float:
	return width / aspect


## The width that is drawn, a touch closer during a kick.
func shown_width() -> float:
	return width * (1.0 - 0.09 * _kick + 0.022 * _breath)


func left() -> float:
	return x - width * 0.5


func right() -> float:
	return x + width * 0.5


func top() -> float:
	return y - height() * 0.5


func bottom() -> float:
	return y + height() * 0.5


## The place she reaches in this many seconds, rolling down what lies ahead.
func _reach(terrain: Terrain, rx: float, ry: float, vx: float, see: float) -> float:
	var px: float = rx
	# A landing can make her faster in one moment, so that is counted already.
	var high: float = terrain.y_at(rx) - ry
	var v: float = vx + minf(high * 0.8, 2.4)
	if _fall_speed > 1.0 and high > 0.1 and high < _fall_speed * 0.6:
		# Coming down on a slope turns the fall into speed.
		var lean: float = terrain.slope_at(rx + vx * high / _fall_speed)
		v = maxf(v, minf((vx + (_fall_speed + 4.0) * lean) / (1.0 + lean * lean), _tuning.speed_max))
	for i: int in 7:
		var s: float = terrain.slope_at(px)
		var flat: float = 1.0 / (1.0 + s * s)
		v = clampf(v + _tuning.gravity * _tuning.slope_pull * s * flat * see / 7.0 * 0.8, vx * 0.95, _tuning.speed_max)
		px += v * see / 7.0
	return px


## Works out where the camera wants to be, for a rider at this place and speed.
func aim(terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	_pace = lerpf(_pace, vx, 0.06)
	var ground: float = terrain.y_at(rx)
	var far: float = _reach(terrain, rx, ry, vx, SEE_AHEAD) + 0.6
	var fetch: float = _reach(terrain, rx, ry, vx, lerpf(FETCH, FETCH_FAST, smoothstep(23.0, 29.0, vx))) + 0.6
	var ahead: float = 1.0 - _rider_at()
	var wide: float = maxf(_tuning.cam_width_min, (far - rx) / ahead)
	# Highest and lowest things that must stay visible.
	var high: float = ry - TALL - 0.6
	var low: float = maxf(ground, ry) + 0.7
	var middle: float = 0.0
	for i: int in 5:
		var there: float = terrain.y_at(lerpf(rx, far + vx * EARLY * 0.5, float(i + 1) * 0.2))
		low = maxf(low, there + 0.4)
		high = minf(high, there - 2.2)
		middle += there * 0.2
	# The strings and kites of rivals ahead belong in the picture too, as far
	# as she does not become too small for them.
	var biggest: float = TALL / lerpf(NORMAL, SMALLEST, smoothstep(23.0, 28.0, vx))
	var wish: float = high
	var must: float = ry + 0.7
	# The picture needs a moment to move, so it starts on what comes next.
	var next: float = far + vx * EARLY
	for e: Element in terrain.elements:
		if e.x0 > next:
			break
		if e.x0 > far and e.x0 < fetch and e.is_hazard():
			wide = maxf(wide, minf((e.x0 + 0.6 - rx) / ahead, TALL / lerpf(0.16, SMALLEST, smoothstep(22.0, 26.0, vx)) * aspect if aspect > 2.0 else wide * 1.18))
		if e.x1 > rx and e.is_hazard():
			must = maxf(must, terrain.y_at(maxf(e.x0, rx)) + 0.4)
		if e.x0 < far and e.kind == Element.Kind.RIVAL and not e.used and e.hand.x > rx:
			wish = minf(wish, e.kite.y - 0.9)
	wish = minf(wish, duel_y - 0.9)
	high = minf(high, maxf(wish, low - biggest * 0.95))
	# Dangers always fit, empty sand only while she stays big enough.
	var tall: float = maxf(maxf(wide / aspect, (must - high) / 0.95), minf((low - high) / 0.95, biggest))
	goal_width = lerpf(tall * aspect, _tuning.cam_width_rest, maxf(title, interest))
	tall = goal_width / aspect
	# Rest with the lowest needed sand near the bottom: more sky, less ground.
	var calm_y: float = maxf(low - tall * 0.36, minf(ry - tall * 0.13, middle))
	calm_y = minf(calm_y, ry - tall * 0.02)
	var y_low: float = low - tall * 0.475
	var y_high: float = high + tall * 0.475
	# If not all the sand fits, her head and the dangers come first.
	goal_y = clampf(calm_y, minf(y_low, y_high), y_high)
	goal_y = lerpf(goal_y, ry - tall * 0.13, maxf(title, interest))


## Jump straight to the goal, only used when a new world is loaded.
func snap(terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	_pace = vx
	_fall_speed = 0.0
	_y_before = ry
	_goal_before = 0.0
	_lead = 0.0
	aim(terrain, rx, ry, vx)
	width = goal_width
	_offset = goal_y - ry
	pursued = 0.0
	interest = 0.0
	_breath = 0.0
	_width_v = 0.0
	_offset_v = 0.0
	_kick = 0.0
	_place(rx, ry)


func update(dt: float, terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	pursued = move_toward(pursued, 1.0 if terrain.pursued else 0.0, dt * 0.45)
	_fall_speed = clampf((ry - _y_before) / maxf(dt, 0.001), 0.0, 40.0)
	_y_before = ry
	aim(terrain, rx, ry, vx)
	# A big launch lifts her faster than an easy camera can follow.
	var smooth: float = _tuning.cam_smooth * lerpf(1.0, 0.55, smoothstep(0.8, 4.0, terrain.y_at(rx) - ry))
	# Widening is quicker than closing in, so nothing dangerous is ever hidden.
	var width_smooth: float = smooth * 0.34 if goal_width > width and interest <= 0.0 else CLOSE_TIME if interest > 0.0 else BACK_TIME_AIR if terrain.y_at(rx) - ry > 2.0 else BACK_TIME
	# While she slows down the camera leads instead of trailing behind.
	var falling: float = clampf((goal_width - _goal_before) / maxf(dt, 0.001), -14.0, 0.0) if rx - _x_before < 2.0 else 0.0
	_goal_before = goal_width
	_x_before = rx
	_lead = lerpf(_lead, falling, 0.25)
	var to: float = maxf(goal_width + _lead * 0.3 * (1.0 - smoothstep(23.0, 26.0, vx)), minf(goal_width, maxf(goal_width * 0.96, TALL / 0.172 * aspect))) if goal_width < width and interest <= 0.0 else goal_width
	var before: float = width
	var state: Vector2 = _damp(width, to, _width_v, width_smooth, dt)
	width = state.x
	_width_v = state.y
	# On the sand at normal speed she is never small, unless a danger needs it.
	# The picture closes in before she lands, so it never jumps.
	if title + interest <= 0.0:
		var high: float = maxf(terrain.y_at(rx) - ry, 0.0)
		var until: float = 0.0 if high < 0.1 else high / maxf(_fall_speed - vx * terrain.slope_at(rx), 0.5)
		if until < 1.2 and _landing_speed(terrain, rx, ry, vx) < (22.1 if high < 0.1 or aspect < 1.9 else 23.4):
			# Touching down always costs her some speed.
			var most: float = TALL / 0.1605 * aspect
			# The last metre above the sand, on phones. A tall screen shows less
			# to the sides, there the dangers decide alone.
			var last_metre: float = smoothstep(0.1, 0.2, high) * smoothstep(2.0, 1.0, high) if aspect > 1.9 else 0.0
			most = lerpf(maxf(goal_width, most), most, last_metre) * exp(until * CLOSE_RATE)
			if width > most:
				width = maxf(most, minf(width, before * (1.0 - MOST_CLOSING * dt)))
				_width_v = minf(_width_v, 0.0)
	state = _damp(_offset, goal_y - ry, _offset_v, smooth * 0.52, dt)
	_offset = state.x
	_offset_v = state.y
	_dip_v += (-_dip * 90.0 - _dip_v * 15.0) * dt
	_dip += _dip_v * dt
	_shake = maxf(_shake - dt, 0.0)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-5.0 * dt))
	_breath_time += dt
	_place(rx, ry)


## Long glides let the picture breathe, a fall makes the camera curious.
func feel(dt: float, gliding: bool, fallen: bool) -> void:
	var swell: float = 0.0 if reduced_motion or not gliding else sin(_breath_time * 1.5)
	_breath = lerpf(_breath, swell, 1.0 - exp(-1.6 * dt))
	interest = move_toward(interest, 0.92 if fallen else 0.0, dt * (1.6 if fallen else 2.5))


func follow_chase(dt: float, active: bool) -> void:
	chase = move_toward(chase, 1.0 if active else 0.0, dt * 0.8)


func _rider_at() -> float:
	var at: float = lerpf(_tuning.cam_rider_x - 0.02 * smoothstep(17.0, 20.0, _pace) * (1.0 - smoothstep(24.0, 28.0, _pace)), lerpf(lerpf(0.21, 0.155, smoothstep(17.0, 20.5, _pace)), 0.205, smoothstep(23.5, 29.0, _pace)), smoothstep(0.0, 1.0, maxf(chase, pursued)))
	return lerpf(at, 0.34, smoothstep(0.0, 1.0, maxf(title, interest)))


func landing(force: float) -> void:
	if not reduced_motion:
		_dip_v += clampf(force * 0.28, 0.0, 4.5)


## A short push towards her for the best moments.
func kick(strength: float) -> void:
	if not reduced_motion:
		_kick = maxf(_kick, strength)


func crash() -> void:
	if not reduced_motion:
		_shake = SHAKE_TIME


func _place(rx: float, ry: float) -> void:
	var at: float = _rider_at()
	x = rx + width * (0.5 - at)
	y = ry + _offset + _dip
	# Whatever happens the rider and her head stay inside the picture.
	var h: float = height()
	y = clampf(y, ry - h * 0.44, ry - TALL - 0.5 + h * 0.48)
	if _shake > 0.0:
		var k: float = _shake / SHAKE_TIME
		x += sin(_shake * 170.0) * 0.16 * k
		y += cos(_shake * 140.0) * 0.16 * k


## Critically damped spring. Returns the new value and its speed.
static func _damp(from: float, to: float, velocity: float, smooth: float, dt: float) -> Vector2:
	var omega: float = 2.0 / maxf(smooth, 0.01)
	var k: float = omega * dt
	var decay: float = 1.0 / (1.0 + k + 0.48 * k * k + 0.235 * k * k * k)
	var change: float = from - to
	var temp: float = (velocity + omega * change) * dt
	return Vector2(to + (change + temp) * decay, (velocity - omega * temp) * decay)


## Her speed along the sand, or the one she will have after coming down.
func _landing_speed(terrain: Terrain, rx: float, ry: float, vx: float) -> float:
	var high: float = terrain.y_at(rx) - ry
	if high < 0.1:
		return vx * sqrt(1.0 + pow(terrain.slope_at(rx), 2.0))
	var lean: float = terrain.slope_at(rx + vx * high / maxf(_fall_speed, 1.0))
	return (vx + _fall_speed * lean) / sqrt(1.0 + lean * lean)
