class_name RiderView
extends Node2D
## Mira and her friends in motion. Springs with different weight move hips,
## chest, head and hands, so a landing travels from the knees to the hair.
## The figure is drawn by Figure. Nothing here affects the simulation.

enum Mood { CALM, FOCUSED, DELIGHTED, SCARED, DIZZY, PROUD, ANNOYED }
enum Act { NONE, LOOK_BACK, WIPE, WAVE, FIX, POINT, STRETCH, SCRATCH, NOD }

const ACT_TIME: PackedFloat32Array = [0.0, 1.5, 1.3, 1.6, 1.3, 1.5, 2.2, 1.8, 2.4]
## Springs of the pose.
const HIP_X: int = 0
const HIP_Y: int = 1
const PELVIS: int = 2
const LEAN: int = 3
const HEAD: int = 4
const FOOT_BX: int = 5
const FOOT_BY: int = 6
const FOOT_FX: int = 7
const FOOT_FY: int = 8
const NEAR_X: int = 9
const NEAR_Y: int = 10
const FAR_X: int = 11
const FAR_Y: int = 12
const COUNT: int = 13
const STIFF: PackedFloat32Array = [150.0, 210.0, 120.0, 105.0, 85.0, 320.0, 320.0, 320.0, 320.0, 120.0, 120.0, 100.0, 100.0]
const DAMP: PackedFloat32Array = [17.0, 15.5, 14.0, 12.5, 11.0, 28.0, 28.0, 28.0, 28.0, 14.0, 14.0, 12.5, 12.5]
## The deck of the board, and the ankle above it.
const ANKLE: float = 0.195
const LINK_HAIR: float = 0.170
const LINK_CLOTH: float = 0.33

var puppet: Puppet = Puppet.new(true)
## Where the kite string is held, in world metres.
var hand: Vector2 = Vector2.ZERO
## Where her kite is. Far away means that she holds none.
var kite: Vector2 = Vector2(1.0e6, 0.0)
## What she looks at, in world metres. Far away means straight ahead.
var look_at: Vector2 = Vector2(1.0e6, 0.0)
var figure_size: float = 1.0
var kind: String = "braid"
## Sand below her for the hand that drags in it. Null on menus.
var terrain: Terrain = null
var fall: FallBody = null
## The joints as they were drawn last, in world metres (see FallBody.Joint).
var joints: PackedVector2Array = PackedVector2Array()
var _meshes: Dictionary = {}
var _build: Dictionary = {}
var _long: PackedFloat32Array = PackedFloat32Array([0.56, 0.54, 0.64, 0.35, 0.33, 0.93, 0.36, 0.44, 1.0])
var _pose: PackedFloat64Array = PackedFloat64Array()
var _speed: PackedFloat64Array = PackedFloat64Array()
var _goal: PackedFloat64Array = PackedFloat64Array()
var _hair_angle: PackedFloat32Array = PackedFloat32Array([1.6, 1.6, 1.6, 1.6])
var _hair_speed: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0])
var _cloth_angle: PackedFloat32Array = PackedFloat32Array([2.6, 2.6, 2.6])
var _cloth_speed: PackedFloat32Array = PackedFloat32Array([0, 0, 0])
var _load_angle: float = 0.0
var _load_speed: float = 0.0
var _panel_angle: Vector2 = Vector2(1.4, 1.4)
## The wind of the world, blowing against her.
var breeze: float = 0.4
var _clock: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
# Things that travel through the body a moment later.
var _late_chest: float = 0.0
var _late_head: float = 0.0
var _late_time: float = 9.0
var _stretch: float = 0.0
var _wobble: float = 0.0
var _mood: Mood = Mood.CALM
var _mood_left: float = 0.0
var _blink: float = 2.0
var _blink_left: float = 0.0
var _gaze: Vector2 = Vector2.ZERO
var _brow: Vector2 = Vector2.ZERO
var _mouth: float = 1.0
var _act: Act = Act.NONE
var _act_time: float = 0.0
var _act_wait: float = 3.0
var _slope: float = 0.0
var _vertical: float = 0.0
var _blend: float = 0.0
var _from: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	add_child(puppet)
	_rng.seed = 7
	_pose.resize(COUNT)
	_speed.resize(COUNT)
	_goal.resize(COUNT)
	joints.resize(FallBody.JOINTS)
	_from.resize(FallBody.JOINTS)
	_stand()


func _stand() -> void:
	for k: int in COUNT:
		_goal[k] = [-0.06, 0.9, 0.0, 0.2, 0.0, 0.0, 0.0, 0.0, 0.0, 0.32, 0.30, -0.35, -0.30][k]
		_pose[k] = _goal[k]
		_speed[k] = 0.0


## Builds the figure for one entry of riders.json (once, then remembered).
var scarf_color: Color = Color.WHITE


