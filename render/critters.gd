class_name Critters
extends RefCounted
## Drawings of the small living things beside the track, for render/life.gd.
## Each is one mesh for a Puppet: the tag says which bone a part hangs on.
## Colours are a little dusty, so nobody takes them for something to jump over.

## Four legged animals: bones of one animal, several share a mesh.
enum Beast { BODY, LEG_A, LEG_B, LEG_C, LEG_D, HEAD, TAIL, SPAN }
## People: bones of one person.
enum Folk { BODY, LEG_B, LEG_F, ARM_B, ARM_F, HEAD, SPAN }

const INK: Color = Color("#2B1B26")
const SKIN: PackedColorArray = [Color("#A9693F"), Color("#8A5233"), Color("#B97C52")]


static func _eye(s: Shape, at: Vector2, r: float) -> void:
	s.ellipse(at, r, r * 1.1, INK, Color.TRANSPARENT, 0.0, 8)


static func goats() -> ArrayMesh:
	var s: Shape = Shape.new()
	var coats: PackedColorArray = [Color("#EADBC2"), Color("#8B5E45"), Color("#D3B08A")]
	for g: int in 3:
		var k: float = [1.0, 0.92, 0.62][g]
		var fur: Color = coats[g]
		var base: int = g * Beast.SPAN
		for leg: int in 4:
			s.tag = base + Beast.LEG_A + leg
			s.limb(Vector2.ZERO, Vector2(0, 0.40) * k, 0.065 * k, 0.045 * k, fur.darkened(0.28 if leg % 2 == 0 else 0.10))
			s.limb(Vector2(0, 0.40) * k, Vector2(0.03, 0.43) * k, 0.05 * k, 0.045 * k, INK.lightened(0.15))
		s.tag = base + Beast.TAIL
		s.poly(PackedVector2Array([Vector2(0.03, 0.06) * k, Vector2(-0.16, -0.10) * k, Vector2(-0.05, -0.16) * k]), fur)
		s.tag = base + Beast.BODY
		s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.46, -0.06) * k, Vector2(-0.40, -0.25) * k, Vector2(0.0, -0.24) * k, Vector2(0.40, -0.30) * k, Vector2(0.46, -0.02) * k, Vector2(0.2, 0.17) * k, Vector2(-0.3, 0.15) * k])), fur, fur.darkened(0.22))
		if g == 2:
			s.ellipse(Vector2(-0.14, -0.05) * k, 0.13 * k, 0.09 * k, Color("#F3E7D2"), Color.TRANSPARENT, 0.2, 12)
		s.tag = base + Beast.HEAD
		s.limb(Vector2(0, 0.04) * k, Vector2(0.14, -0.26) * k, 0.13 * k, 0.095 * k, fur)
		s.poly(Figure.smooth(PackedVector2Array([Vector2(0.05, -0.42) * k, Vector2(0.22, -0.40) * k, Vector2(0.42, -0.24) * k, Vector2(0.38, -0.16) * k, Vector2(0.10, -0.20) * k])), fur)
		s.stroke(PackedVector2Array([Vector2(0.10, -0.40) * k, Vector2(0.02, -0.54) * k, Vector2(-0.10, -0.60) * k]), 0.06 * k, 0.015 * k, Color("#6A4A3A"))
		s.poly(PackedVector2Array([Vector2(0.06, -0.37) * k, Vector2(-0.16, -0.30) * k, Vector2(-0.02, -0.25) * k]), fur.darkened(0.2))
		s.poly(PackedVector2Array([Vector2(0.34, -0.17) * k, Vector2(0.38, 0.0) * k, Vector2(0.29, -0.15) * k]), fur.lightened(0.2))
		_eye(s, Vector2(0.22, -0.32) * k, 0.028 * k)
	# A bell for the big one.
	s.tag = Beast.HEAD
	s.ellipse(Vector2(0.07, 0.03), 0.05, 0.06, Props.MARIGOLD, Color.TRANSPARENT, 0.0, 10)
	return s.build()


