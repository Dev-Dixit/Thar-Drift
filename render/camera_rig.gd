class_name CameraRig
extends RefCounted
## Decides what part of the world is on screen. Pure numbers, no nodes, so the
## fairness tests can use exactly the camera the player sees.

## More than the 1.2 seconds of warning that every danger must give, because the
## picture widens a moment later than she speeds up.
const SEE_AHEAD: float = 1.56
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
var _tuning: Tuning


func _init(tuning: Tuning) -> void:
	_tuning = tuning


func height() -> float:
	return width / aspect


## The width that is drawn, a touch closer during a kick.
func shown_width() -> float:
	return width * (1.0 - 0.06 * _kick)


func left() -> float:
	return x - width * 0.5


func right() -> float:
	return x + width * 0.5


func top() -> float:
	return y - height() * 0.5


func bottom() -> float:
	return y + height() * 0.5


## Works out where the camera wants to be, for a rider at this place and speed.
func aim(terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	var lead: float = 1.0 - _rider_at()
	var fast: float = smoothstep(15.0, _tuning.speed_max, vx)
	var wide: float = lerpf(_tuning.cam_width_min, _tuning.cam_width_max, fast)
	var ground: float = terrain.y_at(rx)
	var lifted: float = clampf(ground - ry - 2.0, 0.0, 14.0)
	wide += lifted * 1.1
	wide = maxf(wide, (vx * SEE_AHEAD + 3.0) / lead)
	# Highest and lowest things that must stay visible.
	var high: float = ry - 5.2
	var low: float = ground + 1.6
	var middle: float = 0.0
	for i: int in 4:
		var ahead: float = terrain.y_at(rx + vx * SEE_AHEAD * float(i + 1) * 0.25)
		low = maxf(low, ahead + 1.2)
		high = minf(high, ahead - 2.5)
		middle += ahead * 0.25
	# The strings and kites of rivals ahead belong in the picture too.
	for e: Element in terrain.elements:
		if e.x0 > rx + vx * SEE_AHEAD + 4.0:
			break
		if e.kind == Element.Kind.RIVAL and not e.used and e.hand.x > rx:
			high = minf(high, e.kite.y - 1.2)
	high = minf(high, duel_y - 1.2)
	var need: float = (low - high) * aspect / 0.87
	wide = maxf(wide, need)
	goal_width = lerpf(wide, _tuning.cam_width_rest, title)
	var tall: float = goal_width / aspect
	# Rest with the lowest needed sand near the bottom: more sky, less ground.
	var calm_y: float = maxf(low - tall * 0.33, minf(ry - tall * 0.16, middle))
	calm_y = minf(calm_y, ry - tall * 0.02)
	var y_low: float = low - tall * 0.45
	var y_high: float = high + tall * 0.42
	goal_y = clampf(calm_y, minf(y_low, y_high), maxf(y_low, y_high)) if y_low <= y_high else (low + high) * 0.5
	goal_y = lerpf(goal_y, ry - tall * 0.16, title)


## Jump straight to the goal, only used when a new world is loaded.
func snap(terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	aim(terrain, rx, ry, vx)
	width = goal_width
	_offset = goal_y - ry
	pursued = 0.0
	_width_v = 0.0
	_offset_v = 0.0
	_kick = 0.0
	_place(rx, ry)


func update(dt: float, terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	pursued = move_toward(pursued, 1.0 if terrain.pursued else 0.0, dt * 0.45)
	aim(terrain, rx, ry, vx)
	var smooth: float = _tuning.cam_smooth
	# Widening is quicker than closing in, so nothing dangerous is ever hidden.
	var width_smooth: float = smooth * (0.78 if goal_width > width else 2.6)
	var state: Vector2 = _damp(width, goal_width, _width_v, width_smooth, dt)
	width = state.x
	_width_v = state.y
	state = _damp(_offset, goal_y - ry, _offset_v, smooth, dt)
	_offset = state.x
	_offset_v = state.y
	_dip_v += (-_dip * 90.0 - _dip_v * 15.0) * dt
	_dip += _dip_v * dt
	_shake = maxf(_shake - dt, 0.0)
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-9.0 * dt))
	_place(rx, ry)


func follow_chase(dt: float, active: bool) -> void:
	chase = move_toward(chase, 1.0 if active else 0.0, dt * 0.8)


func _rider_at() -> float:
	var at: float = lerpf(_tuning.cam_rider_x, 0.37, smoothstep(0.0, 1.0, maxf(chase, pursued)))
	return lerpf(at, 0.34, title)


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
	y = clampf(y, ry - h * 0.40, ry - 4.6 + h * 0.48)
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