func wear(entry: Dictionary) -> void:
	var id: String = entry["id"]
	kind = entry["head"]
	scarf_color = Color("#C6412B") if kind == "braid" else Color(str(entry["hair" if kind == "turban" else "trim" if kind == "bun" else "top"]))
	_build = entry["build"]
	if not _meshes.has(id):
		_meshes[id] = Figure.draw(entry)
	puppet.mesh = _meshes[id]
	figure_size = float(_build["size"])
	puppet.scale = Vector2(figure_size, figure_size)
	for k: int in 9:
		_long[k] = float(_build[["thigh", "shin", "spine", "upper", "lower", "hip", "lean", "stance", "sway"][k]])


func bone_length(k: int) -> float:
	return _long[k]


## Force of a landing. Knees now, chest and head a moment later.
func landed(force: float) -> void:
	var hit: float = clampf(force * 0.34, 0.0, 4.6) + clampf((force - 12.0) * 0.35, 0.0, 2.4)
	_speed[HIP_Y] -= hit
	_speed[HIP_X] -= hit * 0.22
	_late_chest = hit * 1.5
	_late_head = hit * 1.7
	_late_time = 0.0


## A jump: the short dip has just happened, now everything stretches.
func hopped() -> void:
	_speed[HIP_Y] += 3.6
	_speed[NEAR_Y] -= 6.0
	_speed[FAR_Y] -= 4.0
	_stretch = 0.30


## A mood that never replaces a stronger one that is still on her face.
func feel_quietly(mood: Mood, seconds: float) -> void:
	if _mood_left <= 0.0 or _mood == mood:
		feel(mood, seconds)


func wobble() -> void:
	_wobble = 1.0


func feel(mood: Mood, seconds: float) -> void:
	_mood = mood
	_mood_left = seconds


## Something nearby is worth a gesture. She does it if she has the time.
func tempt(act: Act) -> void:
	if _act == Act.NONE and _act_wait < 0.0:
		_begin(act)


func _begin(act: Act) -> void:
	_act = act
	_act_time = 0.0
	_act_wait = _rng.randf_range(4.0, 9.0)


func _set_goal(hip: float, lean: float, head: float, near: Vector2, far: Vector2) -> void:
	_goal[HIP_X] = -0.05
	_goal[HIP_Y] = hip
	_goal[PELVIS] = lean * 0.35
	_goal[LEAN] = lean
	_goal[HEAD] = head
	for k: int in [FOOT_BX, FOOT_BY, FOOT_FX, FOOT_FY] as Array[int]:
		_goal[k] = 0.0
	_goal[NEAR_X] = near.x
	_goal[NEAR_Y] = near.y
	_goal[FAR_X] = far.x
	_goal[FAR_Y] = far.y


## The pose for what she is doing. Hips are measured from the ankles in parts
## of her standing height, hands from the shoulder in metres.
func _choose(rider: RiderSim, held: bool, turn: float) -> void:
	var hip: float = _long[5]
	var lean: float = _long[6]
	var speed: float = rider.speed
	match rider.state:
		RiderSim.State.SIT:
			_set_goal(0.16, -0.10 + 0.02 * sin(_clock * 1.1), -0.10, Vector2(0.30, 0.42), Vector2(-0.34, 0.44))
			_goal[HIP_X] = -0.34
			_goal[PELVIS] = -0.25
			_goal[FOOT_BX] = 0.80
			_goal[FOOT_FX] = 0.30
		RiderSim.State.PUSH:
			_set_goal(hip * 0.98, 0.42 if rider.state_time > 0.55 else 0.16, -0.05, Vector2(0.42, 0.10), Vector2(-0.45, 0.10))
		RiderSim.State.GROUND:
			var fast: float = clampf((speed - 14.0) / 16.0, 0.0, 1.0)
			var slow: float = clampf((15.5 - speed) / 3.0, 0.0, 1.0)
			# Dhoti or skirt, everybody folds deeper when the sand flies.
			_set_goal(hip * (1.0 - 0.24 * fast) - 0.05 * sin(_clock * 2.3) * _long[8] * (1.0 - fast), lean + 0.42 * fast, -0.10 - 0.16 * fast,
				Vector2(0.40 - 0.24 * fast, 0.18 + 0.14 * fast), Vector2(-0.42, -0.10))
			_goal[HIP_X] = -0.04 - 0.14 * fast
			# Weight goes with the slope: back into it downhill, forward uphill.
			_goal[LEAN] -= 0.45 * turn
			_goal[HIP_X] -= 0.16 * turn
			# Valleys press her down, crests let her rise, and she folds before a lip.
			_goal[HIP_Y] = clampf(float(_goal[HIP_Y]) - clampf(_slope * 1.1, -0.10, 0.22), 0.56 if kind == "turban" or kind == "shawl" else 0.46, 0.99)
			if slow > 0.0 and turn > 0.10 and _act == Act.NONE:
				_goal[HIP_Y] = lerpf(_goal[HIP_Y], hip * 0.62, slow)
				_goal[LEAN] = lerpf(_goal[LEAN], -0.38 - turn * 0.5, slow)
				_drag_hand(slow, turn)
			if kind == "turban":
				# Kabir always hears the drum.
				var beat: float = sin(_clock * 7.4)
				_goal[HEAD] += 0.10 * maxf(beat, 0.0)
				_goal[HIP_Y] -= 0.025 * maxf(beat, 0.0)
			if rider.stumble > 0.0 or _wobble > 0.0:
				var much: float = maxf(minf(rider.stumble, 1.0), _wobble)
				_goal[LEAN] += 0.55 * much * sin(_clock * 11.0)
				_goal[HIP_X] += 0.16 * much * sin(_clock * 11.0 + 1.0)
				_goal[NEAR_X] = 0.30 + 0.34 * cos(_clock * 13.0)
				_goal[NEAR_Y] = -0.20 + 0.40 * sin(_clock * 13.0)
				_goal[FAR_X] = -0.45
				_goal[FAR_Y] = -0.10 + 0.40 * sin(_clock * 13.0 + 2.0)
		RiderSim.State.AIR:
			_choose_air(rider, held, turn)
		RiderSim.State.ROPE:
			# On a rope: tall, arms wide, small corrections all the time.
			var sway: float = sin(_clock * 5.6) + 0.5 * sin(_clock * 9.1 + 1.0)
			_set_goal(hip * 0.90, 0.06 + 0.10 * sway, -0.06 * sway, Vector2(0.60, -0.06 - 0.20 * sway), Vector2(-0.62, -0.06 + 0.20 * sway))
		RiderSim.State.WALL:
			_set_goal(hip * 0.74, -0.20, 0.10, Vector2(0.30, 0.55), Vector2(-0.52, -0.38))
		RiderSim.State.GLIDE:
			# Hanging from the kite: legs trail, body long.
			var swing: float = 0.10 * sin(_clock * 2.6)
			_set_goal(0.98, 0.22 + swing * 0.5, -0.28, Vector2(0.16, -0.62), Vector2(-0.08, -0.64))
			_goal[HIP_X] = 0.10 - swing
			_goal[FOOT_BX] = -0.10
		RiderSim.State.CRASH:
			_set_goal(hip * 0.7, 0.5, 0.0, Vector2(0.4, -0.3), Vector2(-0.4, -0.3))