static func dog() -> ArrayMesh:
	var s: Shape = Shape.new()
	var fur: Color = Color("#C68A50")
	for leg: int in 4:
		s.tag = Beast.LEG_A + leg
		s.limb(Vector2.ZERO, Vector2(0.0, 0.34), 0.07, 0.045, fur.darkened(0.25 if leg % 2 == 0 else 0.05))
		s.limb(Vector2(0.0, 0.35), Vector2(0.05, 0.36), 0.045, 0.035, Color("#F1E2CB"))
	s.tag = Beast.TAIL
	s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(-0.18, -0.12), Vector2(-0.22, -0.32), Vector2(-0.10, -0.40)]), 0.09, 0.04, fur)
	s.tag = Beast.BODY
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.40, -0.02), Vector2(-0.36, -0.17), Vector2(0.0, -0.15), Vector2(0.34, -0.22), Vector2(0.40, 0.0), Vector2(0.24, 0.16), Vector2(-0.08, 0.07), Vector2(-0.32, 0.10)])), fur, fur.darkened(0.15))
	s.poly(PackedVector2Array([Vector2(0.38, -0.02), Vector2(0.24, 0.15), Vector2(0.14, 0.08)]), Color("#F1E2CB"))
	s.tag = Beast.HEAD
	s.limb(Vector2(0, 0.02), Vector2(0.10, -0.14), 0.12, 0.11, fur)
	s.ellipse(Vector2(0.14, -0.20), 0.16, 0.14, fur, Color.TRANSPARENT, 0.0, 16)
	s.limb(Vector2(0.24, -0.17), Vector2(0.37, -0.14), 0.075, 0.055, fur.lightened(0.12))
	s.ellipse(Vector2(0.42, -0.16), 0.035, 0.03, INK, Color.TRANSPARENT, 0.0, 10)
	s.poly(PackedVector2Array([Vector2(0.04, -0.28), Vector2(0.0, -0.46), Vector2(0.15, -0.33)]), fur.darkened(0.25))
	s.poly(PackedVector2Array([Vector2(0.24, -0.10), Vector2(0.36, -0.08), Vector2(0.32, 0.03)]), Color("#D9636B"))
	s.stroke(PackedVector2Array([Vector2(-0.04, -0.05), Vector2(0.05, 0.0), Vector2(0.14, -0.05)]), 0.05, 0.05, Props.CRIMSON)
	_eye(s, Vector2(0.20, -0.23), 0.026)
	return s.build()


static func cat() -> ArrayMesh:
	var s: Shape = Shape.new()
	var fur: Color = Color("#7A6A78")
	s.tag = Beast.TAIL
	s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(-0.18, 0.02), Vector2(-0.30, -0.10), Vector2(-0.26, -0.28)]), 0.075, 0.045, fur)
	s.tag = Beast.BODY
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.24, 0.0), Vector2(-0.22, -0.24), Vector2(-0.02, -0.44), Vector2(0.14, -0.42), Vector2(0.16, 0.0)])), fur, fur.darkened(0.2))
	s.limb(Vector2(0.10, -0.24), Vector2(0.13, -0.03), 0.05, 0.045, fur.lightened(0.10))
	for k: int in 3:
		s.stroke(PackedVector2Array([Vector2(-0.23, -0.10 - 0.08 * float(k)), Vector2(-0.12, -0.13 - 0.08 * float(k))]), 0.03, 0.01, fur.darkened(0.35))
	s.tag = Beast.HEAD
	s.ellipse(Vector2(0.03, -0.08), 0.15, 0.125, fur, Color.TRANSPARENT, 0.0, 16)
	for x: float in [-0.06, 0.12]:
		s.poly(PackedVector2Array([Vector2(x - 0.05, -0.15), Vector2(x - 0.01, -0.30), Vector2(x + 0.06, -0.16)]), fur.darkened(0.1))
	for x: float in [0.0, 0.10]:
		s.ellipse(Vector2(x, -0.09), 0.026, 0.030, Color("#F2D35E"), Color.TRANSPARENT, 0.0, 10)
		_eye(s, Vector2(x + 0.006, -0.09), 0.013)
	s.ellipse(Vector2(0.07, -0.04), 0.016, 0.012, Color("#D98A8A"), Color.TRANSPARENT, 0.0, 8)
	return s.build()


