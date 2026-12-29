class_name FallBody
extends Node2D
## Falls. A body of thirteen joints with weight, joint limits and friction on
## the sand, and muscles that pull it into a pose. Every reason for a fall has
## its own little play in up to three variations: hit, pause, slide, pause,
## last joke, a look at the player. The simulation decides where and when she
## falls, this only decides how it looks.

signal sand(at: Vector2, amount: int, power: float)
signal bits(at: Vector2, amount: int, color: Color)
## Names of moments that have a sound of their own.
signal cue(what: String)

enum Joint { HIP, NECK, HEAD, KNEE_B, KNEE_F, FOOT_B, FOOT_F, ELBOW_B, ELBOW_F, HAND_B, HAND_F, TAIL, NOSE }

const JOINTS: int = 13
const BODY: int = 11
const STEP: float = 1.0 / 120.0
const GRAVITY: float = 29.0
## No part of her is ever faster than this, in metres a second. A hard fall
## with a spin needs about 30.
const FASTEST: float = 36.0
## Sand throws nobody up faster than this. It is the hardest throw a fall
## begins with, all others come from her own legs pushing off while she spins.
const BOUNCE: float = 6.5
## How long the eye needs to follow from the pose she had into the fall, and up
## out of the sand if she went in head first.
const RISE: float = 0.38
## Thickness of the body at each joint, in figure units.
const RADIUS: PackedFloat32Array = [0.16, 0.12, 0.225, 0.085, 0.085, 0.088, 0.088, 0.055, 0.055, 0.045, 0.045, 0.06, 0.06]
## What still touches the sand while her head is stuck in it.
const PLANTED: Array[int] = [Joint.HIP, Joint.KNEE_B, Joint.KNEE_F, Joint.FOOT_B, Joint.FOOT_F, Joint.TAIL, Joint.NOSE]
const VARIANTS: Dictionary = {
	RiderSim.Fall.LANDING: 3, RiderSim.Fall.ROCK: 3, RiderSim.Fall.POT: 3, RiderSim.Fall.RAVINE: 1,
	RiderSim.Fall.CAUGHT: 2, RiderSim.Fall.BEAM: 1, RiderSim.Fall.CART: 1, RiderSim.Fall.STORM: 1,
}
## When the last joke is over and the results may come. The last pose goes on.
const LENGTHS: Dictionary = {
	RiderSim.Fall.LANDING: [3.9, 3.9, 3.3], RiderSim.Fall.ROCK: [4.0, 3.8, 4.1], RiderSim.Fall.POT: [3.9, 4.2, 3.7], RiderSim.Fall.RAVINE: [3.8],
	RiderSim.Fall.CAUGHT: [4.1, 3.8], RiderSim.Fall.BEAM: [4.0], RiderSim.Fall.CART: [3.8], RiderSim.Fall.STORM: [4.3],
}
const PLAYER: Vector2 = Vector2(0.0, 0.15)

var active: bool = false
## Seconds since the fall began.
var clock: float = 0.0
var reason: int = 0
var variant: int = 0
## Tests and pictures can ask for one variation.
var forced: int = -1
var seed_value: int = 0
var terrain: Terrain = null
var gaze: Vector2 = Vector2(1, 0)
## Where the guard's camel should walk to, and how far down its head goes.
var camel_x: float = 1.0e9
var camel_reach: float = 0.0
var camel_sits: float = 0.0
## How she ends this time, when that begins, and when the results may come.
var ending: int = -1
var _end_from: float = 0.0
var _end_at: float = 0.0
## 1 while the kite carries her: it flies right above her then.
var kite_lift: float = 0.0
var p: PackedVector2Array = PackedVector2Array()
var _old: PackedVector2Array = PackedVector2Array()
var _view: WeakRef = null
var _z: float = 1.0
var _long: PackedFloat32Array = PackedFloat32Array([0.56, 0.54, 0.64, 0.35, 0.33])
var _pairs: PackedInt32Array = PackedInt32Array([0, 1, 1, 2, 0, 3, 3, 5, 0, 4, 4, 6, 1, 7, 7, 9, 1, 8, 8, 10, 11, 12])
var _rest: PackedFloat32Array = PackedFloat32Array()
var _left_over: float = 0.0
var _at: Vector2 = Vector2.ZERO
var _start: Vector2 = Vector2.ZERO
var _spot: float = 0.0
var _hit_wait: float = 0.0
var _done_cues: int = 0
var _grip: float = 0.55
var _cover: float = 0.0
var _x0: float = 0.0
var _x1: float = 0.0
var _hard: float = 0.0
var _edge: float = 0.0
var _free: float = 0.0
## From where the body starts to where she was drawn last. It fades away, so no
## part of her jumps from one picture to the next.
var _seen: PackedVector2Array = PackedVector2Array()
var _turn0: float = 0.0
## When she began to sit down.
var _sat: float = 0.0
# Things that belong to one joke.
var _pot: MeshInstance2D = MeshInstance2D.new()
var _hay: MeshInstance2D = MeshInstance2D.new()
var _straw: MeshInstance2D = MeshInstance2D.new()
var _ball: MeshInstance2D = MeshInstance2D.new()
var _stars: MeshInstance2D = MeshInstance2D.new()
var _sleep: MeshInstance2D = MeshInstance2D.new()
var _collar: MeshInstance2D = MeshInstance2D.new()
var _scarf: MeshInstance2D = MeshInstance2D.new()
var _mound: MeshInstance2D = MeshInstance2D.new()
var _mound_look: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	p.resize(JOINTS)
	_old.resize(JOINTS)
	_seen.resize(JOINTS)
	_rest.resize(11)
	var soft: ShaderMaterial = ShaderMaterial.new()
	soft.shader = load("res://render/shaders/soft.gdshader")
	_pot.mesh = _draw_pot()
	_hay.mesh = _draw_hay()
	_straw.mesh = _draw_straw()
	_ball.mesh = _draw_ball()
	_stars.mesh = _draw_stars()
	_sleep.mesh = _draw_sleep()
	_mound.mesh = _draw_mound()
	_scarf.mesh = _draw_scarf()
	_collar.mesh = _draw_collar()
	for item: MeshInstance2D in [_hay, _pot, _straw, _ball, _stars, _sleep, _collar, _mound, _scarf] as Array[MeshInstance2D]:
		item.material = soft
		item.visible = false
		add_child(item)
	_mound_look.shader = soft.shader
	_mound_look.set_shader_parameter("flat_tint", 1.0)
	_mound.material = _mound_look


## The colour of the sand, for the little heap that covers a buried head.
func paint(near: Color) -> void:
	_mound_look.set_shader_parameter("tint", near.lerp(Color(1.0, 0.78, 0.56), 0.12))


func warm_up() -> void:
	for item: Node in get_children():
		(item as MeshInstance2D).visible = true


func forget() -> void:
	active = false
	_view = null
	for item: Node in get_children():
		(item as MeshInstance2D).visible = false


## True when the joke is over.
func is_done() -> bool:
	return not active or clock >= length()


func length() -> float:
	return _end_at


static func _draw_collar() -> ArrayMesh:
	# The broken neck of the pot, worn like a ruff.
	var s: Shape = Shape.new()
	var clay: Color = Color("#C2603A")
	s.poly(PackedVector2Array([Vector2(-0.215, -0.03), Vector2(-0.10, 0.015), Vector2(0.06, 0.02), Vector2(0.20, -0.03), Vector2(0.265, 0.09), Vector2(0.17, 0.13), Vector2(0.14, 0.22), Vector2(0.05, 0.14), Vector2(-0.03, 0.25), Vector2(-0.09, 0.14), Vector2(-0.18, 0.20), Vector2(-0.20, 0.11), Vector2(-0.285, 0.10)]), clay.lightened(0.12), clay.darkened(0.18))
	s.stroke(PackedVector2Array([Vector2(-0.225, -0.035), Vector2(-0.10, 0.012), Vector2(0.06, 0.016), Vector2(0.21, -0.035)]), 0.055, 0.055, clay.lightened(0.24))
	for k: int in 5:
		s.ellipse(Vector2(-0.17 + 0.085 * float(k), 0.075 + 0.012 * float(2 - absi(k - 2))), 0.021, 0.026, Color("#FCEBCB"), Color.TRANSPARENT, 0.0, 10)
	return s.build()


## The long cloth between her neck and the camel that sits on it, 1 m long.
static func _draw_scarf() -> ArrayMesh:
	var s: Shape = Shape.new()
	var edge: PackedVector2Array = PackedVector2Array([Vector2(0, -0.06), Vector2(0.5, -0.045), Vector2(1, -0.11), Vector2(1, 0.12), Vector2(0.5, 0.05), Vector2(0, 0.07)])
	s.poly(edge, Color.WHITE, Color(0.82, 0.82, 0.82))
	for k: int in 3:
		var y: float = -0.02 + 0.035 * float(k)
		s.stroke(PackedVector2Array([Vector2(0.03, y * 0.6), Vector2(0.5, y * 0.5), Vector2(0.97, y * 1.6)]), 0.012, 0.024, Color(0.72, 0.72, 0.72))
	return s.build()


static func _draw_mound() -> ArrayMesh:
	var s: Shape = Shape.new()
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 41:
		var x: float = -1.0 + float(k) / 20.0
		points.append(Vector2(x * 0.95, 0.10 - 0.36 * pow(0.5 + 0.5 * cos(x * PI), 0.8)))
	# Round below as well, so no corner shows in front of the hill.
	for k: int in 9:
		var a: float = PI * float(k + 1) / 10.0
		points.append(Vector2(0.93 * cos(a), 0.10 + 0.27 * sin(a)))
	s.poly(points, Color(1.10, 1.07, 1.02), Color(1, 1, 1, 0))
	return s.build()