## In the air: stretch, then tuck in a flip or hang loose, then feel for the
## ground with feet and hands.
func _choose_air(rider: RiderSim, held: bool, turn: float) -> void:
	var hip: float = _long[5]
	var ground: float = 9.0
	if terrain != null and rider.vy > 1.0:
		ground = (terrain.y_at(rider.x + rider.vx * 0.25) - rider.y) / rider.vy
	if held and absf(rider.spin) > 2.5 and ground > 0.18:
		# A tight ball, one hand at the board.
		_set_goal(0.46, 0.86, 0.42, Vector2(0.34, 0.50), Vector2(0.05, 0.52))
		_goal[HIP_X] = -0.16
	elif ground < 0.45:
		var near: float = 1.0 - ground / 0.45
		_set_goal(lerpf(hip * 0.80, hip * 1.02, near), lerpf(0.10, 0.24, near) - turn * 0.6, 0.24, Vector2(0.56, -0.14 + 0.16 * sin(_clock * 15.0)), Vector2(-0.58, -0.20 + 0.16 * sin(_clock * 15.0 + 2.0)))
	elif _stretch > 0.0:
		_set_goal(1.0, 0.02, -0.22, Vector2(0.34, -0.52), Vector2(-0.30, -0.56))
	else:
		var hang: float = sin(_clock * 3.4)
		var up: float = clampf(-rider.vy / 14.0, -1.0, 1.0)
		_set_goal(hip * 0.78 + 0.03 * hang, 0.08 + 0.16 * up - turn * 0.35, -0.08 - 0.10 * up, Vector2(0.50, -0.26 - 0.08 * hang), Vector2(-0.52, -0.32 + 0.08 * hang))
		if kind == "bun":
			# Tara spreads her arms: the stars are nearer up here.
			_goal[NEAR_Y] -= 0.22
			_goal[HEAD] -= 0.16
		elif kind == "shawl":
			# Dadi stands on air as if waiting for a bus.
			_goal[NEAR_X] = 0.24
			_goal[NEAR_Y] = 0.36


## The near hand draws a line in the sand.
func _drag_hand(much: float, turn: float) -> void:
	var shoulder: Vector2 = _shoulder()
	var goal: Vector2 = Vector2(-0.52, -0.02) - shoulder
	goal.y += 0.02 * sin(_clock * 21.0)
	_goal[NEAR_X] = lerpf(_goal[NEAR_X], goal.x - turn * 0.1, much)
	_goal[NEAR_Y] = lerpf(_goal[NEAR_Y], goal.y, much)


func is_dragging() -> bool:
	return _pose[NEAR_Y] > 0.30 and _pose[NEAR_X] < -0.15 and _act == Act.NONE