static func lizard() -> ArrayMesh:
	var s: Shape = Shape.new()
	var skin: Color = Color("#B99B5A")
	for leg: int in 4:
		s.tag = Beast.LEG_A + leg
		s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(0.06, 0.03), Vector2(0.04, 0.11)]), 0.04, 0.025, skin.darkened(0.2))
	s.tag = Beast.TAIL
	s.stroke(PackedVector2Array([Vector2(0.04, 0), Vector2(-0.2, 0.03), Vector2(-0.48, -0.04)]), 0.10, 0.015, skin)
	s.tag = Beast.BODY
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.24, 0.0), Vector2(-0.05, -0.09), Vector2(0.20, -0.06), Vector2(0.22, 0.03), Vector2(0.0, 0.06)])), skin, skin.darkened(0.15))
	for k: int in 4:
		s.ellipse(Vector2(-0.15 + 0.1 * float(k), -0.03), 0.025, 0.02, Color("#7D5F3B"), Color.TRANSPARENT, 0.0, 8)
	s.tag = Beast.HEAD
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.02, 0.04), Vector2(0.02, -0.08), Vector2(0.14, -0.08), Vector2(0.24, 0.0), Vector2(0.10, 0.05)])), skin.lightened(0.08))
	_eye(s, Vector2(0.12, -0.05), 0.02)
	return s.build()


## Bones: 0 body, 1 and 2 legs, 5 head, 6 the fan of feathers behind.
static func peacock() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.tag = Beast.TAIL
	for k: int in 11:
		var a: float = lerpf(-PI * 0.97, -PI * 0.10, float(k) / 10.0)
		var tip: Vector2 = Vector2.from_angle(a) * (1.22 + 0.08 * sin(float(k) * 2.6))
		s.stroke(PackedVector2Array([Vector2.ZERO, tip * 0.55, tip]), 0.06, 0.24, Color("#2F7F67") if k % 2 == 0 else Color("#3C9276"))
		s.ellipse(tip, 0.13, 0.13, Color("#D9A441"), Color.TRANSPARENT, 0.0, 14)
		s.ellipse(tip, 0.085, 0.085, Color("#2C9AA0"), Color.TRANSPARENT, 0.0, 12)
		s.ellipse(tip * 0.99, 0.042, 0.042, Color("#27306B"), Color.TRANSPARENT, 0.0, 10)
	for leg: int in 2:
		s.tag = Beast.LEG_A + leg
		s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(0.01, 0.34), Vector2(0.09, 0.36)]), 0.035, 0.02, Color("#8C6A4A"))
	s.tag = Beast.BODY
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.42, -0.02), Vector2(-0.2, -0.20), Vector2(0.16, -0.24), Vector2(0.26, -0.05), Vector2(0.05, 0.14), Vector2(-0.2, 0.10)])), Color("#2A5FA6"), Color("#1F3F7C"))
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.46, 0.0), Vector2(-0.18, -0.13), Vector2(0.05, -0.05), Vector2(-0.15, 0.07)])), Color("#B8925E"))
	s.tag = Beast.HEAD
	s.stroke(PackedVector2Array([Vector2(-0.02, 0.06), Vector2(0.08, -0.14), Vector2(0.04, -0.34), Vector2(0.10, -0.46)]), 0.17, 0.09, Color("#2A66B4"))
	s.ellipse(Vector2(0.12, -0.49), 0.075, 0.065, Color("#2A66B4"), Color.TRANSPARENT, 0.0, 12)
	s.poly(PackedVector2Array([Vector2(0.17, -0.52), Vector2(0.28, -0.47), Vector2(0.17, -0.46)]), Color("#E8D9B4"))
	for k: int in 3:
		var up: Vector2 = Vector2(0.10, -0.54) + Vector2(-0.10 + 0.06 * float(k), -0.15)
		s.stroke(PackedVector2Array([Vector2(0.10, -0.54), up]), 0.012, 0.012, Color("#2A5FA6"))
		s.ellipse(up, 0.024, 0.024, Color("#2C9AA0"), Color.TRANSPARENT, 0.0, 8)
	s.ellipse(Vector2(0.135, -0.50), 0.028, 0.02, Color("#F6EBD3"), Color.TRANSPARENT, 0.0, 8)
	_eye(s, Vector2(0.14, -0.50), 0.013)
	return s.build()