static func _draw_pot() -> ArrayMesh:
	# Upside down over her head: the mouth is below.
	var s: Shape = Shape.new()
	var clay: Color = Color("#C2603A")
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.22, 0.30), Vector2(-0.22, 0.20), Vector2(-0.35, 0.04), Vector2(-0.385, -0.13), Vector2(-0.27, -0.33), Vector2(0.0, -0.42), Vector2(0.27, -0.33), Vector2(0.385, -0.13), Vector2(0.35, 0.04), Vector2(0.22, 0.20), Vector2(0.22, 0.30), Vector2(0.0, 0.31)])), clay.lightened(0.10), clay.darkened(0.28))
	s.limb(Vector2(-0.21, 0.28), Vector2(0.21, 0.28), 0.045, 0.045, clay.lightened(0.16))
	s.stroke(PackedVector2Array([Vector2(-0.36, -0.03), Vector2(-0.15, 0.01), Vector2(0.10, 0.01), Vector2(0.36, -0.03)]), 0.035, 0.035, Color("#FCEBCB"))
	for k: int in 5:
		s.ellipse(Vector2(-0.24 + 0.12 * float(k), -0.13), 0.034, 0.042, Color("#FCEBCB"), Color.TRANSPARENT, 0.0, 10)
	s.stroke(PackedVector2Array([Vector2(0.16, -0.36), Vector2(0.10, -0.24), Vector2(0.18, -0.18), Vector2(0.14, -0.06)]), 0.016, 0.010, clay.darkened(0.45))
	return s.build()


static func _draw_hay() -> ArrayMesh:
	var s: Shape = Shape.new()
	var hay: Color = Color("#F0C45C")
	for k: int in 26:
		# Loose stalks stand out of the outline.
		var x: float = -1.35 + 0.108 * float(k)
		var top: float = -0.98 * (1.0 - pow(absf(x) / 1.62, 2.2))
		s.stroke(PackedVector2Array([Vector2(x, top + 0.12), Vector2(x * 1.05, top - 0.02), Vector2(x * 1.12 + 0.07 * sin(float(k) * 2.3), top - 0.13 - 0.06 * sin(float(k) * 1.7))]), 0.034, 0.014, hay.lightened(0.18) if k % 2 == 0 else Color("#D9A23F"))
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 25:
		var x: float = -1.6 + 3.2 * float(k) / 24.0
		points.append(Vector2(x, -0.98 * (1.0 - pow(absf(x) / 1.62, 2.2)) + 0.035 * sin(float(k) * 2.6)))
	points.append(Vector2(1.35, 0.16))
	points.append(Vector2(-1.35, 0.16))
	s.poly(points, hay, Color("#C98F35"))
	for k: int in 46:
		var a: float = fposmod(float(k) * 0.618, 1.0)
		var b: float = fposmod(float(k) * 0.7549 + 0.2, 1.0)
		var x: float = lerpf(-1.3, 1.25, a)
		var at: Vector2 = Vector2(x, lerpf(0.08, -0.86 * (1.0 - pow(absf(x) / 1.62, 2.2)), b))
		s.stroke(PackedVector2Array([at, at + Vector2(0.14, -0.03).rotated(b * 3.0 - 1.5), at + Vector2(0.30, 0.0).rotated(b * 3.0 - 1.5)]), 0.032, 0.012, hay.lightened(0.30) if k % 3 == 0 else Color("#B57C2C") if k % 3 == 1 else hay.lightened(0.12))
	return s.build()


static func _draw_straw() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 7:
		var a: float = -2.5 + 0.36 * float(k)
		var root: Vector2 = Vector2.from_angle(a) * 0.12
		s.stroke(PackedVector2Array([root, Vector2.from_angle(a + 0.1) * 0.22, Vector2.from_angle(a + 0.25 * sin(float(k) * 2.0)) * (0.32 + 0.05 * float(k % 3))]), 0.026, 0.014, Color("#F2D27A") if k % 2 == 0 else Color("#D9AC4C"))
	return s.build()


static func _draw_ball() -> ArrayMesh:
	var s: Shape = Shape.new()
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 72:
		var a: float = TAU * float(k) / 72.0
		points.append(Vector2.from_angle(a) * (0.86 + 0.05 * sin(a * 5.0) + 0.03 * sin(a * 11.0)))
	s.poly(points, Color("#E3B173"), Color("#B97E4A"))
	for k: int in 9:
		var a: float = float(k) * 2.4
		s.ellipse(Vector2.from_angle(a) * (0.14 + 0.065 * float(k)), 0.09, 0.055, Color("#C99359") if k % 2 == 0 else Color("#F0C78D"), Color.TRANSPARENT, a, 12)
	return s.build()


## Three letters that rise from a sleeping head.
static func _draw_sleep() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 3:
		var at: Vector2 = Vector2(0.24 * float(k), -0.30 * float(k))
		var size: float = 0.09 + 0.035 * float(k)
		for line: PackedVector2Array in [PackedVector2Array([at + Vector2(-size, -size), at + Vector2(0, -size), at + Vector2(size, -size)]), PackedVector2Array([at + Vector2(size, -size), at, at + Vector2(-size, size)]), PackedVector2Array([at + Vector2(-size, size), at + Vector2(0, size), at + Vector2(size, size)])] as Array[PackedVector2Array]:
			s.stroke(line, 0.05, 0.05, Color("#FFF4DF"))
	return s.build()


static func _draw_stars() -> ArrayMesh:
	# Three little kites circle over a dizzy head.
	var s: Shape = Shape.new()
	for k: int in 3:
		var at: Vector2 = Vector2.from_angle(TAU * float(k) / 3.0) * 0.36
		var tone: Color = [Color("#FFC94F"), Color("#E8603C"), Color("#2BA09A")][k]
		s.poly(PackedVector2Array([at + Vector2(0, -0.085), at + Vector2(0.065, 0), at + Vector2(0, 0.085), at + Vector2(-0.065, 0)]), tone)
	return s.build()


func begin(view: RiderView, rider: RiderSim, at: Vector2) -> void:
	active = true
	clock = 0.0
	_left_over = 0.0
	_done_cues = 0
	_hit_wait = 0.0
	_grip = 0.55
	_cover = 0.0
	_free = 0.0
	camel_x = 1.0e9
	camel_reach = 0.0
	camel_sits = 0.0
	kite_lift = 0.0
	reason = rider.fall
	var wish: int = forced if forced >= 0 else posmod(hash(Vector2i(seed_value, int(rider.x * 8.0))), int(VARIANTS.get(reason, 1)))
	var choice: Array = FallEndings.choose(reason, wish, -1 if forced >= 0 else ending)
	variant = choice[0]
	ending = choice[1]
	_end_from = choice[2]
	_end_at = choice[3]
	_view = weakref(view)
	_scarf.modulate = view.scarf_color
	_z = view.figure_size
	for k: int in 5:
		_long[k] = view.bone_length(k)
	_rest = PackedFloat32Array([_long[2], 0.272, _long[0], _long[1], _long[0], _long[1], _long[3], _long[4], _long[3], _long[4], 2.0])
	for k: int in 11:
		_rest[k] *= _z
	_at = at
	_start = at
	_spot = at.x
	# How hard it was, from the speed she had before the simulation took it.
	_hard = clampf(rider.vx / 0.62, 6.0, 30.0)
	for k: int in JOINTS:
		p[k] = view.joints[k]
		_seen[k] = p[k]
	if reason != RiderSim.Fall.RAVINE:
		var deep: float = _out_of_the_sand(0, BODY)
		_out_of_the_sand(BODY, JOINTS)
		if deep > 0.5:
			sand.emit(Vector2(p[Joint.HEAD].x, terrain.y_at(p[Joint.HEAD].x)), 16, 5.0)
	match reason:
		RiderSim.Fall.LANDING:
			_throw(Vector2(_hard * 0.62, -2.0), [7.0, 9.5, 5.5][variant])
			_board(Vector2(_hard * [0.10, 0.22, 0.15][variant], [-1.5, -3.0, -2.0][variant]), [2.0, 2.0, 1.2][variant])
		RiderSim.Fall.ROCK:
			_throw(Vector2(_hard * [0.60, 0.42, 0.55][variant], [-5.6, -3.4, -6.2][variant]), [2.6, 0.4, 8.6][variant])
			_board(Vector2([-1.0, -0.5, 2.0][variant], [-2.0, -1.0, -11.5][variant]), [-3.0, 1.0, 11.0][variant])
		RiderSim.Fall.POT:
			_throw(Vector2(_hard * [0.42, 0.40, 0.50][variant], [-3.2, -4.0, -3.0][variant]), [0.8, 2.2, 6.4][variant])
			_board(Vector2(_hard * 0.35, -1.5), 0.6)
		RiderSim.Fall.CART:
			_throw(Vector2(6.0, -6.5), 5.2)
			_board(Vector2(_hard * 0.30, -4.0), 5.0)
			_spot = at.x + 2.6
		RiderSim.Fall.BEAM:
			_throw(Vector2(1.5, 0.0), 0.0)
			_board(Vector2(_hard * 0.45, 1.0), -1.0)
		RiderSim.Fall.RAVINE:
			_throw(Vector2(1.0, 0.0), 0.0)
			_board(Vector2(1.5, 2.0), 1.6)
			var gap: Element = terrain.ravine_at(at.x)
			_x0 = gap.x0 - 1.7 if gap != null else at.x - 2.0
			_x1 = gap.x1 + 1.9 if gap != null else at.x + 2.0
			_edge = _x0 - 0.6
			_start.x = clampf(at.x, _x0 + 2.6, maxf(_x1 - 2.6, _x0 + 2.6))
			_start.y = minf(at.y, minf(terrain.y_at(_x0), terrain.y_at(_x1)) - 0.4)
		RiderSim.Fall.CAUGHT:
			_throw(Vector2(_hard * 0.40, -3.0), [4.6, 7.0][variant])
			_board(Vector2(_hard * 0.36, -2.0), 2.0)
		RiderSim.Fall.STORM:
			_throw(Vector2(_hard * 0.62, -5.0), 9.0)
			_board(Vector2(_hard * 0.55, -6.0), 8.0)
	view.puppet.set_cover(0.0)


func end() -> void:
	var view: RiderView = _view.get_ref()
	if view != null:
		view.puppet.set_cover(0.0)
	forget()