## Small things she does when nothing else is going on.
func _gesture(dt: float, rider: RiderSim) -> void:
	_act_wait -= dt
	var calm: bool = (rider.state == RiderSim.State.GROUND and rider.speed < 27.0 or rider.state == RiderSim.State.SIT) and _wobble <= 0.0 and rider.stumble <= 0.0
	if _act != Act.NONE:
		_act_time += dt
		if _act_time > ACT_TIME[_act] or not calm:
			_act = Act.NONE
	elif calm and _act_wait < -1.5:
		var sitting: Array[Act] = [Act.SCRATCH, Act.STRETCH, Act.WIPE, Act.FIX]
		var riding: Array[Act] = [Act.WIPE, Act.FIX, Act.NOD if kind == "turban" else Act.FIX]
		var list: Array[Act] = sitting if rider.state == RiderSim.State.SIT else riding
		_begin(list[_rng.randi() % list.size()])
	if _act == Act.NONE:
		return
	var t: float = _act_time / ACT_TIME[_act]
	var much: float = smoothstep(0.0, 0.18, t) * (1.0 - smoothstep(0.82, 1.0, t))
	var near: Vector2 = Vector2(_goal[NEAR_X], _goal[NEAR_Y])
	var goal: Vector2 = near
	match _act:
		Act.LOOK_BACK:
			_goal[HEAD] -= 0.10 * much
			_goal[LEAN] += 0.12 * much
			goal = Vector2(0.46, 0.10)
		Act.WIPE:
			# Two wipes over the forehead and a flick of the hand.
			goal = Vector2(0.22 + 0.10 * sin(_act_time * 13.0), -0.26) if t < 0.62 else Vector2(0.62, 0.10)
			_goal[HEAD] += 0.10 * much
		Act.WAVE:
			goal = Vector2(0.30 + 0.16 * sin(_act_time * 12.0), -0.60)
			_goal[HEAD] -= 0.08 * much
		Act.FIX:
			goal = Vector2(0.04, -0.34 + 0.05 * sin(_act_time * 15.0)) if kind != "bun" else Vector2(0.27, -0.24)
			_goal[HEAD] += 0.14 * much
		Act.POINT:
			var d: Vector2 = (look_at - position).rotated(-rotation) if look_at.x < 1.0e5 else Vector2(1, -0.4)
			goal = d.normalized() * 0.66
		Act.STRETCH:
			goal = Vector2(0.10, -0.68)
			_goal[FAR_X] = lerpf(_goal[FAR_X], -0.12, much)
			_goal[FAR_Y] = lerpf(_goal[FAR_Y], -0.68, much)
			_goal[LEAN] -= 0.22 * much
			_goal[HEAD] -= 0.18 * much
		Act.SCRATCH:
			goal = Vector2(-0.02 + 0.035 * sin(_act_time * 22.0), -0.46 + 0.03 * cos(_act_time * 22.0))
			_goal[HEAD] += 0.16 * much
		Act.NOD:
			_goal[HEAD] += 0.22 * maxf(sin(_act_time * 7.4 * 2.0), 0.0) * much
			goal = Vector2(0.34, 0.16 + 0.12 * sin(_act_time * 14.8))
	near = near.lerp(goal, much)
	_goal[NEAR_X] = near.x
	_goal[NEAR_Y] = near.y


## Moves the figure. at and angle are already smoothed between steps.
func update(dt: float, rider: RiderSim, at: Vector2, angle: float, held: bool) -> void:
	_clock += dt
	_mood_left -= dt
	_stretch -= dt
	_wobble = move_toward(_wobble, 0.0, dt * 1.1)
	if fall != null and rider.state == RiderSim.State.CRASH:
		if not fall.active:
			fall.begin(self, rider, at)
		fall.update(dt, rider, at)
		_blend = 1.0
		return
	if fall != null and fall.active:
		for k: int in FallBody.JOINTS:
			_from[k] = joints[k]
		fall.end()
		_stand()
	_blend = move_toward(_blend, 0.0, dt * 2.6)
	var turn: float = angle
	if rider.state == RiderSim.State.WALL:
		turn -= 0.10
	# How the slope bends just ahead: plus in a valley, minus over a crest.
	var bend: float = 0.0
	if terrain != null and rider.state == RiderSim.State.GROUND:
		bend = terrain.slope_at(rider.x - 2.0) - terrain.slope_at(rider.x + 2.5)
		if terrain.slope_at(rider.x + rider.vx * 0.28) - terrain.slope_at(rider.x + rider.vx * 0.12) > 0.25:
			bend = 0.25
	_slope = lerpf(_slope, bend, 1.0 - exp(-14.0 * dt))
	_vertical = rider.vy
	_choose(rider, held, wrapf(turn, -PI, PI))
	_gesture(dt, rider)
	if rider.state == RiderSim.State.PUSH and rider.state_time < 0.9:
		# One push with the back foot before standing on the board.
		var t: float = clampf((rider.state_time - 0.30) / 0.55, 0.0, 1.0)
		var lift: float = sin(t * PI)
		_goal[FOOT_BX] = -0.62 * sin(t * PI)
		_goal[FOOT_BY] = 0.10 * lift - 0.16 * sin(t * TAU) * lift
		_goal[HIP_Y] -= 0.10 * lift
	_reach_for_kite(at, turn, rider)
	_late_time += dt
	if _late_time > 0.05 and _late_chest > 0.0:
		_speed[LEAN] += _late_chest
		_speed[NEAR_Y] += _late_chest * 1.4
		_speed[FAR_Y] += _late_chest * 0.8
		_late_chest = 0.0
	if _late_time > 0.11 and _late_head > 0.0:
		_speed[HEAD] += _late_head
		_late_head = 0.0
	var left: float = minf(dt, 0.05)
	while left > 0.0:
		var h: float = minf(left, 1.0 / 90.0)
		left -= h
		for k: int in COUNT:
			_speed[k] += ((_goal[k] - _pose[k]) * STIFF[k] - _speed[k] * DAMP[k]) * h
			_pose[k] += _speed[k] * h
	position = at
	if terrain != null and rider.state == RiderSim.State.GROUND and not rider.on_water:
		# The board lies on the sand with both ends, also in a valley.
		var reach: float = 1.15 * figure_size
		var left_y: float = terrain.y_at(at.x - reach)
		var right_y: float = terrain.y_at(at.x + reach)
		if absf(left_y - at.y) < 2.5 and absf(right_y - at.y) < 2.5:
			turn = lerp_angle(turn, atan2(right_y - left_y, reach * 2.0), 0.8)
			var across: Vector2 = Vector2.from_angle(turn) * reach
			var deep: float = maxf(at.y + across.y - right_y, at.y - across.y - left_y)
			position.y -= maxf(deep - 0.015, 0.0)
	rotation = turn
	_place(dt, rider, turn)