## Bones: 0 hen, 1 her head, 2 to 5 the chicks.
static func hens() -> ArrayMesh:
	var s: Shape = Shape.new()
	var red: Color = Color("#A9553A")
	s.stroke(PackedVector2Array([Vector2(0, -0.10), Vector2(0.0, 0.0), Vector2(0.07, 0.0)]), 0.03, 0.02, Color("#D9A441"))
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.36, -0.44), Vector2(-0.22, -0.30), Vector2(0.10, -0.36), Vector2(0.22, -0.24), Vector2(0.08, -0.07), Vector2(-0.16, -0.08), Vector2(-0.30, -0.22)])), red, red.darkened(0.3))
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.18, -0.26), Vector2(0.06, -0.27), Vector2(-0.06, -0.13)])), red.lightened(0.15))
	s.tag = 1
	s.limb(Vector2(0, 0.02), Vector2(0.06, -0.16), 0.09, 0.065, red)
	s.poly(PackedVector2Array([Vector2(0.10, -0.20), Vector2(0.20, -0.16), Vector2(0.11, -0.13)]), Color("#E7B24C"))
	s.poly(PackedVector2Array([Vector2(0.0, -0.21), Vector2(0.01, -0.30), Vector2(0.05, -0.25), Vector2(0.08, -0.31), Vector2(0.11, -0.21)]), Props.CRIMSON)
	_eye(s, Vector2(0.08, -0.18), 0.016)
	for k: int in 4:
		s.tag = 2 + k
		var down: Color = Color("#F0CB62") if k != 2 else Color("#C99455")
		s.limb(Vector2(0.0, -0.03), Vector2(0.0, 0.0), 0.012, 0.012, Color("#D9A441"))
		s.ellipse(Vector2(0, -0.09), 0.09, 0.07, down, down.darkened(0.15), 0.0, 14)
		s.ellipse(Vector2(0.07, -0.17), 0.055, 0.05, down, Color.TRANSPARENT, 0.0, 12)
		s.poly(PackedVector2Array([Vector2(0.115, -0.185), Vector2(0.16, -0.165), Vector2(0.115, -0.15)]), Color("#D9833F"))
		_eye(s, Vector2(0.085, -0.18), 0.011)
	return s.build()


## Three gerbils that stand in their holes. Bones 0 to 2, the sand is bone 3.
static func gerbils() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 3:
		var fur: Color = [Color("#C89A66"), Color("#B78452"), Color("#D6AE7C")][k]
		s.tag = k
		s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.11, 0.30), Vector2(-0.10, -0.08), Vector2(0.0, -0.20), Vector2(0.09, -0.08), Vector2(0.11, 0.30)])), fur, fur.darkened(0.15))
		s.ellipse(Vector2(0.02, 0.05), 0.055, 0.12, Color("#F0DFC2"), Color.TRANSPARENT, 0.0, 14)
		s.ellipse(Vector2(0.02, -0.24), 0.105, 0.09, fur, Color.TRANSPARENT, 0.1, 14)
		for x: float in [-0.05, 0.05]:
			s.ellipse(Vector2(x, -0.32), 0.035, 0.04, fur.darkened(0.25), Color.TRANSPARENT, 0.0, 10)
		s.ellipse(Vector2(0.115, -0.225), 0.02, 0.016, INK, Color.TRANSPARENT, 0.0, 8)
		_eye(s, Vector2(0.055, -0.26), 0.022)
		s.limb(Vector2(0.04, -0.04), Vector2(0.11, -0.01), 0.025, 0.02, fur.darkened(0.1))
	return s.build()


