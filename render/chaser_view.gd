class_name ChaserView
extends Node2D
## The grumpy guard and his galloping camel, his friend on a second one, and
## the lasso.

const LEG: float = 0.86
const BODY: int = 0
const NECK: int = 1
const HEAD: int = 2
const LEGS: int = 3
const GUARD: int = 11
const ARM: int = 12
const TAIL: int = 13

const LEAP_TIME: float = 0.55

var _puppets: Array[Puppet] = [Puppet.new(true), Puppet.new(true)]
var _phases: PackedFloat32Array = PackedFloat32Array([0.0, 1.7])
var _shown: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
var _lasso: Strand = Strand.new(Color("#F0D49A"), 0.085, 0.0)
var _duck: float = 0.0
var _leap: float = 1.0
var _was_ahead: bool = false
var _spin: float = 0.0
## After she is caught the camel walks up to her, sits down or bends to her.
var guest_x: float = 1.0e9
var guest_reach: float = 0.0
var guest_sits: float = 0.0
var _guest_at: float = 1.0e9
var _guest_was: float = 0.0
var _reach: float = 0.0


func _init() -> void:
	for i: int in 2:
		add_child(_puppets[i])
		_puppets[i].mesh = _draw_figure(i)
		_puppets[i].visible = false
	add_child(_lasso)
	_lasso.visible = false


func forget() -> void:
	_shown.fill(0.0)
	_leap = 1.0
	_was_ahead = false


func warm_up() -> void:
	_lasso.visible = true
	for p: Puppet in _puppets:
		p.visible = true


static func _draw_figure(who: int) -> ArrayMesh:
	var fur: Color = Color("#C48D58") if who == 0 else Color("#E0C49A")
	var far: Color = Color("#8E6040") if who == 0 else Color("#A98760")
	var coat: Color = Color("#8E2440") if who == 0 else Color("#2F5E3F")
	var wrap: Color = Color("#F4A02C") if who == 0 else Color("#E46F86")
	var blanket: Color = Props.TEAL if who == 0 else Props.INDIGO
	var s: Shape = Shape.new()
	for k: int in 4:
		var tone: Color = far if k < 2 else fur.darkened(0.07)
		s.tag = LEGS + k * 2
		s.limb(Vector2.ZERO, Vector2(LEG, 0), 0.17, 0.10, tone)
		s.tag = LEGS + k * 2 + 1
		s.limb(Vector2.ZERO, Vector2(LEG, 0), 0.10, 0.075, tone)
		s.ellipse(Vector2(LEG + 0.03, 0), 0.10, 0.13, far.darkened(0.2), Color.TRANSPARENT, 0.0, 10)
	s.tag = TAIL
	s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(-0.3, 0.25), Vector2(-0.42, 0.7)]), 0.09, 0.05, far)
	s.tag = NECK
	s.stroke(PackedVector2Array([Vector2(-0.1, 0.1), Vector2(0.35, 0.05), Vector2(0.68, -0.42), Vector2(0.80, -1.0)]), 0.58, 0.28, fur)
	s.tag = HEAD
	s.limb(Vector2(-0.05, -0.02), Vector2(0.50, 0.14), 0.215, 0.13, fur)
	s.limb(Vector2(-0.08, -0.18), Vector2(-0.16, -0.36), 0.06, 0.025, far)
	s.ellipse(Vector2(0.10, -0.06), 0.04, 0.045, Color("#2B1B26"), Color.TRANSPARENT, 0.0, 10)
	s.stroke(PackedVector2Array([Vector2(0.0, -0.17), Vector2(0.17, -0.12)]), 0.045, 0.045, far.darkened(0.3))
	s.stroke(PackedVector2Array([Vector2(0.30, 0.17), Vector2(0.42, 0.13), Vector2(0.55, 0.20)]), 0.03, 0.03, far.darkened(0.3))
	s.tag = BODY
	s.poly(PackedVector2Array([Vector2(-1.15, -0.05), Vector2(-1.10, -0.50), Vector2(-0.60, -0.72), Vector2(-0.18, -1.05), Vector2(0.15, -0.70),
		Vector2(0.75, -0.55), Vector2(1.05, -0.20), Vector2(0.92, 0.25), Vector2(0.25, 0.42), Vector2(-0.75, 0.36)]), fur, fur.darkened(0.16))
	s.poly(PackedVector2Array([Vector2(-0.68, -0.72), Vector2(-0.18, -1.12), Vector2(0.32, -0.70), Vector2(0.34, 0.12), Vector2(-0.66, 0.12)]), blanket, blanket.darkened(0.2))
	s.limb(Vector2(-0.62, 0.05), Vector2(0.30, 0.05), 0.055, 0.055, Props.MARIGOLD)
	# The guard: round body, big moustache, bigger turban.
	s.tag = GUARD
	s.limb(Vector2(0.05, 0.05), Vector2(0.32, 0.42), 0.14, 0.10, Color("#F3E2C2"))
	s.ellipse(Vector2(0.0, -0.32), 0.34, 0.42, coat, coat.darkened(0.22))
	s.stroke(PackedVector2Array([Vector2(-0.32, -0.12), Vector2(0.0, -0.06), Vector2(0.33, -0.12)]), 0.10, 0.10, Props.MARIGOLD)
	s.ellipse(Vector2(0.06, -0.86), 0.20, 0.21, Color("#96603C"))
	s.ellipse(Vector2(0.02, -1.08), 0.34, 0.20, wrap, wrap.darkened(0.12), -0.12)
	s.ellipse(Vector2(-0.05, -1.22), 0.20, 0.13, wrap.lightened(0.15))
	s.stroke(PackedVector2Array([Vector2(0.02, -0.80), Vector2(0.16, -0.80), Vector2(0.32, -0.74), Vector2(0.40, -0.86)]), 0.10, 0.03, Color("#2B1B26"))
	s.stroke(PackedVector2Array([Vector2(0.08, -0.95), Vector2(0.24, -0.90)]), 0.045, 0.04, Color("#2B1B26"))
	s.tag = ARM
	s.limb(Vector2.ZERO, Vector2(0.42, 0), 0.11, 0.08, coat.lightened(0.12))
	s.ellipse(Vector2(0.50, 0), 0.095, 0.095, Color("#96603C"), Color.TRANSPARENT, 0.0, 12)
	return s.build()


