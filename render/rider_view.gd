class_name RiderView
extends Node2D
## Mira and her friends: a small jointed figure moved by springs. Nothing here
## affects the simulation.

const BOARD: int = 0
const THIGH_B: int = 1
const SHIN_B: int = 2
const THIGH_F: int = 3
const SHIN_F: int = 4
const TORSO: int = 5
const HEAD: int = 6
const UPPER_B: int = 7
const LOWER_B: int = 8
const UPPER_F: int = 9
const LOWER_F: int = 10
const HAIR_A: int = 11
const HAIR_B: int = 12
const HAIR_C: int = 13
const FLAP: int = 14

## Slightly larger than life, so she reads well on a phone.
const FIGURE_SCALE: float = 1.30
const THIGH: float = 0.43
const SHIN: float = 0.43
const UPPER: float = 0.30
const LOWER: float = 0.29
const SPINE: float = 0.56

var puppet: Puppet = Puppet.new(true)
## Where the kite string is held, in world metres.
var hand: Vector2 = Vector2.ZERO
var _meshes: Dictionary = {}
var _hair: String = "braid"
# Springs: value and speed for each part of the pose.
var _pose: PackedFloat64Array = PackedFloat64Array([0.78, 0.1, 0.9, 0.5, -2.2, 0.4, 0.0, 0.0])
var _pose_v: PackedFloat64Array = PackedFloat64Array([0, 0, 0, 0, 0, 0, 0, 0])
var _goal: PackedFloat64Array = PackedFloat64Array([0.78, 0.1, 0.9, 0.5, -2.2, 0.4, 0.0, 0.0])
var _hair_angle: Vector3 = Vector3.ZERO
var _hair_speed: Vector3 = Vector3.ZERO
var _clock: float = 0.0


func _init() -> void:
	add_child(puppet)
	puppet.scale = Vector2(FIGURE_SCALE, FIGURE_SCALE)


## Builds the figure for one entry of riders.json (once, then remembered).
func wear(entry: Dictionary) -> void:
	var id: String = entry["id"]
	_hair = entry["head"]
	if not _meshes.has(id):
		_meshes[id] = _draw_figure(entry)
	puppet.mesh = _meshes[id]