## The kite pulls at her far arm, and shoulder and board answer.
func _reach_for_kite(at: Vector2, turn: float, rider: RiderSim) -> void:
	if kite.x > 1.0e5 or rider.state == RiderSim.State.GLIDE:
		return
	var d: Vector2 = (kite - at - Vector2(0, -1.7).rotated(turn)).rotated(-turn)
	var tug: float = 0.03 * sin(_clock * 6.1) + 0.04 * maxf(sin(_clock * 1.7), 0.0)
	var way: Vector2 = d.normalized() * ((_long[3] + _long[4]) * 0.86 + tug)
	var much: float = 1.0
	if rider.state == RiderSim.State.AIR and absf(rider.spin) > 2.5 or rider.stumble > 0.0:
		much = 0.35
	elif rider.state == RiderSim.State.SIT:
		way = d.normalized() * 0.52 + Vector2(0, 0.10)
	_goal[FAR_X] = lerpf(_goal[FAR_X], way.x, much)
	_goal[FAR_Y] = lerpf(_goal[FAR_Y], way.y, much)
	_goal[LEAN] += way.x * 0.10 * much - tug


func _hip() -> Vector2:
	var legs: float = _long[0] + _long[1]
	return Vector2(_pose[HIP_X], -ANKLE - clampf(_pose[HIP_Y], 0.10, 0.985) * legs)


func _shoulder() -> Vector2:
	return _hip() + Vector2(0.0, -_long[2] * 0.90).rotated(_pose[LEAN])


## From springs to joints. All of this is in her own frame on the board.
func _place(dt: float, rider: RiderSim, turn: float) -> void:
	var breath: float = 0.010 * sin(_clock * 2.2)
	var hip: Vector2 = _hip()
	var stance: float = _long[7]
	var foot_b: Vector2 = Vector2(-stance + _pose[FOOT_BX], -ANKLE + _pose[FOOT_BY])
	var foot_f: Vector2 = Vector2(stance * 0.95 + _pose[FOOT_FX], -ANKLE + _pose[FOOT_FY])
	var lean: float = _pose[LEAN]
	var neck: Vector2 = hip + Vector2(0.01, -_long[2] - breath).rotated(lean)
	var shoulder: Vector2 = hip + Vector2(0.0, -_long[2] * 0.90 - breath).rotated(lean)
	var near: Vector2 = shoulder + Vector2(0.015, 0.01)
	var far: Vector2 = shoulder + Vector2(0.05, 0.0)
	var j: PackedVector2Array = joints
	j[FallBody.Joint.HIP] = hip
	j[FallBody.Joint.NECK] = neck
	j[FallBody.Joint.HEAD] = neck + Vector2(0.03, -0.27).rotated(lean * 0.35 + _pose[HEAD])
	j[FallBody.Joint.FOOT_B] = foot_b
	j[FallBody.Joint.FOOT_F] = foot_f
	j[FallBody.Joint.KNEE_B] = Puppet.joint(hip, foot_b, _long[0], _long[1], -1.0)
	j[FallBody.Joint.KNEE_F] = Puppet.joint(hip, foot_f, _long[0], _long[1], -1.0)
	var arm: float = _long[3] + _long[4] - 0.01
	var hand_f: Vector2 = near + Vector2(_pose[NEAR_X], _pose[NEAR_Y]).limit_length(arm)
	var hand_b: Vector2 = far + Vector2(_pose[FAR_X], _pose[FAR_Y]).limit_length(arm)
	j[FallBody.Joint.HAND_F] = hand_f
	j[FallBody.Joint.HAND_B] = hand_b
	j[FallBody.Joint.ELBOW_F] = Puppet.joint(near, hand_f, _long[3], _long[4], 1.0 if hand_f.y > near.y - 0.2 else -1.0)
	j[FallBody.Joint.ELBOW_B] = Puppet.joint(far, hand_b, _long[3], _long[4], 1.0 if hand_b.x > far.x else -1.0)
	j[FallBody.Joint.TAIL] = Vector2(-1.0, 0.0)
	j[FallBody.Joint.NOSE] = Vector2(1.0, 0.0)
	for k: int in FallBody.JOINTS:
		j[k] = position + (j[k] * figure_size).rotated(turn)
	if _blend > 0.0 and _from[0].distance_squared_to(position) < 100.0:
		# Up again after a fall: from where she lay into the ride.
		var part: float = _blend * _blend
		for k: int in FallBody.JOINTS:
			j[k] = j[k].lerp(_from[k], part)
	show_joints(dt, Vector2(rider.vx, rider.vy), rider.speed)
	hand = joints[FallBody.Joint.HAND_B]
	if rider.state == RiderSim.State.GLIDE:
		hand = (joints[FallBody.Joint.HAND_B] + joints[FallBody.Joint.HAND_F]) * 0.5