## Bones: 0 the ball, 1 the beetle behind it, 2 to 4 its legs.
static func beetle() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.ellipse(Vector2.ZERO, 0.19, 0.19, Color("#7A5038"), Color("#5B3A2C"), 0.0, 20)
	for k: int in 5:
		s.ellipse(Vector2.from_angle(float(k) * 1.4) * 0.11, 0.03, 0.02, Color("#946548"), Color.TRANSPARENT, float(k), 8)
	for k: int in 3:
		s.tag = 2 + k
		s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(0.05, 0.05), Vector2(0.03, 0.11)]), 0.025, 0.015, INK)
	s.tag = 1
	s.ellipse(Vector2.ZERO, 0.14, 0.085, Color("#31405A"), Color("#1D2436"), 0.0, 16)
	s.ellipse(Vector2(-0.14, 0.02), 0.055, 0.05, INK, Color.TRANSPARENT, 0.0, 10)
	s.stroke(PackedVector2Array([Vector2(-0.08, -0.05), Vector2(0.12, -0.03)]), 0.012, 0.012, Color("#6D86A8"))
	return s.build()


## Six butterflies: a wing on each of two bones.
static func butterflies() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 6:
		var wing: Color = [Props.MARIGOLD, Color("#F6EBD3"), Color("#7FB4D6"), Props.PINK, Color("#F2D35E"), Color("#E88B4A")][k]
		for side: int in 2:
			s.tag = k * 2 + side
			s.poly(Figure.smooth(PackedVector2Array([Vector2(0, 0), Vector2(0.03, -0.17), Vector2(0.17, -0.20), Vector2(0.15, -0.05), Vector2(0.13, 0.06), Vector2(0.04, 0.05)])), wing if side == 1 else wing.darkened(0.2))
			s.ellipse(Vector2(0.11, -0.13), 0.022, 0.022, wing.darkened(0.45), Color.TRANSPARENT, 0.0, 8)
		s.limb(Vector2(-0.02, 0.05), Vector2(0.01, -0.07), 0.014, 0.014, INK)
	return s.build()


static func fireflies() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 14:
		s.tag = k
		s.glow(Vector2.ZERO, 0.42, Color(1.0, 0.86, 0.38, 0.75), 14)
		s.ellipse(Vector2.ZERO, 0.035, 0.035, Color("#FFF7C9"), Color.TRANSPARENT, 0.0, 8)
	return s.build()


static func tumbleweed() -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 12
	for k: int in 26:
		var a: float = rng.randf() * TAU
		var r: float = rng.randf_range(0.26, 0.44)
		var twist: float = rng.randf_range(0.7, 1.5)
		s.stroke(PackedVector2Array([Vector2.from_angle(a) * r, Vector2.from_angle(a + twist * 0.4) * r * 0.72, Vector2.from_angle(a + twist * 0.8) * r * 0.80, Vector2.from_angle(a + twist) * r]), 0.026, 0.012, Color("#A9825A").lerp(Color("#76573F"), rng.randf()))
	return s.build()


## An eagle high up, bones: 0 body, 1 and 2 wings.
static func eagle() -> ArrayMesh:
	var s: Shape = Shape.new()
	var dark: Color = Color("#6A4636")
	for side: int in 2:
		s.tag = 1 + side
		s.poly(PackedVector2Array([Vector2(0.10, 0.03), Vector2(0.06, -0.16), Vector2(0.10, -0.60), Vector2(0.02, -1.16), Vector2(-0.07, -1.10), Vector2(-0.10, -1.18), Vector2(-0.18, -1.05), Vector2(-0.22, -1.08), Vector2(-0.24, -0.5), Vector2(-0.18, 0.03)]), dark.lightened(0.05 + 0.10 * float(side)), dark)
	s.tag = 0
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.34, -0.02), Vector2(0.0, -0.11), Vector2(0.28, -0.06), Vector2(0.28, 0.05), Vector2(0.0, 0.10)])), dark)
	s.poly(PackedVector2Array([Vector2(-0.28, 0.0), Vector2(-0.62, -0.14), Vector2(-0.66, 0.0), Vector2(-0.60, 0.13)]), dark.lightened(0.12))
	s.ellipse(Vector2(0.30, -0.02), 0.09, 0.075, Color("#EADBC2"), Color.TRANSPARENT, 0.0, 12)
	s.poly(PackedVector2Array([Vector2(0.36, -0.05), Vector2(0.46, 0.02), Vector2(0.36, 0.03)]), Props.MARIGOLD)
	return s.build()