static func _draw_figure(entry: Dictionary) -> ArrayMesh:
	var skin: Color = Color(String(entry["skin"]))
	var top: Color = Color(String(entry["top"]))
	var trim: Color = Color(String(entry["trim"]))
	var legs: Color = Color(String(entry["legs"]))
	var hair: Color = Color(String(entry["hair"]))
	var wood: Color = Color(String(entry["board"]))
	var kind: String = entry["head"]
	var s: Shape = Shape.new()
	# Far arm first, then hair, legs, body, head and near arm.
	s.tag = UPPER_B
	s.limb(Vector2.ZERO, Vector2(UPPER, 0), 0.085, 0.07, top.darkened(0.28))
	s.tag = LOWER_B
	s.limb(Vector2.ZERO, Vector2(LOWER, 0), 0.062, 0.05, skin.darkened(0.22))
	if kind == "braid":
		var width: float = 0.10
		for bone: int in [HAIR_A, HAIR_B, HAIR_C]:
			s.tag = bone
			s.limb(Vector2.ZERO, Vector2(0.24, 0), width, width * 0.8, hair)
			width *= 0.8
		s.ellipse(Vector2(0.27, 0), 0.07, 0.07, trim, Color.TRANSPARENT, 0.0, 10)
	elif kind == "turban":
		for bone: int in [HAIR_A, HAIR_B, HAIR_C]:
			s.tag = bone
			s.limb(Vector2.ZERO, Vector2(0.23, 0), 0.075, 0.085, hair.darkened(0.1))
	elif kind == "shawl":
		for bone: int in [HAIR_A, HAIR_B, HAIR_C]:
			s.tag = bone
			s.limb(Vector2.ZERO, Vector2(0.22, 0), 0.14, 0.12, trim)
	s.tag = THIGH_B
	s.limb(Vector2.ZERO, Vector2(THIGH, 0), 0.125, 0.10, legs.darkened(0.24))
	s.tag = SHIN_B
	s.limb(Vector2.ZERO, Vector2(SHIN, 0), 0.10, 0.075, legs.darkened(0.24))
	# The carved board: long, thin and curled up at the nose.
	s.tag = BOARD
	var deck: PackedVector2Array = PackedVector2Array()
	for k: int in 15:
		var t: float = float(k) / 14.0
		var x: float = lerpf(-0.98, 1.08, t)
		deck.append(Vector2(x, -0.10 - 0.30 * pow(maxf(t - 0.80, 0.0) * 5.0, 2.0) * 0.8 - 0.14 * pow(maxf(0.16 - t, 0.0) * 6.2, 2.0)))
	s.stroke(deck, 0.115, 0.10, wood)
	var inlay: PackedVector2Array = PackedVector2Array([Vector2(-0.72, -0.115), Vector2(0.0, -0.115), Vector2(0.62, -0.115)])
	s.stroke(inlay, 0.03, 0.03, trim)
	s.ellipse(Vector2(1.05, -0.33), 0.055, 0.055, trim, Color.TRANSPARENT, 0.0, 10)
	s.tag = THIGH_F
	s.limb(Vector2.ZERO, Vector2(THIGH, 0), 0.135, 0.105, legs)
	s.tag = SHIN_F
	s.limb(Vector2.ZERO, Vector2(SHIN, 0), 0.105, 0.08, legs)
	s.limb(Vector2(SHIN - 0.02, -0.02), Vector2(SHIN - 0.02, 0.14), 0.065, 0.055, wood.darkened(0.35))
	s.tag = SHIN_B
	s.limb(Vector2(SHIN - 0.02, -0.02), Vector2(SHIN - 0.02, 0.14), 0.065, 0.055, wood.darkened(0.45))
	# Long shirt that flares over the hips.
	s.tag = FLAP
	s.poly(PackedVector2Array([Vector2(-0.17, -0.14), Vector2(0.17, -0.14), Vector2(0.25, 0.30), Vector2(0.0, 0.36), Vector2(-0.30, 0.32)]), top, top.darkened(0.12))
	s.stroke(PackedVector2Array([Vector2(-0.29, 0.30), Vector2(0.0, 0.34), Vector2(0.245, 0.28)]), 0.045, 0.045, trim)
	s.tag = TORSO
	s.poly(PackedVector2Array([Vector2(-0.17, 0.06), Vector2(-0.18, -0.26), Vector2(-0.16, -0.50), Vector2(-0.06, -0.60), Vector2(0.08, -0.60),
		Vector2(0.17, -0.48), Vector2(0.19, -0.24), Vector2(0.17, 0.06)]), top.lightened(0.05), top)
	s.stroke(PackedVector2Array([Vector2(-0.17, -0.04), Vector2(0.0, -0.02), Vector2(0.175, -0.04)]), 0.075, 0.075, trim)
	s.limb(Vector2(0.01, -0.58), Vector2(0.02, -0.68), 0.065, 0.06, skin.darkened(0.12))
	s.tag = HEAD
	match kind:
		"braid":
			s.ellipse(Vector2(-0.03, -0.17), 0.205, 0.205, hair)
			s.ellipse(Vector2(0.045, -0.135), 0.155, 0.165, skin)
			s.poly(PackedVector2Array([Vector2(-0.18, -0.18), Vector2(-0.12, -0.33), Vector2(0.04, -0.375), Vector2(0.17, -0.30), Vector2(0.20, -0.20), Vector2(0.06, -0.235), Vector2(-0.04, -0.17), Vector2(-0.07, -0.05)]), hair)
			s.stroke(PackedVector2Array([Vector2(-0.19, -0.24), Vector2(-0.02, -0.29), Vector2(0.185, -0.245)]), 0.05, 0.045, trim)
		"turban":
			s.ellipse(Vector2(0.03, -0.12), 0.165, 0.17, skin)
			s.ellipse(Vector2(-0.01, -0.27), 0.245, 0.155, hair, hair.darkened(0.12), -0.12)
			s.stroke(PackedVector2Array([Vector2(-0.22, -0.21), Vector2(0.0, -0.27), Vector2(0.21, -0.25)]), 0.05, 0.05, trim)
			s.stroke(PackedVector2Array([Vector2(0.10, -0.045), Vector2(0.17, -0.065), Vector2(0.22, -0.035)]), 0.05, 0.02, Color("#2B1B26"))
		"bun":
			s.ellipse(Vector2(-0.12, -0.36), 0.115, 0.115, hair)
			s.ellipse(Vector2(-0.02, -0.18), 0.20, 0.20, hair)
			s.ellipse(Vector2(0.05, -0.13), 0.15, 0.16, skin)
			s.stroke(PackedVector2Array([Vector2(-0.18, -0.19), Vector2(0.0, -0.20), Vector2(0.17, -0.19)]), 0.045, 0.045, trim)
			s.ellipse(Vector2(0.13, -0.18), 0.075, 0.06, Color("#BFE3E6"))
		"shawl":
			s.ellipse(Vector2(-0.03, -0.17), 0.23, 0.235, trim)
			s.ellipse(Vector2(0.055, -0.135), 0.15, 0.165, skin)
			s.poly(PackedVector2Array([Vector2(-0.06, -0.20), Vector2(0.0, -0.34), Vector2(0.13, -0.33), Vector2(0.18, -0.24), Vector2(0.08, -0.255)]), hair)
			s.stroke(PackedVector2Array([Vector2(0.08, -0.145), Vector2(0.135, -0.13), Vector2(0.20, -0.145)]), 0.03, 0.03, Color("#5A3A36"))
	# Closed, happy eye.
	if kind != "bun" and kind != "shawl":
		s.stroke(PackedVector2Array([Vector2(0.09, -0.145), Vector2(0.125, -0.165), Vector2(0.16, -0.145)]), 0.022, 0.022, Color("#2B1B26"))
	s.tag = UPPER_F
	s.limb(Vector2.ZERO, Vector2(UPPER, 0), 0.09, 0.075, top.lightened(0.07))
	s.limb(Vector2(UPPER - 0.03, 0), Vector2(UPPER - 0.01, 0), 0.076, 0.076, trim)
	s.tag = LOWER_F
	s.limb(Vector2.ZERO, Vector2(LOWER, 0), 0.066, 0.055, skin)
	return s.build()