## Draws the figure through the joints. Also used by falls: only this function
## knows about bones.
func show_joints(dt: float, wind_from: Vector2, speed: float) -> void:
	var j: PackedVector2Array = joints
	var back: float = -rotation
	var hip: Vector2 = _own(j[FallBody.Joint.HIP])
	var neck: Vector2 = _own(j[FallBody.Joint.NECK])
	var lean: float = (neck - hip).angle() + PI * 0.5
	var chest: Vector2 = neck - hip
	var shoulder: Vector2 = hip + chest * 0.90
	var tail: Vector2 = _own(j[FallBody.Joint.TAIL])
	var nose: Vector2 = _own(j[FallBody.Joint.NOSE])
	var deck: float = (nose - tail).angle()
	puppet.set_bone(Figure.Bone.BOARD, (tail + nose) * 0.5, deck)
	var thigh_b: float = _limb(Figure.Bone.THIGH_B, Figure.Bone.SHIN_B, hip + Vector2(0.03, 0), FallBody.Joint.KNEE_B, FallBody.Joint.FOOT_B)
	var thigh_f: float = _limb(Figure.Bone.THIGH_F, Figure.Bone.SHIN_F, hip + Vector2(-0.02, 0), FallBody.Joint.KNEE_F, FallBody.Joint.FOOT_F)
	_foot(Figure.Bone.FOOT_B, FallBody.Joint.KNEE_B, FallBody.Joint.FOOT_B, deck, tail, nose)
	_foot(Figure.Bone.FOOT_F, FallBody.Joint.KNEE_F, FallBody.Joint.FOOT_F, deck, tail, nose)
	puppet.set_bone(Figure.Bone.HIPS, hip, lean * 0.4)
	puppet.set_bone(Figure.Bone.CHEST, hip, lean)
	# Cloth over the legs follows the knees, and flutters with speed.
	var flutter: float = 0.07 * sin(_clock * 14.0) * clampf(speed / 24.0, 0.04, 1.0)
	var blow: float = clampf(speed * 0.012, 0.0, 0.34)
	var spread: float = 0.80 if kind == "shawl" else 0.62
	var down: float = lean + PI * 0.5
	var goal_b: float = down + angle_difference(down, thigh_b) * spread + blow + flutter
	var goal_f: float = down + angle_difference(down, thigh_f) * spread + blow * 0.5 + flutter * 0.7
	var ease: float = 1.0 - exp(-22.0 * dt)
	_panel_angle.x = lerp_angle(_panel_angle.x, goal_b, ease)
	_panel_angle.y = lerp_angle(_panel_angle.y, goal_f, ease)
	puppet.set_bone(Figure.Bone.PANEL_B, hip, _panel_angle.x)
	puppet.set_bone(Figure.Bone.PANEL_F, hip, _panel_angle.y)
	var head: Vector2 = _own(j[FallBody.Joint.HEAD])
	var nod: float = (head - neck).angle() + PI * 0.5 - 0.11
	puppet.set_bone(Figure.Bone.HEAD, neck, nod)
	var far: Vector2 = shoulder + Vector2(0.05, 0.0)
	var near: Vector2 = shoulder + Vector2(0.015, 0.01)
	_limb(Figure.Bone.UPPER_B, Figure.Bone.LOWER_B, far, FallBody.Joint.ELBOW_B, FallBody.Joint.HAND_B)
	_limb(Figure.Bone.UPPER_F, Figure.Bone.LOWER_F, near, FallBody.Joint.ELBOW_F, FallBody.Joint.HAND_F)
	_hand(Figure.Bone.HAND_B, Figure.Bone.LOWER_B, _own(j[FallBody.Joint.HAND_B]))
	_hand(Figure.Bone.HAND_F, Figure.Bone.LOWER_F, _own(j[FallBody.Joint.HAND_F]))
	_swing(dt, wind_from, speed, back, hip, neck, nod, lean)
	_face(dt, neck, nod)
	puppet.push()


func _own(p: Vector2) -> Vector2:
	return (p - position).rotated(-rotation) / figure_size


func _limb(upper: int, lower: int, root: Vector2, middle: int, end: int) -> float:
	var knee: Vector2 = _own(joints[middle])
	var foot: Vector2 = _own(joints[end])
	var angle: float = (knee - root).angle()
	puppet.set_bone(upper, root, angle)
	puppet.set_bone(lower, knee, (foot - knee).angle())
	return angle


