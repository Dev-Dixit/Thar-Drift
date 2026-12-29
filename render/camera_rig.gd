class_name CameraRig
extends RefCounted
## Decides what part of the world is on screen. Pure numbers, no nodes, so the
## fairness tests can use exactly the camera the player sees.

## Every danger must be seen for 1.2 seconds. The camera works out where she will
## be this much later, slope and speed included, so it needs no wide reserve.
const SEE_AHEAD: float = 1.33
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
## The top of her kite above her board when it flies as low as it may, with a
## little sky above it, and how far behind her it hangs.
const KITE_TOP: float = 4.65
const KITE_BACK: float = 3.4
## The picture leans with the slope, further in a big drop. All in radians, per
## second and per second squared, so it can neither jerk nor make anyone sick.
const CLEAR: float = 2.3
const LEAN: float = 0.0524
const LEAN_DROP: float = 0.0855
const LEAN_SPEED: float = 0.27
const LEAN_PUSH: float = 2.5
const LEAN_QUICK: float = 6.6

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
## How far the camera leans, clockwise. The world is drawn turned back by this.
var tilt: float = 0.0
var _tilt_v: float = 0.0
## She slides forward in the picture when she speeds up, back when she brakes.
var _drift: float = 0.0
var _drift_v: float = 0.0
var _drift_most: float = 0.0
var _push: float = 0.0
var _vx_before: float = 0.0
## Bits of acting, each 0 to 1 and each eased: floating at the top of a jump,
## a wide view, gliding, a duel.
var _float: float = 0.0
var _vista: float = 0.0
var _glide: float = 0.0
var _duel: float = 0.0
var _nod: float = 0.0
var _spin: float = 0.0
var _vy: float = 0.0
var _flying: bool = false
var _wide_view: bool = false
var _kick_goal: float = 0.0
var _swing: float = 0.0
var _spin_near: float = 0.0
## How far the picture may push in without hiding what she has to see.
var _push_most: float = 0.12
## 1 while no danger is near: only then the camera may act freely. It is back
## at its place long before the next danger needs its warning.
var _clear: float = 0.0
var _clear_goal: float = 0.0
var _free: float = 0.0
var _free_v: float = 0.0
## The lowest danger that has to be seen.
var _must: float = 0.0
var _tuning: Tuning


func _init(tuning: Tuning) -> void:
	_tuning = tuning


func height() -> float:
	return width / aspect


## The width that is drawn, a touch closer during a kick.
func shown_width() -> float:
	return width * (1.0 - minf(0.09 * _kick + 0.085 * _spin_near, _push_most) + 0.022 * _breath + 0.06 * _vista * (1.0 - 0.8 * _spin_near))


func left() -> float:
	return x - width * 0.5


func right() -> float:
	return x + width * 0.5


func top() -> float:
	return y - height() * 0.5


func bottom() -> float:
	return y + height() * 0.5


## A place in the world on a screen of this size, for words that never lean.
func to_screen(at: Vector2, screen: Vector2) -> Vector2:
	return screen * 0.5 + (at - Vector2(x, y)).rotated(-tilt) * (screen.x / shown_width())


## Is this place in the picture? The corners of a leaning picture count.
func sees(at: Vector2) -> bool:
	var there: Vector2 = (at - Vector2(x, y)).rotated(-tilt)
	return absf(there.x) < shown_width() * 0.5 and absf(there.y) < shown_width() / aspect * 0.5


## The upper edge of the picture above this x, and its left edge at this y.
func top_at(at_x: float) -> float:
	return y + (at_x - x) * tan(tilt) - shown_width() / aspect * 0.5 / cos(tilt)


func left_at(at_y: float) -> float:
	return x - (at_y - y) * tan(tilt) - shown_width() * 0.5 / cos(tilt)