## She may come down head first, and is then drawn with her head deep in the
## sand. Pushed out joint by joint she would shoot up like a cork, so she is
## lifted out in one piece before she gets her speed.
func _out_of_the_sand(from: int, to: int) -> float:
	var deep: float = 0.0
	for k: int in range(from, to):
		deep = maxf(deep, p[k].y + RADIUS[k] * _z - terrain.y_at(p[k].x))
	for k: int in range(from, to):
		p[k].y -= deep
	return deep


## Gives the whole body this speed and spin (radians a second, forward).
func _throw(velocity: Vector2, spin: float) -> void:
	var hip: Vector2 = p[Joint.HIP] + Vector2(0, -0.3)
	for k: int in BODY:
		var arm: Vector2 = p[k] - hip
		_old[k] = p[k] - (velocity + Vector2(-arm.y, arm.x) * spin) * STEP


func _board(velocity: Vector2, spin: float) -> void:
	var middle: Vector2 = (p[Joint.TAIL] + p[Joint.NOSE]) * 0.5
	for k: int in [Joint.TAIL, Joint.NOSE] as Array[int]:
		var arm: Vector2 = p[k] - middle
		_old[k] = p[k] - (velocity + Vector2(-arm.y, arm.x) * spin) * STEP


func update(dt: float, rider: RiderSim, at: Vector2) -> void:
	_at = at
	_spot = rider.x if reason != RiderSim.Fall.CART else _spot
	_left_over = minf(_left_over + dt, 0.10)
	var view: RiderView = _view.get_ref()
	while _left_over >= STEP:
		_left_over -= STEP
		clock += STEP
		_hit_wait -= STEP
		_move()
		_play(view)
		_solve()
		if clock < STEP * 1.5:
			for k: int in JOINTS:
				_seen[k] -= p[k]
	var still: float = 1.0 - smoothstep(0.0, RISE, clock)
	for k: int in JOINTS:
		view.joints[k] = p[k] + _seen[k] * still if clock > 0.0 else _seen[k]
	view.position = view.joints[Joint.HIP]
	view.rotation = 0.0
	view.puppet.set_cover(_cover)
	var moving: Vector2 = (p[Joint.NECK] - _old[Joint.NECK]) / STEP
	view.show_joints(dt, moving, minf(moving.length(), 22.0))
	view.hand = view.joints[Joint.HAND_B]
	_show_things()


func _move() -> void:
	var fall: Vector2 = Vector2(0, GRAVITY * STEP * STEP)
	if reason != RiderSim.Fall.RAVINE:
		var rise: float = 0.0
		for k: int in BODY:
			rise += _old[k].y - p[k].y
		rise = rise / float(BODY) - BOUNCE * STEP
		if rise > 0.0:
			for k: int in BODY:
				_old[k].y -= rise
	for k: int in JOINTS:
		var now: Vector2 = p[k]
		p[k] = now + ((now - _old[k]) * 0.9985 + fall).limit_length(FASTEST * STEP)
		_old[k] = now


func _solve() -> void:
	for turn: int in 8:
		for i: int in 11:
			var a: int = _pairs[i * 2]
			var b: int = _pairs[i * 2 + 1]
			var d: Vector2 = p[b] - p[a]
			var far: float = maxf(d.length(), 0.0001)
			var fix: Vector2 = d * ((far - _rest[i]) / far)
			var part: float = 0.5 if i == 10 else 0.32 if a == Joint.HIP else 0.42
			p[a] += fix * part
			p[b] -= fix * (1.0 - part)
		_limit_leg(Joint.KNEE_B, Joint.FOOT_B)
		_limit_leg(Joint.KNEE_F, Joint.FOOT_F)
		_limit_arm(Joint.ELBOW_B, Joint.HAND_B)
		_limit_arm(Joint.ELBOW_F, Joint.HAND_F)
		_limit_head()
		if _free <= 0.0:
			for k: int in JOINTS:
				_ground(k, turn == 7)
			_ground_board()
		elif reason == RiderSim.Fall.LANDING:
			for k: int in PLANTED:
				_ground(k, turn == 7)
			_ground_board()
		elif reason != RiderSim.Fall.RAVINE:
			_ground(Joint.TAIL, turn == 7)
			_ground(Joint.NOSE, turn == 7)
			_ground_board()


## Knees bend one way only, thighs neither pass through the chest nor far back.
func _limit_leg(knee: int, foot: int) -> void:
	var d: Vector2 = (p[foot] - p[Joint.HIP]).normalized()
	var n: Vector2 = Vector2(-d.y, d.x)
	var wrong: float = (p[knee] - p[Joint.HIP]).dot(n)
	if wrong > 0.0:
		p[knee] -= n * wrong * 0.6
		p[foot] += n * wrong * 0.2
		p[Joint.HIP] += n * wrong * 0.2
	_apart(Joint.HIP, foot, 0.40 * _z)
	_apart(Joint.NECK, knee, 0.44 * _z)
	var spine: Vector2 = (p[Joint.HIP] - p[Joint.NECK]).normalized()
	var back: Vector2 = Vector2(-spine.y, spine.x)
	var over: float = (p[knee] - p[Joint.HIP]).dot(back) - 0.20 * _z
	if over > 0.0:
		p[knee] -= back * over * 0.5
		p[Joint.HIP] += back * over * 0.25


func _limit_arm(elbow: int, wrist: int) -> void:
	var d: Vector2 = (p[wrist] - p[Joint.NECK]).normalized()
	var n: Vector2 = Vector2(-d.y, d.x)
	var wrong: float = -(p[elbow] - p[Joint.NECK]).dot(n)
	if wrong > 0.02:
		p[elbow] += n * wrong * 0.5
		p[wrist] -= n * wrong * 0.25
	_apart(Joint.NECK, wrist, 0.20 * _z)


## The head leans, but never sinks into the chest.
func _limit_head() -> void:
	var up: Vector2 = (p[Joint.NECK] - p[Joint.HIP]).normalized()
	var side: Vector2 = Vector2(-up.y, up.x)
	var d: Vector2 = p[Joint.HEAD] - p[Joint.NECK]
	var out: float = d.dot(side)
	var most: float = 0.19 * _z
	if absf(out) > most:
		var fix: Vector2 = side * (absf(out) - most) * signf(out)
		p[Joint.HEAD] -= fix * 0.6
		p[Joint.HIP] -= fix * 0.2
	var along: float = d.dot(up)
	if along < 0.18 * _z:
		p[Joint.HEAD] += up * (0.18 * _z - along) * 0.7
		p[Joint.NECK] -= up * (0.18 * _z - along) * 0.3


func _apart(a: int, b: int, least: float) -> void:
	var d: Vector2 = p[b] - p[a]
	var far: float = maxf(d.length(), 0.0001)
	if far < least:
		var fix: Vector2 = d * ((least - far) / far) * 0.5
		p[a] -= fix
		p[b] += fix


## Keeps a joint above the sand. Friction holds it on gentle slopes and lets
## it slide on steep ones.
func _ground(k: int, last: bool) -> void:
	var ground: float = terrain.y_at(p[k].x)
	var deep: float = p[k].y + RADIUS[k] * _z - ground
	if deep <= 0.0:
		return
	var s: float = terrain.slope_at(p[k].x)
	var up: Vector2 = Vector2(s, -1.0) / sqrt(1.0 + s * s)
	deep *= -up.y
	p[k] += up * deep
	var along: Vector2 = Vector2(-up.y, up.x)
	var moved: float = (p[k] - _old[k]).dot(along)
	var grip: float = 0.10 if k >= Joint.TAIL else _grip
	p[k] -= along * clampf(moved, -deep * grip, deep * grip)
	if last and k < Joint.TAIL:
		# Sand does not bounce, and a little speed is lost in it.
		var rise: float = (p[k] - _old[k]).dot(up)
		if rise > 0.0:
			_old[k] += up * rise * 0.86
		_old[k] = _old[k].lerp(p[k], 0.012)
	var speed: float = deep / STEP
	if speed > 2.2 and _hit_wait <= 0.0 and k != Joint.HAND_B and k != Joint.HAND_F:
		_hit_wait = 0.16
		sand.emit(p[k] + Vector2(0, 0.1), int(clampf(speed * 1.6, 4.0, 16.0)), clampf(speed * 0.45, 1.5, 5.0))
		cue.emit("thud" if speed > 5.0 else "pat")


func _ground_board() -> void:
	var middle: Vector2 = (p[Joint.TAIL] + p[Joint.NOSE]) * 0.5
	var deep: float = middle.y + 0.05 - terrain.y_at(middle.x)
	if deep > 0.0:
		p[Joint.TAIL].y -= deep
		p[Joint.NOSE].y -= deep


# --- muscles -----------------------------------------------------------------

func _pull(k: int, goal: Vector2, strength: float) -> void:
	var d: Vector2 = (goal - p[k]) * strength
	p[k] += d
	_old[k] += d * 0.72


## Pulls the body into a pose. Feet are given from the hip and hands from the
## neck, all in a frame turned by frame (0 is upright in the world).
func _pose(frame: float, lean: float, nod: float, foot_b: Vector2, foot_f: Vector2, hand_b: Vector2, hand_f: Vector2, strength: float) -> void:
	var hip: Vector2 = p[Joint.HIP]
	var neck: Vector2 = Vector2(0, -_long[2]).rotated(lean)
	var head: Vector2 = neck + Vector2(0.03, -0.27).rotated(lean * 0.5 + nod)
	var knee_b: Vector2 = Puppet.joint(Vector2.ZERO, foot_b, _long[0], _long[1], -1.0)
	var knee_f: Vector2 = Puppet.joint(Vector2.ZERO, foot_f, _long[0], _long[1], -1.0)
	var elbow_b: Vector2 = Puppet.joint(neck, neck + hand_b, _long[3], _long[4], 1.0)
	var elbow_f: Vector2 = Puppet.joint(neck, neck + hand_f, _long[3], _long[4], 1.0)
	_pull(Joint.NECK, hip + (neck * _z).rotated(frame), strength)
	_pull(Joint.HEAD, hip + (head * _z).rotated(frame), strength)
	_pull(Joint.KNEE_B, hip + (knee_b * _z).rotated(frame), strength)
	_pull(Joint.KNEE_F, hip + (knee_f * _z).rotated(frame), strength)
	_pull(Joint.FOOT_B, hip + (foot_b * _z).rotated(frame), strength)
	_pull(Joint.FOOT_F, hip + (foot_f * _z).rotated(frame), strength)
	_pull(Joint.ELBOW_B, hip + (elbow_b * _z).rotated(frame), strength)
	_pull(Joint.ELBOW_F, hip + (elbow_f * _z).rotated(frame), strength)
	_pull(Joint.HAND_B, hip + ((neck + hand_b) * _z).rotated(frame), strength)
	_pull(Joint.HAND_F, hip + ((neck + hand_f) * _z).rotated(frame), strength)