func _hand(bone: int, lower: int, at: Vector2) -> void:
	puppet.set_bone(bone, at, puppet.bones[lower].z)


## A foot is flat on the board while it stands there, else it hangs from the shin.
func _foot(bone: int, knee: int, foot: int, deck: float, tail: Vector2, nose: Vector2) -> void:
	var at: Vector2 = _own(joints[foot])
	var shin: float = (at - _own(joints[knee])).angle() - PI * 0.5
	var along: Vector2 = (nose - tail).normalized()
	var height: float = absf((at - tail).cross(along))
	var on: float = 1.0 - smoothstep(0.03, 0.22, absf(height - ANKLE))
	puppet.set_bone(bone, at, lerp_angle(clampf(wrapf(shin, -PI, PI), -9.0, 9.0) + 0.25, deck, on))


## Braid, scarf, bag: chains that hang, trail in the wind and arrive late.
func _swing(dt: float, moving: Vector2, speed: float, back: float, hip: Vector2, neck: Vector2, nod: float, lean: float) -> void:
	var h: float = minf(dt, 0.033)
	var lively: float = clampf(speed / 20.0, 0.10, 1.0)
	var air: float = 0.25 + 0.75 * breeze
	lively = maxf(lively, 0.6 * breeze)
	var heavy: Vector2 = Vector2(-moving.x * (0.13 if kind == "braid" else 0.055) - 0.20 * air, 1.0 - moving.y * 0.07 - (0.035 * absf(moving.x) if kind == "braid" else 0.0))
	var light: Vector2 = Vector2(-moving.x * (0.085 if kind == "braid" else 0.16) - 0.60 * air, 0.85 - moving.y * 0.09)
	var rest: float = heavy.angle()
	for k: int in 4:
		var wave: float = 0.13 * sin(_clock * 9.0 - float(k) * 1.1) * lively
		_hair_speed[k] += (angle_difference(_hair_angle[k], rest + wave) * (130.0 - 24.0 * float(k)) - _hair_speed[k] * (9.5 - 1.0 * float(k))) * h
		_hair_angle[k] += _hair_speed[k] * h
	rest = light.angle()
	for k: int in 3:
		var wave: float = (0.16 + 0.10 * float(k)) * sin(_clock * 11.0 - float(k) * 1.5) * lively
		_cloth_speed[k] += (angle_difference(_cloth_angle[k], rest + wave) * (105.0 - 22.0 * float(k)) - _cloth_speed[k] * 7.0) * h
		_cloth_angle[k] += _cloth_speed[k] * h
	var root: Vector2 = neck + (Vector2(-0.155, -0.16) if kind == "braid" else Vector2(-0.235, -0.40)).rotated(nod)
	for k: int in 4:
		_hair_angle[k] = _lie(root, _hair_angle[k], LINK_HAIR if kind == "braid" else 0.22)
		puppet.set_bone(Figure.Bone.HAIR_A + k, root, _hair_angle[k] + back)
		root += Vector2.from_angle(_hair_angle[k] + back) * (LINK_HAIR if kind == "braid" else 0.22)
	root = neck + (Vector2(-0.10, 0.20) if kind == "braid" else Vector2(-0.10, 0.07) if kind == "bun" else Vector2(-0.12, 0.10)).rotated(lean)
	var link: float = LINK_CLOTH if kind == "braid" else 0.26 if kind == "bun" else 0.21
	for k: int in 3:
		var angle: float = _cloth_angle[k]
		if kind == "shawl":
			# A heavy shawl lies against her back.
			angle = _hair_angle[k] + 0.12
		angle = _lie(root, angle, link)
		_cloth_angle[k] = angle if kind != "shawl" else _cloth_angle[k]
		puppet.set_bone(Figure.Bone.CLOTH_A + k, root, angle + back)
		root += Vector2.from_angle(angle + back) * link
	# What she carries swings on its strap.
	var pull: float = clampf(lean * 0.35 - _speed[HIP_Y] * 0.05, -0.6, 0.6)
	_load_speed += ((pull - _load_angle) * 90.0 - _load_speed * 6.0) * h
	_load_angle += _load_speed * h
	var spine: Vector2 = (neck - hip)
	match kind:
		"braid":
			puppet.set_bone(Figure.Bone.LOAD, hip + Vector2(-0.215, -0.10).rotated(lean), lean * 0.4 + _load_angle)
		"turban":
			puppet.set_bone(Figure.Bone.LOAD, hip + spine * 0.58 + Vector2(-0.42, 0.0).rotated(lean), lean + 0.18 + _load_angle * 0.5)
		"bun":
			puppet.set_bone(Figure.Bone.LOAD, hip + spine * 0.66 + Vector2(-0.17, 0.0).rotated(lean), lean - 0.78 + _load_angle * 0.4)
		"shawl":
			puppet.set_bone(Figure.Bone.LOAD, hip + spine * 0.66 + Vector2(0.05, 0.0).rotated(lean), lean * 0.3 + _load_angle * 0.3)