static func _person(s: Shape, base: int, k: float, skin: Color, cloth: Color, wrap: Color, girl: bool) -> void:
	for side: int in 2:
		s.tag = base + Folk.LEG_B + side
		s.limb(Vector2.ZERO, Vector2(0, 0.44) * k, 0.085 * k, 0.055 * k, cloth.darkened(0.45) if not girl else skin.darkened(0.15 - 0.1 * float(side)))
		s.limb(Vector2(0.0, 0.46) * k, Vector2(0.08, 0.47) * k, 0.045 * k, 0.04 * k, skin.darkened(0.2))
	s.tag = base + Folk.ARM_B
	s.limb(Vector2.ZERO, Vector2(0, 0.40) * k, 0.06 * k, 0.045 * k, skin.darkened(0.2))
	s.tag = base + Folk.BODY
	var hem: float = 0.30 if girl else 0.19
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.13, -0.50) * k, Vector2(0.12, -0.50) * k, Vector2(0.17, -0.1) * k, Vector2(hem, 0.16) * k, Vector2(-hem, 0.16) * k, Vector2(-0.16, -0.1) * k])), cloth, cloth.darkened(0.2))
	s.stroke(PackedVector2Array([Vector2(-hem * 0.92, 0.12) * k, Vector2(0, 0.14) * k, Vector2(hem * 0.92, 0.12) * k]), 0.04 * k, 0.04 * k, wrap)
	s.tag = base + Folk.HEAD
	s.limb(Vector2(0, 0.05) * k, Vector2(0.01, -0.08) * k, 0.05 * k, 0.05 * k, skin.darkened(0.1))
	if girl:
		s.stroke(PackedVector2Array([Vector2(-0.10, -0.20) * k, Vector2(-0.24, -0.10) * k, Vector2(-0.28, 0.10) * k]), 0.10 * k, 0.04 * k, INK)
	s.ellipse(Vector2(0.02, -0.19) * k, 0.145 * k, 0.16 * k, skin, Color.TRANSPARENT, 0.0, 18)
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.15, -0.14) * k, Vector2(-0.14, -0.34) * k, Vector2(0.06, -0.38) * k, Vector2(0.15, -0.27) * k, Vector2(0.0, -0.26) * k, Vector2(-0.06, -0.15) * k])), INK if girl else wrap)
	for x: float in [0.045, 0.125]:
		_eye(s, Vector2(x, -0.20) * k, 0.018 * k)
	s.stroke(PackedVector2Array([Vector2(0.045, -0.125) * k, Vector2(0.09, -0.105) * k, Vector2(0.13, -0.13) * k]), 0.018 * k, 0.018 * k, Color("#6B2430"))
	s.tag = base + Folk.ARM_F
	s.limb(Vector2.ZERO, Vector2(0, 0.20) * k, 0.07 * k, 0.06 * k, cloth.lightened(0.06))
	s.limb(Vector2(0, 0.20) * k, Vector2(0, 0.40) * k, 0.048 * k, 0.045 * k, skin)


static func children() -> ArrayMesh:
	var s: Shape = Shape.new()
	_person(s, 0, 0.92, SKIN[0], Props.CRIMSON, Props.MARIGOLD, true)
	_person(s, Folk.SPAN, 0.80, SKIN[1], Color("#E8D7B0"), Props.TEAL, false)
	_person(s, Folk.SPAN * 2, 0.68, SKIN[2], Props.INDIGO, Props.PINK, true)
	return s.build()