## A body that hangs the wrong way turns round her hip, at most this far a
## step. A pull alone would press legs or chest straight through her.
func _turn_upright(legs: float, most: float) -> void:
	_turn_part([Joint.NECK, Joint.HEAD, Joint.ELBOW_B, Joint.ELBOW_F, Joint.HAND_B, Joint.HAND_F], Joint.NECK, -PI * 0.5, most)
	_turn_part([Joint.KNEE_B, Joint.FOOT_B], Joint.FOOT_B, legs, most)
	_turn_part([Joint.KNEE_F, Joint.FOOT_F], Joint.FOOT_F, legs, most)


func _turn_part(part: Array[int], lead: int, to: float, most: float) -> void:
	var hip: Vector2 = p[Joint.HIP]
	var off: float = wrapf(to - (p[lead] - hip).angle(), -PI, PI)
	if absf(off) < 0.8:
		return
	for k: int in part:
		p[k] = hip + (p[k] - hip).rotated(clampf(off, -most, most))
		_old[k] = p[k] - (hip - _old[Joint.HIP])


## How her body lies right now, 0 is upright.
func _turned() -> float:
	return (p[Joint.NECK] - p[Joint.HIP]).angle() + PI * 0.5


func _slope(at: float) -> float:
	return atan(terrain.slope_at(at))


## One whole somersault as a ball, over the back of her neck and up to sitting.
func _roll(until: float) -> void:
	if _once(9, 0.0):
		_turn0 = _turned()
	var part: float = clampf(clock / until, 0.0, 1.0)
	var hip: float = _start.x + 0.4 + _hard * 0.20 * (1.0 - (1.0 - part) * (1.0 - part))
	var low: float = terrain.y_at(hip) - lerpf(0.62, 0.40, part) * _z
	_pull(Joint.HIP, Vector2(hip, low), 0.12)
	_pose(lerpf(_turn0, TAU + _slope(hip) * 0.6, sin(part * PI * 0.5)), 0.0, 0.5, Vector2(0.42, 0.34), Vector2(0.46, 0.38), Vector2(0.36, 0.42), Vector2(0.40, 0.40), 0.16)


## Sitting in the sand with straight legs. Hips are helped down and kept still.
func _sit(nod: float, hand_b: Vector2, hand_f: Vector2, strength: float) -> void:
	var tilt: float = _slope(p[Joint.HIP].x)
	var foot: Vector2 = Vector2(0.86, 0.06) * minf(1.0, (_long[0] + _long[1]) / 1.1)
	_pose(tilt * 0.6, -0.10 - tilt * 0.4, nod, foot + Vector2(0.10, 0), foot + Vector2(-0.16, 0), hand_b, hand_f, strength)
	var hip: float = p[Joint.HIP].x
	# Legs that are still behind her need room to swing through.
	if _once(10, 0.0):
		_sat = clock
	var room: float = 0.62 * (1.0 - _after(_sat + 0.35, _sat + 0.55)) * clampf((hip - p[Joint.FOOT_F].x) / (0.6 * _z), 0.0, 1.0)
	_pull(Joint.HIP, Vector2(hip, terrain.y_at(hip) - (RADIUS[0] + room) * _z), maxf(strength, 0.03) * 0.9)
	_rest_still(strength)


## Keeps her hips on the sand while arms and legs do something else.
func _lie_down(strength: float) -> void:
	var hip: float = p[Joint.HIP].x
	_pull(Joint.HIP, Vector2(hip, terrain.y_at(hip) - RADIUS[0] * _z), strength)


func _rest_still(strength: float) -> void:
	for k: int in BODY:
		_old[k] = _old[k].lerp(p[k], minf(strength * 0.5, 0.2))


## Standing on her own feet at this place.
func _stand(x: float, crouch: float, lean: float, nod: float, hand_b: Vector2, hand_f: Vector2, strength: float) -> void:
	var legs: float = _long[0] + _long[1]
	var ground: float = terrain.y_at(x)
	_pull(Joint.HIP, Vector2(x, ground - (legs * (0.97 - crouch) + 0.088) * _z), strength)
	var left: float = x - 0.17 * _z
	var right: float = x + 0.15 * _z
	var hip: Vector2 = p[Joint.HIP]
	_pose(0.0, lean, nod, (Vector2(left, terrain.y_at(left) - 0.088 * _z) - hip) / _z, (Vector2(right, terrain.y_at(right) - 0.088 * _z) - hip) / _z, hand_b, hand_f, strength)
	_rest_still(strength)


func _after(from: float, to: float) -> float:
	return smoothstep(from, to, clock)


## Once per fall, when the clock passes this moment.
func _once(number: int, at: float) -> bool:
	if clock < at or _done_cues & (1 << number) != 0:
		return false
	_done_cues |= 1 << number
	return true


## A soft wind at her back keeps her near the place the simulation chose.
func _drift_home(much: float) -> void:
	if clock > 1.0:
		return
	var off: float = clampf(_spot + 0.8 - p[Joint.HIP].x, -5.0, 5.0)
	for k: int in BODY:
		p[k].x += off * much * STEP * STEP
	_free = 0.0


func _place_board(at: Vector2, angle: float, strength: float) -> void:
	var half: Vector2 = Vector2.from_angle(angle) * _rest[10] * 0.5
	_pull(Joint.TAIL, at - half, strength)
	_pull(Joint.NOSE, at + half, strength)


# --- the plays ---------------------------------------------------------------

func _play(view: RiderView) -> void:
	_free = 0.0
	if clock >= _end_from:
		FallEndings.play(self, view, clock - _end_from)
		if reason == RiderSim.Fall.RAVINE:
			_board_back()
		return
	match reason:
		RiderSim.Fall.ROCK:
			_play_rock(view)
		RiderSim.Fall.POT:
			_play_pot(view)
		RiderSim.Fall.CART:
			_play_cart(view)
		RiderSim.Fall.BEAM:
			_play_beam(view)
		RiderSim.Fall.RAVINE:
			_play_ravine(view)
		RiderSim.Fall.CAUGHT:
			_play_caught(view)
		RiderSim.Fall.STORM:
			_play_storm(view)
		_:
			_play_landing(view)


