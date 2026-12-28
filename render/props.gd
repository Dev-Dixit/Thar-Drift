class_name Props
extends RefCounted
## Every still object in the world, drawn once at start with Shape. Sizes are
## metres, the origin is on the ground, y is up when negative.

const STONE: Color = Color("#D29766")
const STONE_LIGHT: Color = Color("#E8BC8A")
const STONE_SHADE: Color = Color("#AD6B45")
const STONE_DARK: Color = Color("#6E3D30")
const MARIGOLD: Color = Color("#F4A02C")
const CRIMSON: Color = Color("#C63D4C")
const TEAL: Color = Color("#1F7C7B")
const CREAM: Color = Color("#FCEBCB")
const INDIGO: Color = Color("#3B4680")
const PINK: Color = Color("#E46F86")
const WOOD: Color = Color("#6E4636")
const LEAF: Color = Color("#66834B")
const LEAF_LIGHT: Color = Color("#86A05B")
const CLOTHS: PackedColorArray = [MARIGOLD, CRIMSON, TEAL, CREAM, INDIGO, PINK]


## A thin light edge, so that a danger stands out from any crowd or wall.
static func _rim(s: Shape, points: PackedVector2Array) -> void:
	var middle: Vector2 = Vector2.ZERO
	for p: Vector2 in points:
		middle += p / float(points.size())
	var edge: PackedVector2Array = PackedVector2Array()
	for p: Vector2 in points:
		edge.append(p + (p - middle).normalized() * 0.085)
	s.tag = Shape.TAG_EDGE
	s.poly(edge, Color("#FFF1D6"))
	s.tag = 0


static func rock(variant: int) -> ArrayMesh:
	# Size 1 high, 1.7 wide. Scaled by the obstacle.
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 40 + variant
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 11:
		var a: float = PI + PI * float(k) / 10.0
		var r: float = rng.randf_range(0.90, 1.06)
		points.append(Vector2(cos(a) * 0.86 * r, sin(a) * 1.0 * r + 0.05))
	points.append(Vector2(0.86, 0.5))
	points.append(Vector2(-0.86, 0.5))
	_rim(s, points)
	s.poly(points, Color("#7C5247"), Color("#563338"))
	# Sunlit top facet.
	s.poly(PackedVector2Array([points[2] * 0.97, points[3] * 0.97, points[4] * 0.97, points[5] * 0.97, points[6] * 0.97,
		Vector2(0.10, -0.62), Vector2(-0.34, -0.50)]), Color("#A9775F"))
	return s.build()