func landed(force: float) -> void:
	_pose_v[0] -= clampf(force * 0.42, 0.0, 5.0) + clampf((force - 12.0) * 0.5, 0.0, 3.5)


func hopped() -> void:
	_pose_v[0] += 3.2


## Chooses the pose for what she is doing. Order of the goals:
## hip height, body lean, back arm, front arm, back elbow..., head tilt.
func _choose(rider: RiderSim, held: bool) -> void:
	var hip: float = 0.72
	var lean: float = 0.24
	var back: float = 2.75
	var front: float = 0.55
	var bend: float = 0.55
	var head: float = 0.0
	match rider.state:
		RiderSim.State.SIT:
			hip = 0.20
			lean = -0.10
			back = 2.1
			front = 0.75
			bend = 0.5
			head = -0.12
		RiderSim.State.PUSH:
			hip = 0.80
			lean = 0.35 if rider.state_time > 0.55 else 0.12
			back = 2.4
		RiderSim.State.GROUND:
			var fast: float = clampf((rider.speed - 14.0) / 18.0, 0.0, 1.0)
			hip = 0.72 - 0.14 * fast
			lean = 0.22 + 0.30 * fast - 0.25 * rider.angle
			back = 2.85 - 0.2 * fast
			front = 0.45
			if rider.stumble > 0.0:
				lean += 0.5 * sin(rider.stumble * 14.0)
				front = -0.8
		RiderSim.State.AIR:
			if held and rider.flips_in_air + 1 > 0 and absf(rider.spin) > 2.5:
				hip = 0.44
				lean = 0.62
				back = 1.7
				front = 1.05
				bend = 1.3
				head = 0.25
			else:
				hip = 0.64
				lean = 0.10
				back = 3.35
				front = -0.45
				bend = 0.3
		RiderSim.State.ROPE:
			hip = 0.64
			lean = 0.14 + 0.05 * sin(_clock * 7.0)
			back = 3.3 + 0.2 * sin(_clock * 6.0)
			front = -0.25 - 0.2 * sin(_clock * 6.0)
			bend = 0.2
		RiderSim.State.WALL:
			hip = 0.58
			lean = -0.12
			back = 3.9
			front = -0.9
			bend = 0.35
		RiderSim.State.GLIDE:
			hip = 0.84
			lean = 0.30
			back = -1.9
			front = -1.15
			bend = 0.1
			head = -0.2
		RiderSim.State.CRASH:
			if rider.state_time > 1.0 and rider.fall != RiderSim.Fall.RAVINE:
				# Sitting in the sand, one hand on her head.
				hip = 0.20
				lean = -0.06
				back = 2.3
				front = -0.35
				bend = 2.1
				head = 0.12 + 0.05 * sin(_clock * 3.0)
			else:
				hip = 0.46
				lean = 0.8
				back = 3.6
				front = -0.7
				bend = 0.6
	_goal[0] = hip
	_goal[1] = lean
	_goal[2] = back
	_goal[3] = front
	_goal[4] = bend
	_goal[5] = head


## Moves the figure. at and angle are already smoothed between steps.
func update(dt: float, rider: RiderSim, at: Vector2, angle: float, held: bool) -> void:
	_clock += dt
	_choose(rider, held)
	var left: float = minf(dt, 0.05)
	while left > 0.0:
		var h: float = minf(left, 1.0 / 90.0)
		left -= h
		for k: int in 6:
			var stiff: float = 190.0 if k == 0 else 120.0
			var damp: float = 17.0 if k == 0 else 15.0
			_pose_v[k] += ((_goal[k] - _pose[k]) * stiff - _pose_v[k] * damp) * h
			_pose[k] += _pose_v[k] * h
	position = at
	var turn: float = angle
	if rider.state == RiderSim.State.WALL:
		turn -= 0.10
	rotation = turn
	_place(dt, rider, turn)


