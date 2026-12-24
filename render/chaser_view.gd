class_name ChaserView
extends Node2D
## The grumpy guard and his galloping camel, a second jointed figure.

const LEG: float = 0.86
const BODY: int = 0
const NECK: int = 1
const HEAD: int = 2
const LEGS: int = 3
const GUARD: int = 11
const ARM: int = 12
const TAIL: int = 13

var _puppet: Puppet = Puppet.new(true)
var _phase: float = 0.0
var _shown: float = 0.0


func _init() -> void:
	add_child(_puppet)
	_puppet.mesh = _draw_figure()
	visible = false


static func _draw_figure() -> ArrayMesh:
	var fur: Color = Color("#C48D58")
	var far: Color = Color("#8E6040")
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
	s.poly(PackedVector2Array([Vector2(-0.68, -0.72), Vector2(-0.18, -1.12), Vector2(0.32, -0.70), Vector2(0.34, 0.12), Vector2(-0.66, 0.12)]), Props.TEAL, Props.TEAL.darkened(0.2))
	s.limb(Vector2(-0.62, 0.05), Vector2(0.30, 0.05), 0.055, 0.055, Props.MARIGOLD)
	# The guard: round body, big moustache, bigger turban.
	s.tag = GUARD
	s.limb(Vector2(0.05, 0.05), Vector2(0.32, 0.42), 0.14, 0.10, Color("#F3E2C2"))
	s.ellipse(Vector2(0.0, -0.32), 0.34, 0.42, Color("#8E2440"), Color("#6E1B36"))
	s.stroke(PackedVector2Array([Vector2(-0.32, -0.12), Vector2(0.0, -0.06), Vector2(0.33, -0.12)]), 0.10, 0.10, Props.MARIGOLD)
	s.ellipse(Vector2(0.06, -0.86), 0.20, 0.21, Color("#96603C"))
	s.ellipse(Vector2(0.02, -1.08), 0.34, 0.20, Color("#F4A02C"), Color("#D9821E"), -0.12)
	s.ellipse(Vector2(-0.05, -1.22), 0.20, 0.13, Color("#FFB84A"))
	s.stroke(PackedVector2Array([Vector2(0.02, -0.80), Vector2(0.16, -0.80), Vector2(0.32, -0.74), Vector2(0.40, -0.86)]), 0.10, 0.03, Color("#2B1B26"))
	s.stroke(PackedVector2Array([Vector2(0.08, -0.95), Vector2(0.24, -0.90)]), 0.045, 0.04, Color("#2B1B26"))
	s.tag = ARM
	s.limb(Vector2.ZERO, Vector2(0.42, 0), 0.11, 0.08, Color("#A83250"))
	s.ellipse(Vector2(0.50, 0), 0.095, 0.095, Color("#96603C"), Color.TRANSPARENT, 0.0, 12)
	return s.build()


func update(dt: float, chaser: ChaserSim, alpha: float, terrain: Terrain) -> void:
	var active: bool = chaser.state == ChaserSim.State.CHASE or chaser.state == ChaserSim.State.LOST
	_shown = move_toward(_shown, 1.0 if active else 0.0, dt * 3.0)
	visible = active or _shown > 0.0
	if not visible:
		return
	var x: float = lerpf(chaser.prev_x, chaser.x, alpha)
	var run: float = clampf(chaser.speed / 18.0, 0.0, 1.0)
	_phase += dt * (3.0 + chaser.speed * 0.42) * run
	position = Vector2(x, terrain.y_at(x))
	rotation = atan(terrain.slope_at(x)) * 0.8
	var bob: float = 0.13 * run * sin(_phase * 2.0)
	var hips: float = -1.62 + bob
	var rock: float = 0.07 * run * cos(_phase)
	_puppet.set_bone(BODY, Vector2(0, hips), rock)
	_puppet.set_bone(TAIL, Vector2(-1.1, hips - 0.3), -0.5 * run + 0.2 * sin(_phase))
	var chest: Vector2 = Vector2(0.80, -0.22).rotated(rock) + Vector2(0, hips)
	var nod: float = 0.10 * run * sin(_phase + 0.8) + 0.16 * run
	_puppet.set_bone(NECK, chest, nod)
	_puppet.set_bone(HEAD, chest + Vector2(0.82, -1.08).rotated(nod), nod * 0.6 + 0.06 * sin(_phase * 1.5))
	for k: int in 4:
		var is_front: bool = k % 2 == 1
		var turn: float = _phase + (0.0 if is_front else PI * 0.9) + (0.5 if k < 2 else 0.0)
		var root: Vector2 = Vector2(0.66 if is_front else -0.80, 0.12).rotated(rock) + Vector2(0.10 if k < 2 else 0.0, hips)
		var foot: Vector2 = Vector2(root.x + 0.72 * run * cos(turn) - 0.05, -0.10 - maxf(sin(turn), 0.0) * 0.55 * run)
		var knee: Vector2 = Puppet.joint(root, foot, LEG, LEG, -1.0 if is_front else 1.0)
		_puppet.set_bone(LEGS + k * 2, root, (knee - root).angle())
		_puppet.set_bone(LEGS + k * 2 + 1, knee, (foot - knee).angle())
	var seat: Vector2 = Vector2(-0.12, -0.98).rotated(rock) + Vector2(0, hips - 0.5 * bob)
	_puppet.set_bone(GUARD, seat, rock * 0.5 + 0.12 * run)
	# He shakes his fist, faster when he has lost her.
	var shake: float = sin(_phase * 1.3 if run > 0.2 else float(Time.get_ticks_msec()) * 0.018)
	_puppet.set_bone(ARM, seat + Vector2(0.10, -0.52), -1.05 + 0.35 * shake)
	_puppet.set_fade(_shown)
	_puppet.push()