func _play_landing(view: RiderView) -> void:
	_drift_home(6.0)
	var t: float = clock
	if variant == 0:
		# Over the front, flat on her face, a long slide with her legs in the
		# air, they flop, she lifts her head and blows out sand.
		if t < 1.35:
			view.feel(RiderView.Mood.SCARED, 0.2)
			gaze = Vector2(1, 0.5)
			_grip = 0.12
			var lie: float = _slope(p[Joint.HIP].x) + PI * 0.5
			var kick: float = 0.10 * sin(t * 24.0)
			_pose(lie, -0.12, -0.42, Vector2(-0.55, 0.62 + kick), Vector2(-0.62, 0.50 - kick), Vector2(0.10, -0.62), Vector2(0.16, -0.60), 0.045 * _after(0.05, 0.4))
			if t > 0.5 and int(t * 120.0) % 9 == 0:
				sand.emit(p[Joint.NECK] + Vector2(0.4, 0.2), 2, 2.4)
		elif t < 1.75:
			_grip = 0.9
			view.feel(RiderView.Mood.DIZZY, 0.2)
			_rest_still(0.03)
		elif t < 2.35:
			if _once(0, 1.95):
				cue.emit("oof")
			_grip = 0.9
			_pose(_slope(p[Joint.HIP].x) + PI * 0.5, 0.0, -0.10, Vector2(0.0, 1.02), Vector2(0.06, 1.02), Vector2(0.30, -0.45), Vector2(0.35, -0.42), 0.05)
			_rest_still(0.05)
		else:
			# Up on her elbows. She blows out a fountain of sand, then lies there
			# with swinging feet as if this was the beach.
			_grip = 0.9
			gaze = PLAYER
			var lie: float = _slope(p[Joint.HIP].x) + PI * 0.5
			var blow: float = _after(2.40, 2.50) * (1.0 - _after(2.82, 2.92))
			var rest: float = _after(2.90, 3.10)
			var swing: float = 0.26 * sin(t * 7.0)
			_pose(lie, -0.72, lerpf(-0.75, -0.55, rest) - 0.15 * blow, Vector2(0.02, 1.02).lerp(Vector2(-0.52 + swing, 0.66), rest), Vector2(0.10, 0.90).lerp(Vector2(-0.52 - swing, 0.62), rest), Vector2(0.44, 0.06).lerp(Vector2(0.34, -0.20), rest), Vector2(0.48, 0.02).lerp(Vector2(0.38, -0.22), rest), 0.10)
			_lie_down(0.26)
			_rest_still(0.06)
			view.feel(RiderView.Mood.ANNOYED if t < 2.95 else RiderView.Mood.PROUD, 0.2)
			if _once(1, 2.48):
				cue.emit("spit")
			if t > 2.48 and t < 2.95 and int(t * 120.0) % 2 == 0:
				var fly: float = fposmod((t - 2.48) * 2.6, 0.55)
				sand.emit(p[Joint.HEAD] + Vector2(0.25 + 4.2 * fly, 0.05 - 5.6 * fly + 11.0 * fly * fly) * _z, 1, 0.5)
	elif variant == 1:
		# A ball that rolls, ends up sitting, looks proud, and falls over.
		if t < 0.95:
			view.feel(RiderView.Mood.SCARED, 0.2)
			_grip = 0.3
			_roll(0.95)
		elif t < 2.10:
			view.feel(RiderView.Mood.DIZZY if t < 1.55 else RiderView.Mood.PROUD, 0.2)
			gaze = PLAYER
			var proud: float = _after(1.55, 1.75)
			_sit(0.10 * sin(t * 9.0) * (1.0 - proud), Vector2(-0.30, 0.44), Vector2(0.32, 0.40).lerp(Vector2(0.36, -0.52), proud), 0.10 * _after(0.95, 1.25))
			if _once(0, 1.60):
				cue.emit("laugh")
		else:
			# Slowly backwards, stiff as a board.
			view.feel(RiderView.Mood.PROUD if t < 2.45 else RiderView.Mood.DIZZY, 0.2)
			var over: float = _after(2.10, 2.55)
			var tilt: float = _slope(p[Joint.HIP].x)
			_grip = 0.9
			_pose(tilt - 1.42 * over * over, -0.10, 0.0, Vector2(0.90, 0.04), Vector2(0.72, 0.04), Vector2(-0.30, 0.44), Vector2(0.36, -0.52), 0.12)
			_rest_still(0.10)
			if _once(1, 2.52):
				cue.emit("oof")
				sand.emit(p[Joint.NECK], 12, 2.6)
	else:
		# Head first into the sand like an ostrich, legs in the air.
		var root: Vector2 = Vector2(_start.x + _hard * 0.30, 0.0)
		root.y = terrain.y_at(root.x)
		if t < 0.42:
			view.feel(RiderView.Mood.SCARED, 0.2)
			_pose(PI * 0.9, 0.0, 0.0, Vector2(-0.05, 1.0), Vector2(0.15, 0.95), Vector2(-0.2, -0.60), Vector2(0.2, -0.60), 0.05)
			_pull(Joint.HEAD, root + Vector2(0, -0.24), 0.03 * _after(0.1, 0.4))
		elif t < 2.05:
			if _once(0, 0.42):
				sand.emit(root, 22, 5.0)
				cue.emit("thud")
			_free = 1.0
			_x0 = root.x
			var kick: float = sin(t * 13.0) * (1.0 - _after(0.75, 0.95) + _after(1.15, 1.3))
			_pull(Joint.HEAD, root + Vector2(0, 0.10), 0.30)
			_pull(Joint.NECK, root + Vector2(0.0, -0.14), 0.30)
			_pull(Joint.HIP, root + Vector2(0.04 * kick, -0.14 - _long[2] * _z), 0.20)
			_pose(PI, 0.0, 0.0, Vector2(-0.16 + 0.30 * kick, 0.94), Vector2(0.20 - 0.30 * kick, 0.90), Vector2(-0.36, -0.10), Vector2(0.38, -0.12), 0.10)
			_pull(Joint.HAND_B, root + Vector2(-0.42, -0.06), 0.2)
			_pull(Joint.HAND_F, root + Vector2(0.42, -0.06), 0.2)
			_rest_still(0.05)
		else:
			# Plop, and out comes a very sandy face.
			if _once(1, 2.05):
				cue.emit("plop")
				sand.emit(root, 12, 3.0)
				for k: int in BODY:
					p[k].y -= 0.34
					_old[k] = p[k] + Vector2(0.4, 1.0) * STEP
			var tilt: float = _after(2.05, 2.60)
			if tilt < 1.0:
				_pose(PI * (1.0 - tilt), 0.0, 0.0, Vector2(0.4, 0.8), Vector2(0.5, 0.7), Vector2(-0.4, 0.2), Vector2(0.4, 0.2), 0.05)
			else:
				_sit(0.22 * sin(t * 30.0) * (1.0 - _after(2.95, 3.1)), Vector2(-0.30, 0.44), Vector2(0.30, 0.42), 0.12)
			gaze = PLAYER
			view.feel(RiderView.Mood.DIZZY if t < 3.0 else RiderView.Mood.CALM, 0.2)
			_cover = 0.75 * (1.0 - _after(2.75, 3.1))
			if t > 2.65 and t < 3.0 and int(t * 120.0) % 8 == 0:
				sand.emit(p[Joint.HEAD], 3, 2.6)


func _play_rock(view: RiderView) -> void:
	_drift_home(5.0)
	var t: float = clock
	if variant == 0:
		# The board stops, she does not. Then the board arrives.
		if t < 0.40:
			_place_board(_start + Vector2(-0.2, -0.75), -0.45, 0.10)
		if t < 0.95:
			view.feel(RiderView.Mood.SCARED, 0.2)
			gaze = Vector2(1, 0.4)
			_pose(1.15 + 0.4 * t, 0.0, -0.45, Vector2(-0.10, 1.0), Vector2(0.10, 0.96), Vector2(0.05, -0.66), Vector2(0.12, -0.64), 0.05)
		elif t < 1.95:
			_grip = 0.8
			view.feel(RiderView.Mood.DIZZY if t < 1.5 else RiderView.Mood.CALM, 0.2)
			gaze = PLAYER
			_sit(0.0, Vector2(-0.32, 0.44), Vector2(0.32, 0.40), 0.03 + 0.07 * _after(1.2, 1.5))
			var under: float = p[Joint.HIP].x
			_pull(Joint.HIP, Vector2(under, terrain.y_at(under) - RADIUS[0] * _z), 0.22)
		else:
			var tap: Vector2 = p[Joint.HEAD] + Vector2(-0.95, -0.36)
			if t < 2.12:
				# It comes flying from the left in a high arc.
				var fly: float = clampf((t - 1.95) / 0.17, 0.0, 1.0)
				_place_board(tap + Vector2(-3.0 * (1.0 - fly), -1.6 * (1.0 - fly)), lerpf(-1.6, 0.35, fly), 0.5)
			elif _once(0, 2.12):
				cue.emit("bonk")
				_old[Joint.HEAD] = p[Joint.HEAD] - Vector2(3.2, 3.0) * STEP
				_board(Vector2(-1.2, -4.0), -5.0)
			view.feel(RiderView.Mood.SCARED if t < 2.12 else RiderView.Mood.DIZZY if t < 2.75 else RiderView.Mood.ANNOYED, 0.2)
			gaze = PLAYER
			_sit(0.18 * sin(t * 11.0) * (1.0 - _after(2.6, 2.9)), Vector2(-0.32, 0.44), Vector2(0.02, -0.38), 0.09)
		if t > 0.40 and t < 1.95:
			# Until then it waits behind the rock.
			_place_board(Vector2(_start.x - 0.4, terrain.y_at(_start.x - 0.4) - 1.05), -1.15, 0.15)
	elif variant == 1:
		# She lands on her feet and runs it out. Nobody saw the board coming.
		if t < 1.35:
			view.feel(RiderView.Mood.SCARED if t < 0.8 else RiderView.Mood.FOCUSED, 0.2)
			gaze = Vector2(1, 0.3)
			var x: float = _start.x + 1.2 + (_hard * 0.34) * (1.0 - pow(1.0 - minf(t / 1.35, 1.0), 1.7))
			var step: float = t * 17.0
			var drop: float = _after(0.0, 0.32)
			var legs: float = (_long[0] + _long[1]) * _z
			var goal: Vector2 = Vector2(x, lerpf(_start.y - 1.9, terrain.y_at(x) - legs * 0.86, drop))
			_pull(Joint.HIP, goal, 0.12)
			_pose(0.0, 0.34 * (1.0 - _after(0.9, 1.3)), 0.0, Vector2(0.52 * sin(step), 0.86 - 0.34 * maxf(cos(step), 0.0)), Vector2(-0.52 * sin(step), 0.86 - 0.34 * maxf(-cos(step), 0.0)), Vector2(-0.42 * sin(step), 0.30), Vector2(0.42 * sin(step), 0.30), 0.22)
			if int(t * 120.0) % 22 == 0 and t > 0.35:
				sand.emit(Vector2(p[Joint.HIP].x, terrain.y_at(p[Joint.HIP].x)), 5, 2.4)
				cue.emit("pat")
			_place_board(Vector2(_start.x - 0.9, terrain.y_at(_start.x - 0.9) - 0.5), -0.4, 0.08)
			_x0 = p[Joint.HIP].x
		elif t < 2.25:
			# Ta-da!
			view.feel(RiderView.Mood.PROUD, 0.2)
			gaze = PLAYER
			var up: float = _after(1.40, 1.6)
			_stand(_x0, 0.02 + 0.02 * sin(t * 9.0), -0.10 * up, -0.10 * up, Vector2(-0.30, 0.40).lerp(Vector2(-0.42, -0.50), up), Vector2(0.30, 0.40).lerp(Vector2(0.46, -0.48), up), 0.16)
			if _once(0, 1.5):
				cue.emit("laugh")
			var slide: float = clampf((t - 1.75) / 0.5, 0.0, 1.0)
			var bx: float = lerpf(_x0 - 5.5, _x0 - 0.55, slide)
			_place_board(Vector2(bx, terrain.y_at(bx) - 0.075), _slope(bx), 0.4)
		else:
			# It takes her legs away and she sits down on it.
			if _once(1, 2.25):
				cue.emit("oof")
				_throw(Vector2(1.2, -1.6), -2.4)
			view.feel(RiderView.Mood.SCARED if t < 2.6 else RiderView.Mood.ANNOYED, 0.2)
			gaze = Vector2(1, 0.5) if t < 2.8 else PLAYER
			var bx: float = _x0 + 0.35 + 0.5 * _after(2.25, 3.0)
			_place_board(Vector2(bx, terrain.y_at(bx) - 0.075), _slope(bx), 0.3)
			if t > 2.40:
				_sit(0.0, Vector2(-0.30, 0.42), Vector2(0.30, 0.42), 0.09 * _after(2.4, 2.7))
				_pull(Joint.HIP, Vector2(bx - 0.25, terrain.y_at(bx - 0.25) - 0.16 - RADIUS[0] * _z), 0.14 * _after(2.45, 2.8))
	else:
		# A full somersault onto her seat. Where is the board? Up there.
		if t < 0.9:
			view.feel(RiderView.Mood.SCARED, 0.2)
			_pose(_turned(), 0.0, 0.4, Vector2(0.40, 0.42), Vector2(0.46, 0.46), Vector2(0.36, 0.40), Vector2(0.40, 0.36), 0.04)
			_x0 = p[Joint.HIP].x
		else:
			_grip = 0.9
			var look: float = _after(1.35, 1.5) * (1.0 - _after(2.1, 2.2))
			view.feel(RiderView.Mood.DIZZY if t < 1.35 else RiderView.Mood.CALM if t < 2.2 else RiderView.Mood.SCARED if t < 2.35 else RiderView.Mood.PROUD, 0.2)
			gaze = Vector2(0.2, -1.0) if t > 1.35 and t < 2.12 else PLAYER
			var lean_on: float = _after(2.45, 2.65)
			_x1 = p[Joint.HIP].x
			_sit(-0.50 * look, Vector2(-0.32, 0.44), Vector2(0.32, 0.40).lerp(Vector2(0.62, -0.08), lean_on), 0.09 * _after(0.9, 1.2))
		var bx: float = p[Joint.HIP].x + 1.02 * _z
		if t < 2.12:
			var high: float = 5.2 * (1.0 - pow(clampf((t - 0.9) / 1.22, -1.0, 1.0), 2.0))
			if t > 0.35:
				_place_board(Vector2(lerpf(_start.x, bx, _after(0.35, 1.9)), terrain.y_at(bx) - 1.0 - high), t * 11.0, 0.25)
		else:
			if _once(0, 2.12):
				cue.emit("twang")
				sand.emit(Vector2(bx, terrain.y_at(bx)), 14, 4.0)
			_free = 1.0
			var shake: float = 0.16 * sin(t * 42.0) * (1.0 - _after(2.12, 2.6))
			var tip: float = 1.35 * pow(_after(2.95, 3.4), 2.0)
			_place_board(Vector2(bx, terrain.y_at(bx)) + Vector2(sin(tip + shake), -cos(tip + shake)) * 1.0, PI * 0.5 + PI + tip + shake, 0.6)
			for k: int in BODY:
				_ground(k, true)