func _place(dt: float, rider: RiderSim, turn: float) -> void:
	var sitting: float = clampf((0.44 - _pose[0]) * 5.0, 0.0, 1.0)
	var breath: float = 0.012 * sin(_clock * 2.2)
	var hip: Vector2 = Vector2(-0.06 - 0.10 * sitting, -0.14 - clampf(_pose[0], 0.12, 0.95) - breath)
	var foot_b: Vector2 = Vector2(-0.34 + 0.62 * sitting, -0.20)
	var foot_f: Vector2 = Vector2(0.36 + 0.34 * sitting, -0.20)
	var lift: float = 0.0
	if rider.state == RiderSim.State.PUSH and rider.state_time < 0.9:
		# One push with the back foot before standing on the board.
		var t: float = clampf((rider.state_time - 0.35) / 0.5, 0.0, 1.0)
		lift = sin(t * PI)
		foot_b += Vector2(-0.75 * sin(t * TAU) * 0.6 - 0.2 * lift, 0.12 * lift)
	puppet.set_bone(BOARD, Vector2.ZERO, 0.0)
	_leg(THIGH_B, SHIN_B, hip + Vector2(-0.03, 0), foot_b)
	_leg(THIGH_F, SHIN_F, hip + Vector2(0.05, 0), foot_f)
	var lean: float = _pose[1]
	puppet.set_bone(TORSO, hip, lean)
	var flutter: float = 0.10 * sin(_clock * 13.0) * clampf(rider.speed / 24.0, 0.05, 1.0)
	puppet.set_bone(FLAP, hip + Vector2(0, -0.02), lean * 0.35 + clampf(rider.speed * 0.010, 0.0, 0.3) + flutter + 0.25 * sitting)
	var neck: Vector2 = hip + Vector2(0.015, -SPINE - 0.08).rotated(lean)
	var head: float = lean * 0.35 + _pose[5]
	puppet.set_bone(HEAD, neck, head)
	var shoulder: Vector2 = hip + Vector2(0.0, -SPINE + 0.07).rotated(lean)
	_arm(UPPER_B, LOWER_B, shoulder + Vector2(0.02, 0), _pose[2] + lean * 0.4, -_pose[4])
	var tip: Vector2 = _arm(UPPER_F, LOWER_F, shoulder + Vector2(-0.01, 0.01), _pose[3] + lean * 0.4, -_pose[4])
	hand = position + tip.rotated(turn) * FIGURE_SCALE
	_swing_hair(dt, rider, neck, head, turn)
	puppet.push()


func _leg(upper: int, lower: int, hip: Vector2, foot: Vector2) -> void:
	var knee: Vector2 = Puppet.joint(hip, foot, THIGH, SHIN, -1.0)
	puppet.set_bone(upper, hip, (knee - hip).angle())
	puppet.set_bone(lower, knee, (foot - knee).angle())


func _arm(upper: int, lower: int, shoulder: Vector2, angle: float, bend: float) -> Vector2:
	var elbow: Vector2 = shoulder + Vector2.from_angle(angle) * UPPER
	puppet.set_bone(upper, shoulder, angle)
	puppet.set_bone(lower, elbow, angle + bend)
	return elbow + Vector2.from_angle(angle + bend) * LOWER


## Three short links that hang down, trail with speed and lag in a flip.
func _swing_hair(dt: float, rider: RiderSim, neck: Vector2, head: float, turn: float) -> void:
	var wind: Vector2 = Vector2(-rider.vx * 0.075 - 0.25, 1.0 - rider.vy * 0.05)
	var rest: float = wind.angle() - turn
	var h: float = minf(dt, 0.033)
	for k: int in 3:
		var wave: float = 0.16 * sin(_clock * 9.0 - float(k) * 1.1) * clampf(rider.speed / 20.0, 0.12, 1.0)
		var goal: float = rest + wave
		_hair_speed[k] += (angle_difference(_hair_angle[k], goal) * (120.0 - 26.0 * float(k)) - _hair_speed[k] * 9.0) * h
		_hair_angle[k] += _hair_speed[k] * h
	var at: Vector2 = neck + Vector2(-0.17, -0.14).rotated(head)
	if _hair == "turban":
		at = neck + Vector2(-0.21, -0.20).rotated(head)
	elif _hair == "shawl":
		at = neck + Vector2(-0.10, 0.02).rotated(head)
	for k: int in 3:
		puppet.set_bone(HAIR_A + k, at, _hair_angle[k])
		at += Vector2.from_angle(_hair_angle[k]) * 0.215