static func pot(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var clay: Color = Color("#B9552F")
	var dark: Color = Color("#7F3228")
	var points: PackedVector2Array = PackedVector2Array()
	for side: int in 2:
		for k: int in 12:
			var t: float = float(k) / 11.0
			var kk: float = t if side == 0 else 1.0 - t
			var w: float = 0.50 * sin(clampf(kk * 1.22, 0.0, 1.0) * PI * 0.80 + 0.42)
			if kk > 0.80:
				w = lerpf(w, 0.30, (kk - 0.80) * 5.0)
			points.append(Vector2(w * (1.0 if side == 0 else -1.0), 0.08 - kk * 0.96))
	_rim(s, points)
	s.poly(points, clay.lightened(0.08), dark)
	s.limb(Vector2(-0.27, -0.92), Vector2(0.27, -0.92), 0.06, 0.06, clay.lightened(0.14))
	var band: Color = CREAM if variant % 2 == 0 else MARIGOLD
	for k: int in 5:
		s.ellipse(Vector2(-0.34 + 0.17 * float(k), -0.50 + 0.05 * absf(float(k) - 2.0) * -0.4), 0.042, 0.055, band, Color.TRANSPARENT, 0.0, 10)
	s.stroke(PackedVector2Array([Vector2(-0.44, -0.62), Vector2(-0.2, -0.60), Vector2(0.0, -0.595), Vector2(0.2, -0.60), Vector2(0.44, -0.62)]), 0.03, 0.03, band)
	return s.build()


## Cloth canopy 7 m wide. Top edge is from (0, -0.35) to (7, 0).
static func awning(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var a: Color = CLOTHS[[0, 1, 2, 5][variant]]
	var width: float = 7.0
	for x: float in [0.35, 6.65]:
		s.limb(Vector2(x, 0.0), Vector2(x, 5.0), 0.075, 0.085, WOOD, WOOD.darkened(0.2))
	s.poly(PackedVector2Array([Vector2(0.5, 0.2), Vector2(6.5, 0.4), Vector2(6.3, 0.95), Vector2(0.7, 0.8)]), a.darkened(0.45))
	var stripes: int = 7
	for k: int in stripes:
		var x0: float = float(k) * width / float(stripes)
		var x1: float = float(k + 1) * width / float(stripes)
		var y0: float = -0.35 + 0.35 * x0 / width
		var y1: float = -0.35 + 0.35 * x1 / width
		var points: PackedVector2Array = PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(x1, y1 + 0.62)])
		for j: int in range(1, 6):
			var t: float = float(j) / 6.0
			points.append(Vector2(lerpf(x1, x0, t), lerpf(y1, y0, t) + 0.62 + 0.24 * sin(t * PI)))
		points.append(Vector2(x0, y0 + 0.62))
		var tone: Color = a if k % 2 == 0 else CREAM
		s.poly(points, tone, tone.darkened(0.12))
	return s.build()