## How high something stands in the leaning picture.
func _seen_y(at_x: float, at_y: float) -> float:
	return at_y - (at_x - x) * tilt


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
	# In a leaning picture the lower right corner is a little nearer.
	far += maxf((terrain.y_at(far) - y) * tilt, 0.0)
	var fetch: float = _reach(terrain, rx, ry, vx, lerpf(FETCH, FETCH_FAST, smoothstep(23.0, 29.0, vx))) + 0.6
	# Her place without the drift: only a danger makes room for that.
	var ahead: float = 1.0 - _steady_at() + maxf(_drift, 0.0) * smoothstep(17.0, 20.0, vx)
	var wide: float = maxf(_tuning.cam_width_min, (far - rx) / ahead)
	# Highest and lowest things that must stay visible.
	var her: float = _seen_y(rx, ry)
	var high: float = _seen_y(rx - KITE_BACK, ry - KITE_TOP) if title + interest <= 0.0 else her - TALL - 0.6
	var low: float = maxf(_seen_y(rx, ground), her) + 0.7
	var middle: float = 0.0
	for i: int in 5:
		var there_x: float = lerpf(rx, far + vx * EARLY * 0.5, float(i + 1) * 0.2)
		var there: float = _seen_y(there_x, terrain.y_at(there_x))
		low = maxf(low, there + 0.4)
		high = minf(high, there - 2.2)
		middle += there * 0.2
	# The strings and kites of rivals ahead belong in the picture too, as far
	# as she does not become too small for them.
	var biggest: float = TALL / lerpf(NORMAL, SMALLEST, smoothstep(23.0, 28.0, vx))
	var wish: float = high
	var must: float = her + 0.7
	# The picture needs a moment to move, so it starts on what comes next.
	var next: float = far + vx * EARLY
	_clear_goal = 1.0
	var free: float = maxf(rx + (vx + 3.0) * CLEAR + 4.0, next)
	for e: Element in terrain.elements:
		if e.x0 > free:
			break
		if e.is_hazard() and e.x1 > rx - 1.0:
			_clear_goal = 0.0
		if e.x0 > next:
			continue
		if e.x0 > rx and e.x0 <= far and e.is_hazard():
			wide = maxf(wide, (e.x0 + 0.6 - rx) / (1.0 - _steady_at()))
		if e.x0 > far and e.x0 < fetch and e.is_hazard():
			wide = maxf(wide, minf((e.x0 + 0.6 - rx) / ahead, TALL / lerpf(0.16, SMALLEST, smoothstep(22.0, 26.0, vx)) * aspect if aspect > 2.0 else wide * 1.18))
		if e.x1 > rx and e.is_hazard():
			must = maxf(must, _seen_y(maxf(e.x0, rx), terrain.y_at(maxf(e.x0, rx))) + 0.4)
		if e.x0 < far and e.kind == Element.Kind.RIVAL and not e.used and e.hand.x > rx:
			wish = minf(wish, _seen_y(e.kite.x, e.kite.y) - 0.9)
	wish = minf(wish, duel_y - 0.9)
	_must = must
	high = minf(high, maxf(wish, low - biggest * 0.95))
	# Dangers always fit, empty sand only while she stays big enough.
	var tall: float = maxf(maxf(wide / aspect, (must - lerpf(high, her - TALL - 0.6, 0.6 * smoothstep(24.0, 27.0, vx))) / 0.95), minf((low - high) / 0.95, biggest))
	goal_width = lerpf(tall * aspect, _tuning.cam_width_rest, maxf(title, interest))
	tall = goal_width / aspect
	# Rest with the lowest needed sand near the bottom: more sky, less ground.
	var calm_y: float = maxf(low - tall * 0.36, minf(her - tall * 0.13, middle))
	calm_y = minf(calm_y, her - tall * 0.02) + _swing
	var y_low: float = low - tall * 0.475
	var y_high: float = high + tall * 0.475
	y_high = maxf(y_high, minf(must - tall * 0.455, her - TALL - 0.6 + tall * 0.475))
	# If not all the sand fits, her head and the dangers come first.
	goal_y = clampf(calm_y, minf(y_low, y_high), y_high)
	goal_y = lerpf(goal_y, ry - tall * 0.13, maxf(title, interest))
	_push_most = clampf(1.0 - maxf((far - rx) / (1.0 - _steady_at()), (must - high) / 0.95 * aspect) / maxf(width, 1.0), 0.0, 0.12)
	_push_most = lerpf(_push_most, 0.12, _clear)
	# She may only move forward as far as nothing is lost at the other side.
	_drift_most = clampf(1.0 - (far - rx) / maxf(width, goal_width) - _steady_at() + _drift - 0.004, 0.0, 0.10)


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
	tilt = 0.0
	_tilt_v = 0.0
	_drift = 0.0
	_drift_v = 0.0
	_push = 0.0
	_vx_before = vx
	_float = 0.0
	_vista = 0.0
	_glide = 0.0
	_duel = 0.0
	_nod = 0.0
	_swing = 0.0
	_spin_near = 0.0
	_clear = 0.0
	_free = 0.0
	_free_v = 0.0
	_kick_goal = 0.0
	_width_v = 0.0
	_offset_v = 0.0
	_kick = 0.0
	_place(rx, ry)