func _play_pot(view: RiderView) -> void:
	_drift_home(6.0)
	var t: float = clock
	if _once(7, 0.02):
		bits.emit(p[Joint.FOOT_F], 14, Color("#C2603A"))
		cue.emit("pot")
	if variant == 0:
		# She walks out of the dust wearing the pot, knocks on it, lifts it, blinks.
		var calm: float = _after(1.15, 1.35)
		var blind: float = sin(t * 8.0) * (1.0 - calm)
		if t < 1.25:
			var x: float = _start.x + 1.0 + _hard * 0.22 * (1.0 - pow(1.0 - minf(t / 1.2, 1.0), 2.0))
			var step: float = t * 13.0
			var legs: float = (_long[0] + _long[1]) * _z
			_pull(Joint.HIP, Vector2(x, terrain.y_at(x) - legs * 0.86), 0.10 * _after(0.1, 0.4))
			_pose(0.0, 0.16 * sin(t * 6.0), 0.0, Vector2(0.34 * sin(step), 0.88 - 0.22 * maxf(cos(step), 0.0)), Vector2(-0.34 * sin(step), 0.88 - 0.22 * maxf(-cos(step), 0.0)), Vector2(0.58, -0.10 + 0.2 * blind), Vector2(0.62, 0.04 - 0.2 * blind), 0.12)
			_x0 = p[Joint.HIP].x
		else:
			var knock: float = _after(1.45, 1.6) * (1.0 - _after(2.15, 2.25))
			var rap: float = 0.10 * maxf(sin((t - 1.6) * 19.0), 0.0)
			var lift: float = _after(2.45, 2.75)
			var near: Vector2 = Vector2(0.28, 0.42).lerp(Vector2(0.36 + rap, -0.34), knock).lerp(Vector2(0.24, -0.66), lift)
			var other: Vector2 = Vector2(-0.24, 0.44).lerp(Vector2(-0.16, -0.66), lift)
			_stand(_x0, 0.05, 0.04 - 0.05 * lift, 0.08 * knock, other, near, 0.14)
			if _once(0, 1.66):
				cue.emit("knock")
			if _once(1, 1.98):
				cue.emit("knock")
			gaze = PLAYER
			view.feel(RiderView.Mood.CALM if t < 3.2 else RiderView.Mood.DELIGHTED, 0.2)
	elif variant == 1:
		# The pot is stuck on her foot. She shakes it, it flies, and finds her head.
		if t < 0.75:
			view.feel(RiderView.Mood.SCARED, 0.2)
			_pose(_turned(), 0.1, 0.2, Vector2(0.4, 0.8), Vector2(0.7, 0.5), Vector2(-0.45, -0.3), Vector2(0.45, -0.3), 0.03)
		else:
			_grip = 0.9
			var work: float = _after(1.15, 1.3) * (1.0 - _after(2.05, 2.12))
			var up: float = _after(2.05, 2.15) * (1.0 - _after(2.85, 2.95))
			_sit(-0.45 * up + 0.10 * work, Vector2(-0.32, 0.44), Vector2(0.32, 0.38).lerp(Vector2(0.10, -0.42), _after(3.0, 3.2)), 0.09 * _after(0.75, 1.1))
			var hip: Vector2 = p[Joint.HIP]
			var leg: float = _slope(hip.x) * 0.6
			_pull(Joint.FOOT_F, hip + (Vector2(0.86 + 0.14 * sin(t * 27.0), -0.34 + 0.12 * cos(t * 27.0)) * _z).rotated(leg), 0.16 * work)
			view.feel(RiderView.Mood.DIZZY if t < 1.1 else RiderView.Mood.ANNOYED if t < 2.05 else RiderView.Mood.CALM if t < 2.95 else RiderView.Mood.ANNOYED, 0.2)
			gaze = Vector2(0.9, 0.7) if t < 2.05 else Vector2(0.2, -1.0) if t < 2.9 else PLAYER
			if _once(0, 2.06):
				cue.emit("whoosh")
			if _once(1, 2.95):
				cue.emit("knock")
				_old[Joint.HEAD] = p[Joint.HEAD] - Vector2(0.4, 3.0) * STEP
	else:
		# A roll through the shards. What is left hangs around her neck, and she
		# waves in it like a queen.
		if t < 0.85:
			view.feel(RiderView.Mood.SCARED, 0.2)
			_grip = 0.3
			_roll(0.85)
		else:
			_grip = 0.9
			var look: float = _after(1.5, 1.65) * (1.0 - _after(2.25, 2.4))
			var show_off: float = _after(2.35, 2.6)
			_sit(0.40 * look - 0.12 * show_off, Vector2(-0.32, 0.44).lerp(Vector2(-0.26, 0.30), show_off), Vector2(0.32, 0.40).lerp(Vector2(0.24, 0.02), look).lerp(Vector2(0.40 + 0.09 * sin(t * 8.0), -0.46), show_off), 0.09 * _after(0.85, 1.15))
			view.feel(RiderView.Mood.DIZZY if t < 1.45 else RiderView.Mood.SCARED if t < 2.0 else RiderView.Mood.PROUD, 0.2)
			gaze = Vector2(0.4, 1.0) if t < 2.3 else PLAYER
			if _once(0, 2.45):
				cue.emit("laugh")


func _play_cart(view: RiderView) -> void:
	# Head first into the hay. Two feet wiggle. Then a head with straw in it.
	var t: float = clock
	var hill: Vector2 = Vector2(_spot, terrain.y_at(_spot))
	_free = 1.0 if t > 0.25 else 0.0
	if t < 0.45:
		view.feel(RiderView.Mood.SCARED, 0.2)
		_pose(PI * 0.75, 0.0, 0.0, Vector2(0.0, 1.0), Vector2(0.15, 0.9), Vector2(-0.1, -0.62), Vector2(0.1, -0.62), 0.05)
		_pull(Joint.HEAD, hill + Vector2(-0.1, -0.30), 0.05 * _after(0.12, 0.45))
	elif t < 1.95:
		if _once(0, 0.45):
			bits.emit(hill + Vector2(0, -1.0), 26, Color("#F2D27A"))
			cue.emit("hay")
		var wiggle: float = sin(t * 15.0) * (1.0 - _after(0.95, 1.1) + _after(1.3, 1.4))
		_pull(Joint.HIP, hill + Vector2(0.0, -1.02 * _z), 0.25)
		_pose(PI * 0.96, 0.0, 0.2, Vector2(-0.18 + 0.20 * wiggle, 0.92), Vector2(0.24 - 0.20 * wiggle, 0.86), Vector2(-0.3, -0.2), Vector2(0.3, -0.2), 0.16)
		_rest_still(0.10)
	else:
		if _once(1, 2.15):
			bits.emit(hill + Vector2(0, -1.0), 14, Color("#F2D27A"))
			cue.emit("plop")
		var rise: float = _after(2.0, 2.3)
		_pull(Joint.HIP, hill + Vector2(0.05, lerpf(-0.55, -0.50 - 0.12 * _z, rise)), 0.20)
		var shake: float = 0.24 * sin(t * 24.0) * _after(2.45, 2.5) * (1.0 - _after(2.75, 2.85))
		_pose(0.0, 0.0, shake, Vector2(0.55, 0.12), Vector2(0.62, 0.14), Vector2(-0.52, 0.02), Vector2(0.54, 0.02), 0.13)
		_rest_still(0.10)
		view.feel(RiderView.Mood.DIZZY if t < 2.45 else RiderView.Mood.CALM if t < 2.85 else RiderView.Mood.DELIGHTED, 0.2)
		gaze = PLAYER
		if t > 2.45 and t < 2.8 and int(t * 120.0) % 14 == 0:
			bits.emit(p[Joint.HEAD], 2, Color("#F2D27A"))