static func khejri(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 70 + variant
	var tall: float = rng.randf_range(4.6, 6.2)
	var lean: float = rng.randf_range(-0.5, 0.7)
	var trunk: PackedVector2Array = PackedVector2Array([Vector2(0, 0.6), Vector2(lean * 0.2, -tall * 0.25), Vector2(lean * 0.9, -tall * 0.5), Vector2(lean * 0.7, -tall * 0.72)])
	s.stroke(trunk, 0.52, 0.22, WOOD)
	s.stroke(PackedVector2Array([trunk[1], trunk[1] + Vector2(-0.7, -1.0), trunk[1] + Vector2(-1.5, -1.7)]), 0.22, 0.09, WOOD)
	s.stroke(PackedVector2Array([trunk[2], trunk[2] + Vector2(0.8, -0.7), trunk[2] + Vector2(1.7, -1.1)]), 0.20, 0.08, WOOD)
	for layer: int in 2:
		s.sway = 2 + layer * 2
		for k: int in 7:
			var a: float = float(k) / 6.0
			var at: Vector2 = Vector2(lean * 0.7 + lerpf(-2.4, 2.5, a), -tall * 0.78 - sin(a * PI) * 1.15 + rng.randf_range(-0.2, 0.2))
			at += Vector2(0.15, -0.35) * float(layer)
			var size: float = rng.randf_range(0.8, 1.1) * (1.0 - 0.28 * float(layer))
			s.ellipse(at, size * 1.25, size * 0.62, LEAF if layer == 0 else LEAF_LIGHT, LEAF.darkened(0.22) if layer == 0 else LEAF)
	return s.build()


static func shrub(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 90 + variant
	s.sway = 2
	for k: int in 9:
		var a: float = lerpf(-1.15, 1.15, float(k) / 8.0) + rng.randf_range(-0.1, 0.1)
		var tall: float = rng.randf_range(0.7, 1.25)
		var tip: Vector2 = Vector2(sin(a), -cos(a)) * tall
		s.stroke(PackedVector2Array([Vector2(a * 0.12, 0.3), tip * 0.5 + Vector2(0, -0.08), tip]), 0.11, 0.02, LEAF.lerp(STONE, rng.randf_range(0.2, 0.6)))
	return s.build()


## A small domed pavilion. The whole height is about 5.5 m.
static func chhatri(s: Shape, at: Vector2, k: float, tone: Color, dark: Color, light: Color) -> void:
	s.rect(at.x - 2.3 * k, at.y - 0.7 * k, 4.6 * k, 1.6 * k, dark)
	s.rect(at.x - 2.0 * k, at.y - 1.0 * k, 4.0 * k, 0.35 * k, tone)
	for i: int in 4:
		s.limb(at + Vector2(-1.55 + 1.033 * float(i), -1.0) * k, at + Vector2(-1.55 + 1.033 * float(i), -3.2) * k, 0.14 * k, 0.12 * k, tone if i % 2 == 0 else dark)
	s.poly(PackedVector2Array([at + Vector2(-2.3, -3.1) * k, at + Vector2(-1.9, -3.55) * k, at + Vector2(1.9, -3.55) * k, at + Vector2(2.3, -3.1) * k]), light, tone)
	var dome: PackedVector2Array = PackedVector2Array()
	for i: int in 15:
		var a: float = PI + PI * float(i) / 14.0
		dome.append(at + Vector2(cos(a) * 1.55, -3.5 + sin(a) * 1.45 * (1.0 + 0.16 * pow(absf(sin(a)), 8.0))) * k)
	s.poly(dome, light, tone)
	s.limb(at + Vector2(0, -5.0) * k, at + Vector2(0, -5.7) * k, 0.10 * k, 0.03 * k, light)


static func pavilion() -> ArrayMesh:
	var s: Shape = Shape.new()
	chhatri(s, Vector2.ZERO, 1.0, STONE, STONE_SHADE, STONE_LIGHT)
	return s.build()


## A free-standing ruined gate, wide enough to ride past.
static func gateway(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var tall: float = 7.4
	var points: PackedVector2Array = PackedVector2Array([Vector2(-4.2, 1.5), Vector2(-4.2, -tall * 0.86)])
	for k: int in 5:
		points.append(Vector2(-4.2 + 1.68 * float(k) + 0.25, -tall * 0.86))
		points.append(Vector2(-4.2 + 1.68 * float(k) + 0.25, -tall))
		points.append(Vector2(-4.2 + 1.68 * float(k) + 1.3, -tall))
		points.append(Vector2(-4.2 + 1.68 * float(k) + 1.3, -tall * (0.86 if k < 4 or variant == 0 else 0.62)))
	points.append(Vector2(4.2, -tall * (0.86 if variant == 0 else 0.55)))
	points.append(Vector2(4.2, 1.5))
	points.append(Vector2(2.1, 1.5))
	var hole: PackedVector2Array = Shape.arch(-2.1, -5.0, 4.2, 6.5, 13)
	for k: int in range(hole.size() - 1, 1, -1):
		points.append(hole[k])
	points.append(Vector2(-2.1, 1.5))
	s.poly(points, STONE_LIGHT, STONE_SHADE)
	s.rect(-4.45, -tall * 0.80, 8.9, 0.28, STONE_SHADE)
	for x: float in [-3.15, 3.15]:
		s.poly(Shape.arch(x - 0.45, -4.6, 0.9, 1.6), STONE_DARK)
	return s.build()


## The carved wall of a stepwell: straight tiers of small triangular stairs.
static func steps_block(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rows: int = 4
	var w: float = 11.0
	for r: int in rows:
		var y: float = -0.9 * float(rows - r)
		s.rect(-w * 0.5, y, w, 1.7, STONE_LIGHT.lerp(STONE_SHADE, float(r) / float(rows)), STONE_SHADE)
		for k: int in 6:
			var x: float = -w * 0.5 + 1.0 + (float(k) + 0.5 * float(r % 2)) * 1.65
			for step: int in 3:
				var half: float = 0.66 - 0.2 * float(step)
				s.rect(x - half, y + 0.70 - 0.2 * float(step), half * 2.0, 0.2, STONE_SHADE.lerp(STONE_DARK, 0.35))
	s.rect(-w * 0.5 - 0.25, -3.95, w + 0.5, 0.36, STONE_LIGHT, STONE)
	if variant == 0:
		chhatri(s, Vector2(-3.4, -3.9), 0.62, STONE, STONE_SHADE, STONE_LIGHT)
		chhatri(s, Vector2(3.4, -3.9), 0.62, STONE, STONE_SHADE, STONE_LIGHT)
	return s.build()


static func lantern(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	s.limb(Vector2(0, 0.5), Vector2(0, -3.3), 0.07, 0.05, WOOD)
	s.stroke(PackedVector2Array([Vector2(0, -3.2), Vector2(0.35, -3.45), Vector2(0.75, -3.3)]), 0.07, 0.05, WOOD)
	s.tag = Shape.TAG_GLOW
	s.glow(Vector2(0.75, -2.75), 2.5, Color(1.0, 0.72, 0.36, 0.42))
	s.tag = Shape.TAG_LAMP
	var warm: Color = [Color("#FFC56A"), Color("#FF9F6B"), Color("#FFD98A")][variant % 3]
	s.ellipse(Vector2(0.75, -2.72), 0.25, 0.33, warm, warm.darkened(0.12))
	s.tag = 0
	s.limb(Vector2(0.62, -3.07), Vector2(0.88, -3.07), 0.05, 0.05, WOOD)
	s.limb(Vector2(0.66, -2.38), Vector2(0.84, -2.38), 0.045, 0.045, WOOD)
	return s.build()


## The warning flags in front of a ravine.
static func flags() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 2:
		var x: float = float(k) * 1.5
		s.limb(Vector2(x, 0.4), Vector2(x, -3.7), 0.06, 0.045, WOOD)
		s.sway = 2
		s.poly(PackedVector2Array([Vector2(x, -3.65), Vector2(x + 0.55, -3.45), Vector2(x + 0.55, -2.85), Vector2(x, -2.75)]), CRIMSON)
		s.sway = 6
		s.poly(PackedVector2Array([Vector2(x + 0.53, -3.46), Vector2(x + 1.3, -3.25), Vector2(x + 0.95, -3.1), Vector2(x + 1.3, -2.9), Vector2(x + 0.53, -2.84)]), CRIMSON.lightened(0.06))
		s.sway = 0
	return s.build()


## A resting camel, 2.6 m long, facing right.
static func camel_sitting(s: Shape, at: Vector2) -> void:
	var fur: Color = Color("#B98352")
	var dark: Color = Color("#8D5C3C")
	s.poly(PackedVector2Array([at + Vector2(-1.3, 0.1), at + Vector2(-1.35, -0.5), at + Vector2(-0.95, -0.95), at + Vector2(-0.45, -1.1),
		at + Vector2(-0.12, -1.5), at + Vector2(0.2, -1.1), at + Vector2(0.75, -0.9), at + Vector2(1.05, -0.45), at + Vector2(1.0, 0.1)]), fur, dark)
	s.stroke(PackedVector2Array([at + Vector2(0.8, -0.5), at + Vector2(1.35, -0.55), at + Vector2(1.55, -1.1), at + Vector2(1.62, -1.65)]), 0.44, 0.26, fur)
	s.limb(at + Vector2(1.6, -1.72), at + Vector2(2.08, -1.58), 0.19, 0.12, fur)
	s.limb(at + Vector2(1.52, -1.86), at + Vector2(1.48, -2.0), 0.05, 0.02, dark)
	s.limb(at + Vector2(-0.6, 0.0), at + Vector2(0.75, 0.0), 0.15, 0.13, dark)
	s.stroke(PackedVector2Array([at + Vector2(1.72, -1.74), at + Vector2(1.79, -1.70), at + Vector2(1.86, -1.73)]), 0.035, 0.035, Color("#4A2C28"))
	s.poly(PackedVector2Array([at + Vector2(-0.62, -1.08), at + Vector2(-0.12, -1.56), at + Vector2(0.36, -1.03), at + Vector2(0.3, -0.35), at + Vector2(-0.55, -0.35)]), CRIMSON, CRIMSON.darkened(0.2))
	s.limb(at + Vector2(-0.52, -0.45), at + Vector2(0.27, -0.45), 0.05, 0.05, MARIGOLD)


static func guard_post() -> ArrayMesh:
	var s: Shape = Shape.new()
	# Hut
	s.rect(-1.9, -2.9, 3.0, 3.6, STONE_LIGHT, STONE_SHADE)
	s.poly(Shape.arch(-1.0, -2.15, 1.2, 2.85), STONE_DARK)
	s.poly(PackedVector2Array([Vector2(-2.4, -2.8), Vector2(-0.4, -4.5), Vector2(1.6, -2.8)]), Color("#C99A55"), Color("#94683C"))
	s.limb(Vector2(1.5, 0.4), Vector2(1.5, -4.2), 0.06, 0.05, WOOD)
	s.sway = 4
	s.poly(PackedVector2Array([Vector2(1.5, -4.15), Vector2(2.7, -3.8), Vector2(1.5, -3.4)]), TEAL)
	s.sway = 0
	camel_sitting(s, Vector2(4.2, 0.0))
	return s.build()


## A low gate: safe to ride under, bad to jump into. Bar from 2.5 to 3.0 m.
static func beam(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	for x: float in [-1.15, 1.15]:
		s.limb(Vector2(x, 0.6), Vector2(x, -3.35), 0.13, 0.11, WOOD, WOOD.darkened(0.25))
		s.ellipse(Vector2(x, -3.45), 0.16, 0.13, MARIGOLD, Color.TRANSPARENT, 0.0, 12)
	for k: int in 6:
		s.rect(-1.5 + 0.5 * float(k), -3.06, 0.51, 0.52, CRIMSON if k % 2 == 0 else CREAM, CRIMSON.darkened(0.2) if k % 2 == 0 else CREAM.darkened(0.15))
	# Fringe and little bells show how low it is.
	for k: int in 7:
		var x: float = -1.2 + 0.4 * float(k)
		s.point_sway = PackedInt32Array([0, 0, 2])
		s.poly(PackedVector2Array([Vector2(x - 0.15, -2.55), Vector2(x + 0.15, -2.55), Vector2(x, -2.27)]), CLOTHS[(k + variant) % CLOTHS.size()])
	return s.build()


## A cart piled with hay, top at 1.35 m. The wheels are separate and turn.
static func hay_cart() -> ArrayMesh:
	var s: Shape = Shape.new()
	var hay: PackedVector2Array = PackedVector2Array()
	for k: int in 13:
		var a: float = PI + PI * float(k) / 12.0
		hay.append(Vector2(cos(a) * 1.55, -0.68 + sin(a) * (0.76 + 0.06 * float(k % 2))))
	s.poly(hay, Color("#F2CF72"), Color("#C98F3C"))
	for k: int in 9:
		var x: float = -1.2 + 0.3 * float(k)
		s.stroke(PackedVector2Array([Vector2(x, -0.78), Vector2(x + 0.10, -1.0), Vector2(x + 0.28, -1.12 - 0.05 * float(k % 3))]), 0.045, 0.015, Color("#FFE8A0"))
	s.poly(PackedVector2Array([Vector2(-1.6, -0.82), Vector2(1.6, -0.82), Vector2(1.45, -0.42), Vector2(-1.45, -0.42)]), Color("#9A5B38"), Color("#6E4636"))
	s.stroke(PackedVector2Array([Vector2(-1.5, -0.62), Vector2(0, -0.60), Vector2(1.5, -0.62)]), 0.05, 0.05, MARIGOLD)
	s.limb(Vector2(-1.4, -0.55), Vector2(-2.5, -0.30), 0.06, 0.05, WOOD)
	return s.build()


static func wheel() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.ellipse(Vector2.ZERO, 0.46, 0.46, Color("#4F2F2B"), Color.TRANSPARENT, 0.0, 28)
	s.ellipse(Vector2.ZERO, 0.36, 0.36, Color("#B9825A"), Color.TRANSPARENT, 0.0, 24)
	for k: int in 3:
		var d: Vector2 = Vector2.from_angle(PI * float(k) / 3.0) * 0.38
		s.limb(-d, d, 0.045, 0.045, Color("#4F2F2B"))
	s.ellipse(Vector2.ZERO, 0.10, 0.10, MARIGOLD, Color.TRANSPARENT, 0.0, 12)
	return s.build()


## The little tower a kite flyer stands on. Its top is at 0, 1.65 m high.
static func flyer_tower() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.rect(-1.0, 0.0, 2.0, 3.4, STONE_LIGHT, STONE_SHADE)
	# Deep enough for every slope: the sand hides the rest.
	s.rect(-1.0, 3.38, 2.0, 7.0, STONE_SHADE)
	s.rect(-1.18, -0.06, 2.36, 0.26, STONE_LIGHT.lightened(0.1), STONE)
	s.poly(Shape.arch(-0.36, 0.52, 0.72, 1.6), STONE_DARK)
	for k: int in 5:
		s.point_sway = PackedInt32Array([0, 0, 1])
		var x: float = -0.92 + 0.46 * float(k)
		s.poly(PackedVector2Array([Vector2(x - 0.17, 0.2), Vector2(x + 0.17, 0.2), Vector2(x, 0.48)]), CLOTHS[k])
	return s.build()


# ------------------------------------------------ silhouettes for the layers
# Tones here are brightness only: the layer gives them their colour.

const SIL: Color = Color(1.0, 1.0, 1.0)
const SIL_DARK: Color = Color(0.86, 0.86, 0.88)
const SIL_LIGHT: Color = Color(1.09, 1.08, 1.06)


static func far_fort(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11 + variant
	var x: float = -11.0
	while x < 11.0:
		var w: float = rng.randf_range(2.2, 4.4)
		var tower: bool = rng.randf() < 0.45
		var h: float = rng.randf_range(2.6, 3.8) * (1.0 - absf(x + w * 0.5) / 26.0) + (1.6 if tower else 0.0)
		var tone: Color = SIL_LIGHT if tower else SIL
		s.rect(x, -h, w + 0.1, h + 4.0, tone, SIL)
		var teeth: int = maxi(int(w / 0.55), 2)
		for k: int in teeth:
			var tx: float = x + (float(k) + 0.22) * w / float(teeth)
			s.rect(tx, -h - 0.26, w / float(teeth) * 0.56, 0.32, tone)
		if tower:
			var c: Vector2 = Vector2(x + w * 0.5, -h - 0.1)
			var dome: PackedVector2Array = PackedVector2Array()
			for k: int in 11:
				var a: float = PI + PI * float(k) / 10.0
				dome.append(c + Vector2(cos(a) * w * 0.36, -0.55 + sin(a) * w * 0.36))
			s.rect(c.x - w * 0.30, c.y - 0.62, w * 0.60, 0.7, SIL_DARK)
			s.poly(dome, SIL_LIGHT, SIL)
			s.limb(c + Vector2(0, -0.6 - w * 0.34), c + Vector2(0, -1.05 - w * 0.36), 0.05, 0.02, SIL)
		for k: int in int(w / 1.1):
			s.poly(Shape.arch(x + 0.45 + 1.05 * float(k), -h + 0.75, 0.36, 0.72, 5), SIL_DARK)
		x += w
	return s.build()


static func far_pavilion() -> ArrayMesh:
	var s: Shape = Shape.new()
	chhatri(s, Vector2.ZERO, 1.0, SIL, SIL_DARK, SIL_LIGHT)
	chhatri(s, Vector2(5.4, 0.6), 0.7, SIL, SIL_DARK, SIL_LIGHT)
	return s.build()


static func far_tree(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 170 + variant
	for t: int in 1 + variant:
		var x: float = float(t) * 3.4
		var tall: float = rng.randf_range(3.2, 4.4)
		s.stroke(PackedVector2Array([Vector2(x, 0.8), Vector2(x + 0.15, -tall * 0.4), Vector2(x - 0.1, -tall * 0.8)]), 0.36, 0.14, SIL_DARK)
		s.sway = 2
		for k: int in 5:
			var a: float = float(k) / 4.0
			s.ellipse(Vector2(x + lerpf(-1.5, 1.5, a), -tall * 0.82 - sin(a * PI) * 0.7), rng.randf_range(0.8, 1.05), 0.52, SIL_DARK if k % 2 == 0 else SIL)
		s.sway = 0
	return s.build()


static func caravan() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 5:
		var o: Vector2 = Vector2(float(k) * 3.5, 0.12 * sin(float(k) * 2.0))
		var step: float = 0.22 * (1.0 if k % 2 == 0 else -1.0)
		for leg: int in 4:
			var lx: float = -0.62 + 0.38 * float(leg) + (0.12 if leg > 1 else 0.0)
			var swing: float = step * (1.0 if leg % 2 == 0 else -1.0)
			s.stroke(PackedVector2Array([o + Vector2(lx, -1.25), o + Vector2(lx + swing * 0.4, -0.65), o + Vector2(lx + swing, 0.05)]), 0.19, 0.09, SIL)
		s.poly(PackedVector2Array([o + Vector2(-0.95, -1.25), o + Vector2(-0.85, -1.75), o + Vector2(-0.3, -1.95), o + Vector2(0.0, -2.35), o + Vector2(0.3, -1.95),
			o + Vector2(0.8, -1.75), o + Vector2(0.95, -1.35), o + Vector2(0.5, -1.05), o + Vector2(-0.6, -1.05)]), SIL)
		s.stroke(PackedVector2Array([o + Vector2(0.75, -1.5), o + Vector2(1.2, -1.45), o + Vector2(1.38, -1.95), o + Vector2(1.42, -2.35)]), 0.32, 0.16, SIL)
		s.limb(o + Vector2(1.4, -2.4), o + Vector2(1.78, -2.3), 0.13, 0.08, SIL)
		if k % 2 == 0:
			s.limb(o + Vector2(0.0, -2.3), o + Vector2(0.02, -2.95), 0.2, 0.13, SIL_DARK)
			s.ellipse(o + Vector2(0.03, -3.2), 0.17, 0.17, SIL_DARK, Color.TRANSPARENT, 0.0, 12)
		if k > 0:
			s.stroke(PackedVector2Array([o + Vector2(-2.1, -2.2), o + Vector2(-1.5, -1.75), o + Vector2(-0.9, -1.6)]), 0.03, 0.03, SIL)
	return s.build()


static func far_kites(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 230 + variant
	s.sway = 5
	for k: int in 3:
		var at: Vector2 = Vector2(float(k) * 3.4 + rng.randf_range(-0.8, 0.8), -9.0 - rng.randf_range(0.0, 3.6))
		var size: float = rng.randf_range(0.42, 0.62)
		var turn: float = rng.randf_range(-0.5, 0.3)
		var points: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in [Vector2(0, -1.15), Vector2(0.95, 0), Vector2(0, 1.0), Vector2(-0.95, 0)]:
			points.append(at + corner.rotated(turn) * size)
		s.poly(points, SIL_DARK if k % 2 == 0 else SIL)
		s.stroke(PackedVector2Array([points[2], points[2] + Vector2(-0.5, 0.5), points[2] + Vector2(-0.7, 1.3)]), 0.07, 0.02, SIL)
	return s.build()


static func marigold() -> ArrayMesh:
	var s: Shape = Shape.new()
	for ring: int in 3:
		var r: float = [0.30, 0.205, 0.105][ring]
		var tone: Color = [Color("#F08A1D"), Color("#FFAE2E"), Color("#FFD36A")][ring]
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in 32:
			var a: float = TAU * float(k) / 32.0
			points.append(Vector2.from_angle(a + float(ring) * 0.2) * r * (1.0 + 0.11 * cos(a * 8.0)))
		s.poly(points, tone)
	return s.build()