func update(dt: float, terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	pursued = move_toward(pursued, 1.0 if terrain.pursued else 0.0, dt * 0.45)
	_fall_speed = clampf((ry - _y_before) / maxf(dt, 0.001), 0.0, 40.0)
	_y_before = ry
	_act(dt, terrain, rx, ry, vx)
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
			var most: float = TALL / 0.162 * aspect
			# The last metre above the sand, on phones. A tall screen shows less
			# to the sides, there the dangers decide alone.
			var last_metre: float = smoothstep(0.1, 0.2, high) * smoothstep(2.0, 1.0, high) if aspect > 1.9 else 0.0
			most = lerpf(maxf(goal_width, most), most, last_metre) * exp(until * CLOSE_RATE)
			if width > most:
				width = maxf(most, minf(width, before * (1.0 - MOST_CLOSING * dt)))
				_width_v = minf(_width_v, 0.0)
	# Quicker when a danger is about to come in from below.
	var sink: float = 0.36 if _must > y + height() * 0.40 else 0.52
	state = _damp(_offset, goal_y - ry, _offset_v, smooth * sink, dt)
	_offset = state.x
	_offset_v = state.y
	# Weight: she sinks into the picture and comes up again, once.
	_dip_v += (-_dip * 70.0 - _dip_v * 9.5) * dt
	_dip += _dip_v * dt
	_shake = maxf(_shake - dt, 0.0)
	_kick_goal = lerpf(_kick_goal, 0.0, 1.0 - exp(-4.0 * dt))
	_kick = lerpf(_kick, _kick_goal, 1.0 - exp(-16.0 * dt))
	_breath_time += dt
	_place(rx, ry)


## Everything the camera reacts to in a ride, once per frame before update().
func follow(dt: float, run: RunSim) -> void:
	var rider: RiderSim = run.rider
	follow_chase(dt, run.chaser.state == ChaserSim.State.CHASE)
	duel_y = run.duel.kite.y if run.duel.is_active() else 1.0e9
	feel(dt, rider.state == RiderSim.State.GLIDE, rider.state == RiderSim.State.CRASH)
	_vy = rider.vy
	_flying = rider.is_flying()
	_spin = rider.spin if rider.state == RiderSim.State.AIR else 0.0
	var ease: float = 1.0 - exp(-2.2 * dt)
	_glide = lerpf(_glide, 1.0 if rider.state == RiderSim.State.GLIDE else 0.0, ease)
	_duel = lerpf(_duel, 1.0 if run.duel.is_active() else 0.0, ease)
	var gate: float = run.next_place_at() - rider.x if run.on_journey else 1.0e9
	_wide_view = gate > -20.0 and gate < 45.0


## The acting: leaning, drifting, floating and looking down. Reduced motion
## leaves only the quiet parts.
func _act(dt: float, terrain: Terrain, rx: float, ry: float, vx: float) -> void:
	var play: float = (1.0 - maxf(title, interest)) * (0.0 if reduced_motion else 1.0)
	_clear = move_toward(_clear, _clear_goal, dt * (0.9 if _clear_goal > 0.5 else 3.0))
	var high: float = terrain.y_at(rx) - ry
	var up: bool = _flying and high > 0.3
	# Where her way leads: on the sand what lies ahead, so the picture already
	# leans when she reaches the edge, in the air her own flight.
	var ahead: float = maxf(vx * 0.9, 6.0)
	var way: float = atan((terrain.y_at(rx + ahead) - terrain.y_at(rx - 1.0)) / (ahead + 1.0))
	if up:
		# Half of it goes to the sand she will come down on.
		way = lerpf(way, lerpf(atan2(_vy, maxf(vx, 6.0)), atan((terrain.y_at(rx + ahead * 1.6) - terrain.y_at(rx)) / (ahead * 1.6)), lerpf(0.45, 0.12, _clear)), smoothstep(0.3, 2.0, high))
	var deep: float = maxf(smoothstep(0.48, 0.8, way), smoothstep(9.0, 17.0, _vy) if up else 0.0)
	var goal: float = lerpf(LEAN, LEAN_DROP, deep) * tanh(way / 0.25)
	goal *= 1.0 - 0.6 * _glide
	# Leaning back: gliding, looking up to a duel, and away from the guard.
	goal -= 0.024 * _glide + 0.020 * _duel * (1.0 - smoothstep(18.0, 25.0, vx)) + 0.016 * chase
	# It goes a little way with every flip and nods when she lands.
	goal += clampf(_spin * 0.002, -0.012, 0.012) + _nod
	# With the guard behind her the picture is never quite at rest.
	goal += 0.007 * maxf(chase, pursued) * sin(_breath_time * 3.1)
	goal = clampf(goal, -LEAN, lerpf(LEAN, LEAN_DROP, deep)) * play
	_nod = lerpf(_nod, 0.0, 1.0 - exp(-7.0 * dt))
	var change: float = clampf((goal - tilt) * LEAN_QUICK * LEAN_QUICK - _tilt_v * 2.0 * LEAN_QUICK, -LEAN_PUSH, LEAN_PUSH)
	_tilt_v = clampf(_tilt_v + change * dt, -LEAN_SPEED, LEAN_SPEED)
	tilt += _tilt_v * dt
	# Faster: she runs ahead of the camera. Slower: it catches up with her.
	var gain: float = clampf((vx - _vx_before) / maxf(dt, 0.001), -14.0, 14.0) if absf(vx - _vx_before) < 3.0 else 0.0
	_vx_before = vx
	_push = lerpf(_push, gain, 1.0 - exp(-3.0 * dt))
	var forward: float = 0.045 * (1.0 - smoothstep(12.0, 20.0, vx)) + clampf(_push * 0.016, -0.05, 0.075) * (1.0 - smoothstep(21.0, 25.0, vx))
	# Over empty sand she comes further in: in the air, gliding, with the guard behind.
	var free: float = maxf(maxf(0.075 * _glide, 0.055 * chase), 0.065 * smoothstep(0.6, 2.5, high) if up else 0.0)
	forward = clampf(forward, -0.012, _drift_most) * (1.0 - maxf(title, interest))
	var state: Vector2 = _damp(_drift, forward, _drift_v, 0.55 if forward > _drift else 0.32, dt)
	_drift = state.x
	_drift_v = state.y
	state = _damp(_free, free * _clear_goal * play, _free_v, 0.5 if _clear_goal > 0.5 else 0.26, dt)
	_free = state.x
	_free_v = state.y
	# Going up she leaves the camera behind, at the top both float, and on the
	# way down it is there before her.
	var summit: float = smoothstep(7.0, 2.0, absf(_vy)) * smoothstep(0.9, 2.5, high) if up else 0.0
	_float = lerpf(_float, summit * play, 1.0 - exp(-7.0 * dt))
	_spin_near = lerpf(_spin_near, clampf(absf(_spin) * 0.25 - 0.3, 0.0, 1.0) * play if up else 0.0, 1.0 - exp(-4.0 * dt))
	_vista = lerpf(_vista, maxf(maxf(_float, 0.7 * _glide), 1.0 if _wide_view else 0.0) * play, 1.0 - exp(-3.0 * dt))
	var swing: float = 0.0
	if up:
		swing = clampf(absf(_vy) * 0.10, 0.0, 1.5) * smoothstep(0.5, 2.5, high)
	else:
		var level: float = terrain.y_at(rx) + terrain.slope_at(rx) * ahead
		swing = clampf((terrain.y_at(rx + ahead) - level) * 0.4, -0.4, 1.8)
	_swing = lerpf(_swing, swing * play, 1.0 - exp(-3.2 * dt))


## Long glides let the picture breathe, a fall makes the camera curious.
func feel(dt: float, gliding: bool, fallen: bool) -> void:
	var swell: float = 0.0 if reduced_motion or not gliding else sin(_breath_time * 1.5)
	_breath = lerpf(_breath, swell, 1.0 - exp(-1.6 * dt))
	interest = move_toward(interest, 0.92 if fallen else 0.0, dt * (1.6 if fallen else 2.5))


func follow_chase(dt: float, active: bool) -> void:
	chase = move_toward(chase, 1.0 if active else 0.0, dt * 0.8)


## Where she stands in the picture, as a part of its width.
func _rider_at() -> float:
	return _steady_at() + _free * (1.0 - smoothstep(0.0, 1.0, maxf(title, interest)))


## The same without the free move over empty sand, which must not cost her size.
func _steady_at() -> float:
	var at: float = lerpf(_tuning.cam_rider_x - 0.02 * smoothstep(17.0, 20.0, _pace) * (1.0 - smoothstep(24.0, 28.0, _pace)), lerpf(lerpf(0.21, 0.155, smoothstep(17.0, 20.5, _pace)), 0.205, smoothstep(23.5, 29.0, _pace)), smoothstep(0.0, 1.0, maxf(chase, pursued)))
	return lerpf(at + _drift, 0.34, smoothstep(0.0, 1.0, maxf(title, interest)))


func landing(force: float) -> void:
	if not reduced_motion:
		_dip_v -= clampf(force * 0.62, 0.0, 9.5)
		_nod = maxf(_nod, clampf(force * 0.0022, 0.0, 0.030))


## A short push towards her for the best moments.
func kick(strength: float) -> void:
	if not reduced_motion:
		_kick_goal = maxf(_kick_goal, strength * 1.25)


func crash() -> void:
	if not reduced_motion:
		_shake = SHAKE_TIME


func _place(rx: float, ry: float) -> void:
	var at: float = _rider_at()
	x = rx + width * (0.5 - at)
	y = ry + _offset + _dip
	# Whatever happens the rider and her head stay inside the picture.
	var h: float = height()
	var her: float = _seen_y(rx, ry)
	var most: float = her - TALL - 0.5 + h * 0.48
	if title + interest <= 0.0:
		# And all of her kite, with some sky above it.
		# A danger comes before the kite, which then flies lower for a moment.
		most = minf(most, maxf(_seen_y(rx - KITE_BACK, ry - KITE_TOP) + h * 0.5, _must - h * 0.46))
	y = clampf(y, her - h * 0.44, most)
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