func _play_beam(view: RiderView) -> void:
	# Folded over the bar like washing. She hangs. She slides. She arrives.
	var t: float = clock
	var bar: Vector2 = Vector2(_start.x + 0.55, terrain.y_at(_start.x + 0.55) - 2.95)
	if t < 1.75:
		_free = 1.0
		if _once(0, 0.08):
			cue.emit("beam")
			view.feel(RiderView.Mood.SCARED, 0.5)
		var swing: float = 0.30 * exp(-t * 1.6) * sin(t * 9.0)
		_pull(Joint.HIP, bar + Vector2(0.0, -0.20), 0.14 + 0.2 * _after(0.05, 0.2))
		_pose(PI * 0.94, 0.0, swing, Vector2(0.42 - swing, -0.90), Vector2(0.30 - swing, -0.96), Vector2(0.10 + swing, -0.62), Vector2(-0.08 + swing, -0.64), 0.09 * _after(0.02, 0.3))
		if t > 0.7:
			view.feel(RiderView.Mood.DIZZY if t < 1.25 else RiderView.Mood.CALM, 0.2)
			gaze = PLAYER
		_x0 = p[Joint.HIP].x
	elif t < 2.75:
		# Very slowly, nose first, holding on with the backs of her knees.
		if _once(1, 1.80):
			cue.emit("squeak")
		_free = 1.0
		var slide: float = pow(_after(1.75, 2.70), 1.6)
		view.feel(RiderView.Mood.ANNOYED if t < 2.4 else RiderView.Mood.SCARED, 0.2)
		var floor_y: float = terrain.y_at(bar.x + 0.35) - (_long[2] + 0.52) * _z
		_pull(Joint.HIP, (bar + Vector2(0.0, -0.20)).lerp(Vector2(bar.x + 0.35, floor_y), slide), 0.22)
		_pose(PI * 0.95, 0.0, -0.25, Vector2(0.42, -0.90).lerp(Vector2(-0.10, 1.0), slide) + Vector2(0.5 * sin(slide * PI), 0.0), Vector2(0.30, -0.96).lerp(Vector2(0.10, 0.98), slide) + Vector2(0.5 * sin(slide * PI), 0.0), Vector2(0.10, -0.60), Vector2(-0.06, -0.62), 0.14)
		_rest_still(0.05)
	else:
		if _once(2, 2.76):
			cue.emit("oof")
			sand.emit(p[Joint.HEAD], 12, 2.6)
			# Nothing of her may start inside the sand, or it would throw her up.
			var deep: float = 0.0
			for k: int in BODY:
				deep = maxf(deep, p[k].y + RADIUS[k] * _z - terrain.y_at(p[k].x))
			for k: int in BODY:
				p[k].y -= deep
			_throw(Vector2(0.3, 0.0), -3.2)
		_free = 0.0
		_grip = 0.9
		gaze = PLAYER
		view.feel(RiderView.Mood.DIZZY if t < 3.25 else RiderView.Mood.PROUD, 0.2)
		if t < 3.05:
			_pose(PI * 0.5 + _slope(p[Joint.HIP].x), 0.0, 0.0, Vector2(0.0, 1.0), Vector2(0.1, 0.9), Vector2(0.3, -0.4), Vector2(0.36, -0.3), 0.05)
		else:
			# On her side, head in her hand, as if that had been the plan.
			_pose(PI * 0.5 + _slope(p[Joint.HIP].x), -0.55, -0.95, Vector2(0.0, 1.02), Vector2(0.22, 0.72), Vector2(0.30, 0.20), Vector2(0.24, -0.20), 0.07)
			_rest_still(0.07)


func _play_ravine(view: RiderView) -> void:
	# Runs on air, looks down, looks at us, drops. The kite has seen enough.
	var t: float = clock
	_free = 1.0
	if t < 1.55:
		var run: float = 1.0 - _after(0.62, 0.80)
		var step: float = t * 24.0
		var hover: Vector2 = _start + Vector2(minf(t, 0.7) * 0.9, -1.15 + 0.05 * sin(t * 9.0))
		_pull(Joint.HIP, hover, 0.16)
		_pose(0.0, 0.26 * run, 0.36 * _after(0.80, 0.92) * (1.0 - _after(1.12, 1.22)), Vector2(0.5 * sin(step) * run - 0.10, 0.92 - 0.30 * maxf(cos(step), 0.0) * run), Vector2(-0.5 * sin(step) * run + 0.12, 0.92 - 0.30 * maxf(-cos(step), 0.0) * run),
			Vector2(-0.45 * sin(step) * run - 0.10, 0.36), Vector2(0.45 * sin(step) * run + 0.12, 0.36).lerp(Vector2(0.42, -0.42 + 0.06 * sin(t * 16.0)), _after(1.22, 1.35)), 0.24)
		view.feel(RiderView.Mood.FOCUSED if t < 0.65 else RiderView.Mood.CALM if t < 1.15 else RiderView.Mood.SCARED, 0.2)
		gaze = Vector2(1, 0) if t < 0.7 else Vector2(0.1, 1.0) if t < 1.12 else PLAYER
		if _once(0, 1.30):
			cue.emit("whoa")
	elif t < 2.05:
		# Down she goes, arms last.
		if _once(1, 1.56):
			cue.emit("drop")
		_pose(0.0, 0.0, -0.3, Vector2(-0.12, 0.98), Vector2(0.12, 0.96), Vector2(-0.16, -0.66), Vector2(0.18, -0.64), 0.07)
	elif t < 2.85:
		# The string goes tight and up she comes.
		if _once(2, 2.06):
			cue.emit("twang")
			_x0 = p[Joint.HIP].x
			_hard = p[Joint.HIP].y
		_turn_upright(PI * 0.5, 0.08)
		var up: float = _after(2.05, 2.80)
		var side: float = _edge
		var goal: Vector2 = Vector2(lerpf(_x0, side, up * up), lerpf(_hard, terrain.y_at(side) - 0.55, up) - 3.4 * sin(up * PI))
		# She hangs from the string, so shoulders and hands lead, hips follow.
		var tall: float = _long[2] * _z
		_pull(Joint.NECK, goal + Vector2(0.0, -tall), 0.20)
		_pull(Joint.HAND_B, goal + Vector2(-0.08, -tall - 0.62 * _z), 0.20)
		_pull(Joint.HIP, goal, 0.12)
		_pose(0.0, 0.10, -0.2, Vector2(-0.30 * sin(t * 14.0), 0.94).lerp(Vector2(0.70, 0.30), _after(2.55, 2.75)), Vector2(0.30 * sin(t * 14.0), 0.90).lerp(Vector2(0.62, 0.36), _after(2.55, 2.75)), Vector2(-0.10, -0.66), Vector2(0.02, -0.66), 0.10 + 0.20 * _after(2.30, 2.50))
		view.feel(RiderView.Mood.SCARED, 0.2)
		gaze = Vector2(-0.3, -1.0)
	else:
		if _once(3, 2.85):
			_throw(Vector2.ZERO, 0.0)
		_free = 0.0
		_grip = 0.9
		_pull(Joint.HIP, Vector2(_edge, p[Joint.HIP].y), 0.10)
		_sit(0.0, Vector2(-0.30, -0.42), Vector2(0.30, 0.40).lerp(Vector2(0.24, -0.27), _after(3.05, 3.2)), 0.10)
		_lie_down(0.10)
		view.feel(RiderView.Mood.DIZZY if t < 3.05 else RiderView.Mood.CALM, 0.2)
		gaze = PLAYER
	if t < 2.60:
		_place_board(Vector2((_x0 + _x1) * 0.5 if t > 2.1 else p[Joint.TAIL].x + 1.0, _start.y + 9.0 * t * t), 2.0 * t, 0.10)
	else:
		_board_back()


## Her board comes flying out of the ravine and lands behind her.
func _board_back() -> void:
	var edge: float = _edge - 2.7
	var up: float = 1.0 - _after(2.75, 3.15)
	_place_board(Vector2(edge, terrain.y_at(edge) - 0.08 - 3.0 * up), _slope(edge) + 2.0 * up, 0.3)


func _play_caught(view: RiderView) -> void:
	_drift_home(4.0)
	var t: float = clock
	if t < 0.9:
		view.feel(RiderView.Mood.SCARED, 0.2)
		_pose(_turned(), 0.0, 0.3, Vector2(0.35, 0.7), Vector2(0.5, 0.6), Vector2(-0.3, -0.4), Vector2(0.4, -0.3), 0.035)
		_x0 = p[Joint.HIP].x
	if variant == 0:
		# The camel sits down on her scarf. She wants to leave. The scarf does not.
		if t < 1.35:
			_x0 = p[Joint.HIP].x
		camel_x = _x0 - 2.2
		camel_sits = _after(1.15, 1.45)
		if t >= 0.9 and t < 1.35:
			_sit(0.0, Vector2(-0.30, 0.42), Vector2(0.30, 0.42), 0.10 * _after(0.9, 1.1))
			gaze = Vector2(-1, -0.4)
		elif t >= 1.35:
			var go: float = _after(1.35, 1.65)
			# Tip-toe away, further, further, and back like a rubber band.
			var walk: float = 1.25 * _after(1.6, 2.25)
			var back: float = _after(2.36, 2.46)
			var x: float = _x0 + walk * (1.0 - back) - 0.5 * back
			if back < 0.5:
				var step: float = t * 10.0
				var on: float = _after(1.6, 1.7)
				_stand(x, 0.10, 0.30 * on - 0.5 * _after(2.25, 2.36), -0.10, Vector2(-0.30 - 0.1 * sin(step) * on, 0.30), Vector2(0.44, 0.10 + 0.1 * sin(step) * on), 0.14 * go)
				_pull(Joint.FOOT_F, p[Joint.FOOT_F] + Vector2(0.02, -0.10 * maxf(sin(step), 0.0) * on), 0.4)
				view.feel(RiderView.Mood.CALM if t < 2.2 else RiderView.Mood.SCARED, 0.2)
				gaze = Vector2(1, 0) if t < 2.1 else PLAYER
			else:
				if _once(0, 2.42):
					cue.emit("twang")
				if _once(1, 2.62):
					cue.emit("grunt")
				_sit(0.0, Vector2(-0.30, 0.42), Vector2(0.30, 0.42), 0.12)
				_pull(Joint.HIP, Vector2(x, terrain.y_at(x) - RADIUS[0] * _z), 0.10)
				view.feel(RiderView.Mood.DIZZY if t < 2.75 else RiderView.Mood.ANNOYED, 0.2)
				gaze = PLAYER if t > 2.95 else Vector2(-1, -0.3)
	else:
		# The guard shouts. The camel has made a friend.
		camel_x = p[Joint.HIP].x - 2.35 * _z
		camel_reach = _after(1.15, 1.6)
		if _once(3, 0.55):
			cue.emit("guard")
		if _once(4, 1.95):
			cue.emit("guard")
		if t >= 0.9:
			var lick: float = maxf(sin((t - 1.75) * 8.0), 0.0) * _after(1.7, 1.8) * (1.0 - _after(2.85, 2.95))
			_sit(0.26 * lick - 0.05, Vector2(-0.30, 0.42), Vector2(0.30, 0.42).lerp(Vector2(0.02, -0.30), _after(2.95, 3.1)), 0.09 * _after(0.9, 1.2))
			camel_reach += 0.12 * lick
			view.feel(RiderView.Mood.DIZZY if t < 1.3 else RiderView.Mood.SCARED if t < 1.8 else RiderView.Mood.ANNOYED if t < 2.6 else RiderView.Mood.DELIGHTED, 0.2)
			gaze = Vector2(-1, -0.3) if t < 1.8 else PLAYER
			if _once(0, 1.80):
				cue.emit("lick")
			if _once(1, 2.58):
				cue.emit("lick")
			if _once(2, 2.75):
				cue.emit("laugh")