## A woman who carries three water pots on her head. The pots are bone 6.
static func water_carrier() -> ArrayMesh:
	var s: Shape = Shape.new()
	_person(s, 0, 1.38, SKIN[0], Color("#C2527A"), Props.MARIGOLD, true)
	s.tag = Folk.HEAD
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.26, 0.20), Vector2(-0.24, -0.40), Vector2(0.02, -0.55), Vector2(0.18, -0.42), Vector2(-0.04, -0.34), Vector2(-0.10, 0.02), Vector2(-0.12, 0.34)])), Color("#F0C05A"), Color("#D9983F"))
	s.tag = Folk.SPAN
	for k: int in 3:
		var r: float = 0.27 - 0.055 * float(k)
		var y: float = -0.18 - 0.36 * float(k) + 0.03 * float(k * k)
		s.ellipse(Vector2(0, y), r, r * 0.78, Color("#B06A45").lightened(0.06 * float(k)), Color("#7D4433"), 0.0, 22)
		s.limb(Vector2(-r * 0.45, y - r * 0.78), Vector2(r * 0.45, y - r * 0.78), 0.035, 0.035, Color("#C98360"))
		s.stroke(PackedVector2Array([Vector2(-r * 0.9, y), Vector2(0, y + 0.05), Vector2(r * 0.9, y)]), 0.025, 0.025, Color("#EADBC2"))
	return s.build()


## An old man on a low stool with his tea, a small fire and a kettle beside him.
static func tea_man() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.tag = 7
	s.poly(PackedVector2Array([Vector2(0.55, 0.0), Vector2(0.62, -0.26), Vector2(1.02, -0.26), Vector2(1.10, 0.0)]), Color("#8A5A44"), Color("#5E3A30"))
	s.poly(Figure.smooth(PackedVector2Array([Vector2(0.66, -0.28), Vector2(0.64, -0.46), Vector2(0.82, -0.56), Vector2(1.0, -0.46), Vector2(0.98, -0.28)])), Color("#7E8794"), Color("#515866"))
	s.stroke(PackedVector2Array([Vector2(0.98, -0.40), Vector2(1.10, -0.46), Vector2(1.14, -0.54)]), 0.05, 0.03, Color("#6A7280"))
	s.rect(-0.34, -0.30, 0.56, 0.10, Props.WOOD)
	s.limb(Vector2(-0.28, -0.24), Vector2(-0.30, 0.02), 0.03, 0.03, Props.WOOD)
	s.limb(Vector2(0.16, -0.24), Vector2(0.18, 0.02), 0.03, 0.03, Props.WOOD)
	var white: Color = Color("#EFE4CC")
	s.tag = Folk.BODY
	s.stroke(PackedVector2Array([Vector2(-0.08, -0.36), Vector2(0.34, -0.40), Vector2(0.40, -0.06)]), 0.20, 0.13, white.darkened(0.12))
	s.limb(Vector2(0.40, -0.04), Vector2(0.52, -0.03), 0.045, 0.04, SKIN[1])
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.24, -0.30), Vector2(-0.24, -0.80), Vector2(-0.10, -0.98), Vector2(0.10, -0.95), Vector2(0.16, -0.70), Vector2(0.14, -0.30)])), white, white.darkened(0.2))
	s.poly(PackedVector2Array([Vector2(-0.18, -0.92), Vector2(-0.02, -0.95), Vector2(0.10, -0.40), Vector2(-0.06, -0.40)]), Props.TEAL.darkened(0.1))
	s.tag = Folk.HEAD
	s.ellipse(Vector2(0.05, -0.16), 0.15, 0.17, SKIN[1], Color.TRANSPARENT, 0.0, 18)
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.06, -0.10), Vector2(0.10, -0.08), Vector2(0.21, -0.12), Vector2(0.17, 0.08), Vector2(0.04, 0.08)])), Color("#F4EFE6"))
	s.ellipse(Vector2(0.01, -0.33), 0.23, 0.13, Color("#D2553F"), Color("#A83C32"), -0.12, 20)
	s.ellipse(Vector2(-0.10, -0.40), 0.12, 0.09, Color("#E06A4A"), Color.TRANSPARENT, 0.2, 14)
	for x: float in [0.09, 0.165]:
		_eye(s, Vector2(x, -0.18), 0.017)
	s.tag = Folk.ARM_F
	s.limb(Vector2.ZERO, Vector2(0.0, 0.24), 0.075, 0.06, white)
	s.limb(Vector2(0.0, 0.24), Vector2(0.0, 0.42), 0.045, 0.04, SKIN[1])
	s.poly(PackedVector2Array([Vector2(-0.07, 0.38), Vector2(0.05, 0.38), Vector2(0.04, 0.52), Vector2(-0.05, 0.52)]), Color("#D98B4E"))
	return s.build()