## Cloth and hair lie on the sand instead of hanging through it.
func _lie(root: Vector2, angle: float, link: float) -> float:
	if terrain == null:
		return angle
	var at: Vector2 = position + (root * figure_size).rotated(rotation)
	var end: Vector2 = at + Vector2.from_angle(angle) * link * figure_size
	var deep: float = end.y + 0.07 - terrain.y_at(end.x)
	if deep <= 0.0:
		return angle
	var s: float = terrain.slope_at(end.x)
	var left: float = PI + atan(s)
	return lerp_angle(angle, left if cos(angle) < 0.35 else atan(s), clampf(deep * 6.0, 0.0, 1.0))


## Eyes shut, as long as this is called.
func doze() -> void:
	_blink_left = 0.2


## Eyes that blink and look, brows, and three mouths.
func _face(dt: float, neck: Vector2, nod: float) -> void:
	_blink -= dt
	if _blink < 0.0:
		_blink = _rng.randf_range(1.4, 4.2)
		_blink_left = 0.13
	_blink_left -= dt
	var mood: Mood = _mood if _mood_left > 0.0 else Mood.CALM
	var to: Vector2 = Vector2(1.0, 0.05)
	if look_at.x < 1.0e5:
		to = (look_at - joints[FallBody.Joint.HEAD]).rotated(-rotation - nod).normalized()
	if _act == Act.LOOK_BACK:
		to = Vector2(-1.0, 0.1)
	elif _act == Act.SCRATCH or _act == Act.WIPE:
		to = Vector2(0.2, 0.7)
	if fall != null and fall.active:
		to = fall.gaze
	var gaze: Vector2 = Vector2(to.x * 0.013, to.y * 0.014)
	_gaze = _gaze.lerp(gaze, 1.0 - exp(-16.0 * dt))
	var big: float = 1.0
	var eyes: int = Figure.Bone.EYES
	var mouth: int = Figure.Bone.SMILE
	var brow: Vector2 = Vector2.ZERO
	var wide: float = 1.0
	match mood:
		Mood.CALM:
			pass
		Mood.FOCUSED:
			brow = Vector2(0.012, 0.20)
			wide = 0.72
			big = 0.94
		Mood.DELIGHTED:
			eyes = Figure.Bone.HAPPY
			mouth = Figure.Bone.OPEN
			brow = Vector2(-0.040, -0.10)
			wide = 1.15
		Mood.SCARED:
			mouth = Figure.Bone.OPEN
			brow = Vector2(-0.034, -0.32)
			big = 1.20
			wide = 0.95 + 0.06 * sin(_clock * 31.0)
		Mood.DIZZY:
			eyes = Figure.Bone.SPIRAL
			mouth = Figure.Bone.GRIM
			brow = Vector2(-0.020, -0.24)
		Mood.PROUD:
			eyes = Figure.Bone.HAPPY
			brow = Vector2(-0.040, 0.05)
			wide = 1.28
		Mood.ANNOYED:
			mouth = Figure.Bone.GRIM
			brow = Vector2(0.020, 0.42)
			big = 0.88
	if _blink_left > 0.0 and eyes == Figure.Bone.EYES:
		eyes = Figure.Bone.SHUT
	_brow = _brow.lerp(brow, 1.0 - exp(-18.0 * dt))
	_mouth = lerpf(_mouth, wide, 1.0 - exp(-20.0 * dt))
	# Laughing eyes need no brows: from afar both together look like sunglasses.
	var brows: float = 0.0 if eyes == Figure.Bone.HAPPY else 1.0
	for k: int in [Figure.Bone.EYES, Figure.Bone.SHUT, Figure.Bone.HAPPY, Figure.Bone.SPIRAL] as Array[int]:
		_on_face(k, neck, nod, Vector2.ZERO, 0.0, (big if k == Figure.Bone.EYES else 1.0) if k == eyes else 0.0, Figure.EYE_N)
	_on_face(Figure.Bone.PUPILS, neck, nod, _gaze, 0.0, 1.0 if eyes == Figure.Bone.EYES else 0.0, Figure.EYE_N)
	_on_face(Figure.Bone.BROW_N, neck, nod, Figure.EYE_N + Vector2(-0.002, (-0.080 if kind != "bun" else -0.094) + _brow.x), _brow.y, brows, Vector2.ZERO)
	_on_face(Figure.Bone.BROW_F, neck, nod, Figure.EYE_F + Vector2(-0.004, (-0.076 if kind != "bun" else -0.090) + _brow.x), -_brow.y, brows, Vector2.ZERO)
	for k: int in [Figure.Bone.SMILE, Figure.Bone.OPEN, Figure.Bone.GRIM] as Array[int]:
		_on_face(k, neck, nod, Figure.MOUTH, 0.0, _mouth if k == mouth else 0.0, Vector2.ZERO)


## Puts a part of the face on the head. It grows around the point grow.
func _on_face(bone: int, neck: Vector2, nod: float, at: Vector2, turn: float, big: float, grow: Vector2) -> void:
	puppet.set_bone(bone, neck + (at + grow * (1.0 - big)).rotated(nod), nod + turn, big)