func update(dt: float, chaser: ChaserSim, alpha: float, terrain: Terrain, target: Vector2, flying: bool) -> void:
	if guest_x < 1.0e8:
		_visit(dt, terrain)
		return
	_guest_at = 1.0e9
	_reach = 0.0
	var active: bool = chaser.state == ChaserSim.State.CHASE or chaser.state == ChaserSim.State.LOST
	if chaser.ahead and not _was_ahead:
		# Out of nowhere: he comes sailing over the crest from behind.
		_leap = 0.0
		_shown[0] = 1.0
	_was_ahead = chaser.ahead
	_leap = minf(_leap + dt / LEAP_TIME, 1.0)
	var x: float = lerpf(chaser.prev_x, chaser.x, alpha)
	var close: bool = chaser.ahead and flying and absf(x - target.x) < 7.0
	_duck = move_toward(_duck, 1.0 if close else 0.0, dt * 6.0)
	var seat: Vector2 = _ride(0, dt, x, chaser.speed, active, terrain, _duck, 1.0 - _leap)
	_ride(1, dt, lerpf(chaser.second_prev_x, chaser.second_x, alpha), chaser.second_speed, active and chaser.has_second(), terrain, 0.0, 0.0)
	_throw(dt, chaser, seat, target)


func cast(shadows: Shadows) -> void:
	for i: int in 2:
		if _puppets[i].visible:
			shadows.standing(_puppets[i].position.x, 2.4, 2.8, Shadows.Look.BLOB)


func _visit(dt: float, terrain: Terrain) -> void:
	if _guest_at > 1.0e8:
		_guest_at = guest_x - 7.0
		_guest_was = guest_x
		_shown[0] = 1.0
	var before: float = _guest_at
	_guest_at = lerpf(_guest_at + (guest_x - _guest_was) * 0.8, guest_x, 1.0 - exp(-5.0 * dt))
	_guest_was = guest_x
	_reach = guest_reach
	_leap = 1.0
	_lasso.visible = false
	_ride(0, dt, _guest_at, (_guest_at - before) / maxf(dt, 0.001), true, terrain, guest_sits, 0.0)
	_ride(1, dt, _guest_at - 6.0, 0.0, false, terrain, 0.0, 0.0)