func _play_storm(view: RiderView) -> void:
	# A ball of sand rolls by with hands and feet. It stands up. It sneezes.
	var t: float = clock
	if t < 1.45:
		_drift_home(9.0)
		_grip = 0.8
		_cover = 0.8
		view.feel(RiderView.Mood.SCARED, 0.2)
		var flap: float = 0.20 * sin(t * 21.0)
		_pose(_turned() + 0.10, 0.0, 0.1, Vector2(0.52 + flap, 0.62), Vector2(0.62 - flap, 0.44), Vector2(-0.52, 0.10 + flap), Vector2(0.54, -0.10 - flap), 0.06)
		if int(t * 120.0) % 7 == 0:
			sand.emit(Vector2(p[Joint.HIP].x, terrain.y_at(p[Joint.HIP].x)), 3, 3.0)
		_x0 = p[Joint.HIP].x
	elif t < 2.95:
		# A statue, one arm up, one leg up. It wobbles a little.
		_cover = 1.0
		var tip: float = 0.05 * sin(t * 6.0) + 0.10 * _after(2.5, 2.9)
		_stand(_x0, 0.02, tip, 0.0, Vector2(-0.34, 0.30), Vector2(0.40, -0.50), 0.13 * _after(1.45, 1.75))
		var hip: Vector2 = p[Joint.HIP]
		_pull(Joint.FOOT_F, hip + Vector2(0.10, 0.50) * _z, 0.2 * _after(1.6, 1.8))
		_pull(Joint.KNEE_F, hip + Vector2(0.50, 0.20) * _z, 0.2 * _after(1.6, 1.8))
		view.feel(RiderView.Mood.CALM, 0.2)
		gaze = PLAYER if t > 2.1 else Vector2(1, 0)
	else:
		if _once(0, 3.0):
			cue.emit("sneeze")
			sand.emit(p[Joint.NECK], 26, 5.0)
			sand.emit(p[Joint.HIP], 18, 4.0)
		_cover = 1.0 - _after(3.0, 3.08)
		var shake: float = sin(t * 34.0) * (1.0 - _after(3.3, 3.5))
		_stand(_x0, 0.06, 0.08 * shake, 0.20 * shake, Vector2(-0.44, 0.24 + 0.1 * shake), Vector2(0.44, 0.24 - 0.1 * shake), 0.14)
		view.feel(RiderView.Mood.DIZZY if t < 3.35 else RiderView.Mood.DELIGHTED, 0.2)
		gaze = PLAYER


# --- things ------------------------------------------------------------------

func _show_things() -> void:
	var t: float = clock
	var head: Vector2 = p[Joint.HEAD]
	var nod: float = (head - p[Joint.NECK]).angle() + PI * 0.5
	_pot.visible = false
	_collar.visible = false
	_hay.visible = reason == RiderSim.Fall.CART and t > 0.12
	_straw.visible = reason == RiderSim.Fall.CART and t > 2.0 and ending != FallEndings.End.BURIED
	_ball.visible = reason == RiderSim.Fall.STORM and t < 1.62
	_mound.visible = reason == RiderSim.Fall.LANDING and variant == 2 and t > 0.42
	if _mound.visible:
		var low: float = _after(2.05, 2.2) if ending != FallEndings.End.BURIED else 0.0
		_mound.position = Vector2(_x0, terrain.y_at(_x0) + 0.10 * low)
		_mound.rotation = _slope(_x0)
		_mound.scale = Vector2(1.0 + 0.2 * low, _after(0.40, 0.50) * (1.0 - 0.55 * low))
	var dizzy: bool = false
	match reason:
		RiderSim.Fall.LANDING:
			dizzy = variant == 1 and t > 0.98 and t < 1.55
		RiderSim.Fall.ROCK:
			dizzy = variant == 0 and t > 2.14 and t < 2.75
		RiderSim.Fall.BEAM:
			dizzy = t > 2.76 and t < 3.2
		RiderSim.Fall.RAVINE:
			dizzy = t > 2.86 and t < 3.05
		RiderSim.Fall.CAUGHT:
			dizzy = variant == 0 and t > 2.5 and t < 2.75
	_scarf.visible = camel_sits > 0.3
	if _scarf.visible:
		var held: Vector2 = Vector2(camel_x + 0.75, terrain.y_at(camel_x + 0.75) - 0.03)
		_scarf.position = p[Joint.NECK] + Vector2(-0.04, 0.10) * _z
		var way: Vector2 = held - _scarf.position
		_scarf.rotation = way.angle()
		# Thinner the further she pulls.
		_scarf.scale = Vector2(way.length(), clampf(1.9 / maxf(way.length(), 1.0), 0.55, 1.3) * minf((camel_sits - 0.3) * 2.0, 1.0))
	_stars.visible = dizzy
	_sleep.visible = ending == FallEndings.End.ASLEEP and t > _end_from + 0.6
	if _sleep.visible:
		_sleep.position = head + Vector2(0.30, -0.45) * _z
		_sleep.rotation = 0.10 * sin(t * 1.7)
		_sleep.scale = Vector2.ONE * _z * (0.92 + 0.10 * sin(t * 2.4)) * _after(_end_from + 0.6, _end_from + 0.9)
	if dizzy:
		_stars.position = head + Vector2(0, -0.42 * _z)
		_stars.scale = Vector2(1.0, 0.36) * _z
		_stars.rotation = 0.0
		# Going round, seen from the side.
		_stars.scale.x *= cos(t * 5.0)
	if _hay.visible:
		_hay.position = Vector2(_spot, terrain.y_at(_spot) + 0.02)
		_hay.rotation = _slope(_spot)
		_hay.scale = Vector2.ONE * (0.6 + 0.4 * _after(0.12, 0.4)) * Vector2(1.0, 1.0 + 0.03 * sin(t * 15.0) * (1.0 - _after(1.9, 2.0)))
	if _straw.visible:
		_straw.position = head + Vector2(-0.02, -0.12).rotated(nod) * _z
		_straw.rotation = nod
		_straw.scale = Vector2(_z, _z)
	if _ball.visible:
		_ball.position = (p[Joint.HIP] + p[Joint.NECK]) * 0.5 + Vector2(0, 0.0)
		_ball.position.y = minf(_ball.position.y, terrain.y_at(_ball.position.x) - 0.75)
		_ball.rotation = _turned()
		_ball.scale = Vector2.ONE * (_after(0.0, 0.25) * (1.0 - 0.9 * _after(1.45, 1.60))) * _z
	if reason != RiderSim.Fall.POT:
		return
	_pot.visible = true
	_pot.scale = Vector2(_z, _z)
	_pot.modulate = Color.WHITE
	if variant == 0:
		var lift: float = _after(2.55, 2.85)
		if ending == FallEndings.End.HAT and t > _end_from:
			lift = 1.0 - 0.30 * (0.5 - 0.5 * cos((t - _end_from) * 2.6)) * smoothstep(0.1, 0.5, t - _end_from)
		_pot.position = head + Vector2(0.0, -0.05 - 0.62 * lift).rotated(nod) * _z
		_pot.rotation = nod + 0.10 * sin(t * 40.0) * _after(1.62, 1.66) * (1.0 - _after(2.05, 2.15)) + 0.20 * lift
	elif variant == 1:
		var foot: Vector2 = p[Joint.FOOT_F]
		var shin: float = (foot - p[Joint.KNEE_F]).angle() + PI * 0.5
		if t < 2.06:
			_pot.position = foot + Vector2(0, 0.10).rotated(shin + PI) * _z
			_pot.rotation = shin
			_x1 = _pot.position.x
			_hard = _pot.position.y
		else:
			var fly: float = clampf((t - 2.06) / 0.89, 0.0, 1.0)
			var goal: Vector2 = head + Vector2(0.0, -0.16).rotated(nod) * _z
			_pot.position = Vector2(_x1, _hard).lerp(goal, fly) + Vector2(0, -9.6 * fly * (1.0 - fly))
			_pot.rotation = lerpf(1.6, TAU * 2.0 + nod, fly)
	else:
		_pot.visible = false
		_collar.visible = t > 0.15
		_collar.position = p[Joint.NECK] + Vector2(0.01, -0.035).rotated(nod) * _z
		_collar.rotation = _turned()
		_collar.scale = Vector2(_z, _z) * 1.5