## A line of washing between two posts. Bone 0 stands, 1 to 6 are the pieces.
static func washing() -> ArrayMesh:
	var s: Shape = Shape.new()
	for x: float in [-2.7, 2.7]:
		s.limb(Vector2(x, 1.7), Vector2(x, -2.5), 0.06, 0.045, Props.WOOD)
	s.stroke(PackedVector2Array([Vector2(-2.7, -2.42), Vector2(-1.35, -2.27), Vector2(0, -2.22), Vector2(1.35, -2.27), Vector2(2.7, -2.42)]), 0.03, 0.03, Color("#E9D9B8"))
	for k: int in 6:
		s.tag = 1 + k
		var cloth: Color = Props.CLOTHS[(k * 5 + 1) % 6].lerp(Color("#C9A98A"), 0.18)
		if k % 3 == 0:
			s.rect(-0.38, 0.0, 0.76, 1.15, cloth, cloth.darkened(0.15))
			s.rect(-0.38, 0.92, 0.76, 0.09, cloth.lightened(0.35))
		elif k % 3 == 1:
			s.poly(PackedVector2Array([Vector2(-0.18, 0), Vector2(0.18, 0), Vector2(0.44, 0.20), Vector2(0.34, 0.36), Vector2(0.22, 0.28), Vector2(0.24, 0.80), Vector2(-0.24, 0.80), Vector2(-0.22, 0.28), Vector2(-0.34, 0.36), Vector2(-0.44, 0.20)]), cloth, cloth.darkened(0.15))
		else:
			s.poly(PackedVector2Array([Vector2(-0.14, 0), Vector2(0.14, 0), Vector2(0.36, 0.86), Vector2(-0.36, 0.86)]), cloth, cloth.darkened(0.15))
	return s.build()


## A white heron at the water. Bones: 0 body, 1 and 2 legs, 5 neck, 6 wing.
static func heron() -> ArrayMesh:
	var s: Shape = Shape.new()
	var white: Color = Color("#F3EDE0")
	for leg: int in 2:
		s.tag = Beast.LEG_A + leg
		s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(0.02, 0.30), Vector2(-0.01, 0.62), Vector2(0.08, 0.63)]), 0.03, 0.022, Color("#5E564E"))
	s.tag = Beast.BODY
	s.poly(Figure.smooth(PackedVector2Array([Vector2(-0.48, 0.06), Vector2(-0.18, -0.16), Vector2(0.18, -0.18), Vector2(0.24, 0.0), Vector2(0.0, 0.14)])), white, white.darkened(0.14))
	s.tag = Beast.HEAD
	s.stroke(PackedVector2Array([Vector2(-0.02, 0.04), Vector2(0.14, -0.12), Vector2(0.02, -0.36), Vector2(0.12, -0.56)]), 0.13, 0.07, white)
	s.ellipse(Vector2(0.15, -0.58), 0.075, 0.055, white, Color.TRANSPARENT, 0.0, 12)
	s.poly(PackedVector2Array([Vector2(0.20, -0.61), Vector2(0.48, -0.55), Vector2(0.20, -0.55)]), Color("#E0A03C"))
	_eye(s, Vector2(0.17, -0.59), 0.014)
	s.tag = Beast.TAIL
	s.poly(Figure.smooth(PackedVector2Array([Vector2(0.12, 0.02), Vector2(0.10, -0.22), Vector2(-0.06, -0.86), Vector2(-0.22, -0.74), Vector2(-0.34, -0.30), Vector2(-0.24, 0.03)])), white.darkened(0.04), white.darkened(0.2))
	return s.build()