## Poses one camel with its rider. Returns the rider's raised hand.
func _ride(i: int, dt: float, x: float, speed: float, active: bool, terrain: Terrain, duck: float, leap: float) -> Vector2:
	var puppet: Puppet = _puppets[i]
	_shown[i] = move_toward(_shown[i], 1.0 if active else 0.0, dt * 3.0)
	puppet.visible = _shown[i] > 0.0
	if not puppet.visible:
		return Vector2.ZERO
	var run: float = clampf(speed / 18.0, 0.0, 1.0)
	_phases[i] += dt * (3.0 + speed * 0.42) * run
	var phase: float = _phases[i]
	puppet.position = Vector2(x - 5.0 * leap, terrain.y_at(x) - 9.0 * leap * (1.15 - leap))
	puppet.rotation = atan(terrain.slope_at(x)) * 0.8 - 0.5 * leap * (1.0 - leap) * 2.0
	var bob: float = 0.13 * run * sin(phase * 2.0)
	var hips: float = -1.62 + bob + 0.80 * duck + 0.30 * _reach
	var rock: float = 0.07 * run * cos(phase)
	puppet.set_bone(BODY, Vector2(0, hips), rock)
	puppet.set_bone(TAIL, Vector2(-1.1, hips - 0.3), -0.5 * run + 0.2 * sin(phase))
	var chest: Vector2 = Vector2(0.80, -0.22).rotated(rock) + Vector2(0, hips)
	var nod: float = 0.10 * run * sin(phase + 0.8) + 0.16 * run + 0.9 * duck * (1.0 - 0.8 * float(guest_x < 1.0e8)) + 1.02 * _reach
	puppet.set_bone(NECK, chest, nod)
	puppet.set_bone(HEAD, chest + Vector2(0.82, -1.08).rotated(nod), nod * 0.6 - 0.5 * _reach + 0.06 * sin(phase * 1.5))
	for k: int in 4:
		var is_front: bool = k % 2 == 1
		var turn: float = phase + (0.0 if is_front else PI * 0.9) + (0.5 if k < 2 else 0.0)
		var root: Vector2 = Vector2(0.66 if is_front else -0.80, 0.12).rotated(rock) + Vector2(0.10 if k < 2 else 0.0, hips)
		var foot: Vector2 = Vector2(root.x + 0.72 * run * cos(turn) - 0.05 + 0.25 * duck, -0.10 - maxf(sin(turn), 0.0) * 0.55 * run * (1.0 - duck))
		var knee: Vector2 = Puppet.joint(root, foot, LEG, LEG, -1.0 if is_front else 1.0)
		puppet.set_bone(LEGS + k * 2, root, (knee - root).angle())
		puppet.set_bone(LEGS + k * 2 + 1, knee, (foot - knee).angle())
	var seat: Vector2 = Vector2(-0.12, -0.98).rotated(rock) + Vector2(0, hips - 0.5 * bob)
	puppet.set_bone(GUARD, seat, rock * 0.5 + 0.12 * run + 0.75 * duck)
	# He shakes his fist, faster when he has lost her, and swings the lasso.
	var shake: float = sin(phase * 1.3 if run > 0.2 else float(Time.get_ticks_msec()) * 0.018)
	var arm: float = -1.05 + 0.35 * shake
	if i == 0 and _spin > 0.0:
		arm = -1.5 + 0.35 * sin(_spin * 16.0)
	var shoulder: Vector2 = seat + Vector2(0.10, -0.52)
	puppet.set_bone(ARM, shoulder, arm)
	puppet.set_fade(_shown[i])
	puppet.push()
	return puppet.position + (shoulder + Vector2.from_angle(arm) * 0.5).rotated(puppet.rotation)


## First the noose circles over his head, then it sails towards her.
func _throw(dt: float, chaser: ChaserSim, hand: Vector2, target: Vector2) -> void:
	var on: bool = chaser.lasso >= 0.0 and chaser.state == ChaserSim.State.CHASE
	_spin = _spin + dt if on else 0.0
	_lasso.visible = on
	if not on:
		return
	var fly: float = clampf((chaser.lasso - ChaserSim.SPIN_TIME) / ChaserSim.FLY_TIME, 0.0, 1.0)
	var ready: Vector2 = hand + Vector2(0.9 * cos(_spin * 13.0), -1.5)
	var middle: Vector2 = ready.lerp(target + Vector2(0, -1.0), fly) + Vector2(0, -3.0 * fly * (1.0 - fly))
	var size: Vector2 = Vector2(1.05, 0.34).lerp(Vector2(1.25, 0.62), fly)
	for i: int in 6:
		var t: float = float(i) / 6.0
		_lasso.points[i] = hand.lerp(middle + Vector2(-size.x, 0), t) + Vector2(0, (0.25 + 0.9 * fly) * 4.0 * t * (1.0 - t) * (1.0 - 1.4 * fly))
	for i: int in 10:
		var a: float = PI + TAU * float(i) / 9.0
		_lasso.points[6 + i] = middle + Vector2(cos(a) * size.x, sin(a) * size.y)
	_lasso.push()
