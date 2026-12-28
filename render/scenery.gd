class_name Scenery
extends RefCounted
## What the big moments look like: a blue town, a cheering crowd, camps, a
## gorge, the walls of a giant stepwell, and the camels. Drawn once at start.

const BLUES: PackedColorArray = [Color("#5C8FD6"), Color("#7FB0E6"), Color("#456FBE"), Color("#9CC6EE"), Color("#6A9FD0")]
const BLUE_SHADE: Color = Color("#2F4A8C")
const SKINS: PackedColorArray = [Color("#96603C"), Color("#7A4A30"), Color("#B07A4E")]
const TOWN_WIDE: float = 13.0
const CROWD_WIDE: float = 12.0
const GORGE_WIDE: float = 44.0
const WELL_WIDE: float = 26.0
const WELL_DEEP: float = 150.0
const TIER: float = 3.3


## Two or three tall blue houses behind the street.
static func town(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 600 + variant
	var x: float = -TOWN_WIDE * 0.5 - 0.1
	while x < TOWN_WIDE * 0.5 - 1.0:
		var w: float = minf(rng.randf_range(4.0, 6.4), TOWN_WIDE * 0.5 + 0.15 - x)
		if TOWN_WIDE * 0.5 - x - w < 2.6:
			w = TOWN_WIDE * 0.5 + 0.15 - x
		var h: float = rng.randf_range(8.0, 13.5)
		var wash: Color = BLUES[rng.randi_range(0, BLUES.size() - 1)]
		s.rect(x, -h, w + 0.1, h + 5.0, wash, wash.lerp(BLUE_SHADE, 0.55))
		s.rect(x - 0.12, -h - 0.35, w + 0.34, 0.5, wash.lightened(0.22))
		# A room on the roof, or a small dome.
		if rng.randf() < 0.5:
			s.rect(x + w * 0.15, -h - 2.3, w * 0.42, 2.1, wash.darkened(0.08))
			s.rect(x + w * 0.11, -h - 2.5, w * 0.50, 0.28, wash.lightened(0.18))
		elif variant == 1:
			Props.chhatri(s, Vector2(x + w * 0.5, -h), 0.48, wash.lightened(0.1), wash.darkened(0.2), wash.lightened(0.3))
		var floors: int = int((h - 1.6) / 2.7)
		var windows: int = maxi(int(w / 1.9), 2)
		for f: int in floors:
			var y: float = -h + 1.0 + 2.7 * float(f)
			for k: int in windows:
				var wx: float = x + (float(k) + 0.5) * w / float(windows)
				var lit: bool = rng.randf() < 0.3
				s.poly(Shape.arch(wx - 0.52, y - 0.12, 1.04, 1.72), wash.lightened(0.28))
				if lit:
					s.tag = Shape.TAG_LAMP
				s.poly(Shape.arch(wx - 0.36, y + 0.05, 0.72, 1.5), Color("#FFC56A") if lit else BLUE_SHADE.darkened(0.25))
				s.tag = 0
			if f % 2 == 1:
				# A wooden balcony with something bright hung over it.
				s.rect(x + 0.3, y + 1.62, w - 0.6, 0.62, Props.WOOD.lerp(wash, 0.25))
				s.sway = 1
				s.rect(x + w * rng.randf_range(0.2, 0.6), y + 1.66, 0.8, 1.05, Props.CLOTHS[rng.randi_range(0, 5)])
				s.sway = 0
		x += w
	return s.build()


## One of the many people at the festival, arms up or clapping.
static func _person(s: Shape, at: Vector2, k: float, rng: RandomNumberGenerator, joy: int) -> void:
	var cloth: Color = Props.CLOTHS[rng.randi_range(0, 5)]
	var skin: Color = SKINS[rng.randi_range(0, 2)]
	s.sway = joy
	s.poly(PackedVector2Array([at + Vector2(-0.22, -1.38) * k, at + Vector2(0.22, -1.38) * k, at + Vector2(0.36, 0.4) * k, at + Vector2(-0.36, 0.4) * k]), cloth, cloth.darkened(0.3))
	for side: float in [-1.0, 1.0]:
		var up: float = rng.randf_range(0.5, 1.0) if rng.randf() < 0.75 else -0.5
		s.stroke(PackedVector2Array([at + Vector2(0.19 * side, -1.26) * k, at + Vector2(0.44 * side, -1.32 - 0.25 * up) * k, at + Vector2(0.50 * side, -1.42 - 0.62 * up) * k]), 0.14 * k, 0.10 * k, skin if rng.randf() < 0.5 else cloth.lightened(0.1))
	s.ellipse(at + Vector2(0, -1.62) * k, 0.18 * k, 0.20 * k, skin, Color.TRANSPARENT, 0.0, 12)
	if rng.randf() < 0.6:
		var wrap: Color = Props.CLOTHS[rng.randi_range(0, 5)]
		s.ellipse(at + Vector2(0, -1.79) * k, 0.25 * k, 0.14 * k, wrap, Color.TRANSPARENT, 0.1, 12)
	s.sway = 0


static func crowd(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 640 + variant
	var half: float = CROWD_WIDE * 0.5
	# A long platform with cloth in front, then two rows of people.
	for row: int in 2:
		var lift: float = 1.9 - 1.15 * float(row)
		var x: float = -half + 0.2 + 0.4 * float(row)
		while x < half:
			_person(s, Vector2(x, -lift + rng.randf_range(-0.12, 0.12)), rng.randf_range(0.92, 1.1), rng, 1 + rng.randi_range(0, 2))
			x += rng.randf_range(0.72, 1.0)
		var board: Color = [Props.CRIMSON, Props.TEAL][row].darkened(0.1)
		s.rect(-half - 0.05, -lift, CROWD_WIDE + 0.1, 1.5 + 2.5 * float(row), board, board.darkened(0.3))
		for k: int in 12:
			var fx: float = -half + float(k) * CROWD_WIDE / 12.0
			s.poly(PackedVector2Array([Vector2(fx, -lift + 0.05), Vector2(fx + 1.0, -lift + 0.05), Vector2(fx + 0.5, -lift + 0.62)]), Props.MARIGOLD if k % 2 == 0 else Props.CREAM)
	s.limb(Vector2(-half + 0.3, 0.5), Vector2(-half + 0.3, -6.3), 0.09, 0.07, Props.WOOD)
	var line: PackedVector2Array = PackedVector2Array()
	for k: int in 13:
		var t: float = float(k) / 12.0
		line.append(Vector2(-half + 0.3 + t * CROWD_WIDE, -6.2 + 1.5 * 4.0 * t * (1.0 - t)))
	s.stroke(line, 0.05, 0.05, Props.WOOD)
	for k: int in 12:
		var p: Vector2 = line[k].lerp(line[k + 1], 0.5)
		s.point_sway = PackedInt32Array([0, 0, 2])
		s.poly(PackedVector2Array([p + Vector2(-0.34, 0), p + Vector2(0.34, 0), p + Vector2(0, 0.74)]), Props.CLOTHS[(k + variant) % 6])
	return s.build()


## Kites of the crowd, high above everything, with their strings.
static func sky_kites(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 680 + variant
	for k: int in 6:
		var foot: Vector2 = Vector2(-11.0 + 4.2 * float(k) + rng.randf_range(-1.0, 1.0), -2.6)
		var at: Vector2 = foot + Vector2(rng.randf_range(-8.0, -3.0), -rng.randf_range(8.0, 19.0))
		s.point_sway = PackedInt32Array([0, 3, 3, 0])
		s.poly(PackedVector2Array([foot, at + Vector2(-0.025, 0), at + Vector2(0.025, 0), foot + Vector2(0.05, 0)]), Color("#FFF4DF", 0.6))
		var size: float = rng.randf_range(0.65, 1.15)
		var turn: float = rng.randf_range(-0.5, 0.4)
		var tone: Color = Props.CLOTHS[(k + variant * 2) % 6]
		var other: Color = Props.CLOTHS[(k + variant * 2 + 3) % 6]
		var c: PackedVector2Array = PackedVector2Array()
		for corner: Vector2 in [Vector2(0, -1.1), Vector2(0.95, 0), Vector2(0, 1.0), Vector2(-0.95, 0)]:
			c.append(at + corner.rotated(turn) * size)
		s.sway = 3
		s.poly(c, tone)
		s.poly(PackedVector2Array([c[0], c[1], at]), other)
		s.poly(PackedVector2Array([c[2], c[3], at]), other)
		s.stroke(PackedVector2Array([c[2], c[2] + Vector2(-0.4, 0.6), c[2] + Vector2(-0.2, 1.3), c[2] + Vector2(-0.7, 1.9)]), 0.12, 0.03, other)
		s.sway = 0
	return s.build()


## Tents, a fire and a palm for the place where the caravan comes through.
static func camp(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 2:
		var x: float = -4.6 + 7.4 * float(k)
		var tall: float = 4.2 - 0.9 * float((k + variant) % 2)
		var a: Color = [Props.CRIMSON, Props.INDIGO, Props.TEAL, Props.MARIGOLD][(k * 2 + variant) % 4]
		s.limb(Vector2(x, 0.4), Vector2(x, -tall - 0.8), 0.09, 0.06, Props.WOOD)
		for j: int in 6:
			var t0: float = -1.0 + float(j) / 3.0
			var t1: float = t0 + 1.0 / 3.0
			var tone: Color = a if j % 2 == 0 else Props.CREAM
			s.poly(PackedVector2Array([Vector2(x + t0 * 0.12, -tall), Vector2(x + t1 * 0.12, -tall), Vector2(x + t1 * 3.1, -1.5), Vector2(x + t1 * 2.8, 0.6), Vector2(x + t0 * 2.8, 0.6), Vector2(x + t0 * 3.1, -1.5)]), tone, tone.darkened(0.25))
		s.poly(PackedVector2Array([Vector2(x - 0.1, -2.6), Vector2(x + 0.95, 0.6), Vector2(x - 0.95, 0.6)]), Props.STONE_DARK)
		s.sway = 4
		s.poly(PackedVector2Array([Vector2(x, -tall - 0.8), Vector2(x + 1.3, -tall - 0.5), Vector2(x, -tall - 0.15)]), Props.MARIGOLD)
		s.sway = 0
	s.tag = Shape.TAG_GLOW
	s.glow(Vector2(-0.8, -0.6), 3.0, Color(1.0, 0.62, 0.28, 0.5))
	s.tag = Shape.TAG_LAMP
	s.sway = 1
	s.poly(PackedVector2Array([Vector2(-1.25, 0.1), Vector2(-1.05, -0.7), Vector2(-0.85, -0.45), Vector2(-0.7, -1.15), Vector2(-0.5, -0.4), Vector2(-0.35, 0.1)]), Color("#FF9A3C"))
	s.sway = 0
	s.tag = 0
	return s.build()


## The far wall of the gorge. Tones are brightness of the sand.
static func gorge(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 700 + variant
	var half: float = GORGE_WIDE * 0.5 + 0.1
	for layer: int in 6:
		var y: float = -0.2 + 3.1 * float(layer) + float(layer * layer) * 0.35
		var points: PackedVector2Array = PackedVector2Array()
		for k: int in 12:
			var t: float = float(k) / 11.0
			var jag: float = rng.randf_range(-1.0, 1.0) if k > 0 and k < 11 else 0.0
			points.append(Vector2(lerpf(-half, half, t), y + jag * (1.2 if layer < 2 else 0.8)))
		points.append(Vector2(half, 90.0))
		points.append(Vector2(-half, 90.0))
		var tone: float = [0.72, 0.58, 0.46, 0.35, 0.26, 0.18][layer]
		s.poly(points, Color(tone, tone * 0.90, tone * 1.06), Color(tone * 0.72, tone * 0.68, tone * 0.98) if layer < 5 else Color(0.09, 0.07, 0.16))
		# A thin sunlit edge on every shelf of rock.
		s.stroke(points.slice(0, 12), 0.16, 0.16, Color(tone * 1.22, tone * 1.10, tone * 1.10))
	return s.build()


## A needle of rock with a gate on top that carries the bridge.
static func needle() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.poly(PackedVector2Array([Vector2(-2.0, 1.0), Vector2(2.0, 1.0), Vector2(2.4, 5.0), Vector2(2.1, 11.0), Vector2(3.3, 22.0), Vector2(4.4, 60.0), Vector2(-4.0, 60.0), Vector2(-2.9, 20.0), Vector2(-2.3, 9.0), Vector2(-2.6, 4.0)]), Color("#8E5842"), Color("#35263A"))
	s.poly(PackedVector2Array([Vector2(-2.0, 1.0), Vector2(-0.6, 1.0), Vector2(-0.9, 9.0), Vector2(-1.4, 24.0), Vector2(-2.9, 20.0), Vector2(-2.3, 9.0), Vector2(-2.6, 4.0)]), Color("#B97A55"), Color("#553A44"))
	for x: float in [-1.7, 1.7]:
		s.rect(x - 0.48, -5.4, 0.96, 6.6, Color("#C06A48"), Color("#7A3F3A"))
		s.rect(x - 0.68, -5.8, 1.36, 0.5, Props.MARIGOLD)
		s.rect(x - 0.56, -3.4, 1.12, 0.26, Props.CREAM)
		s.sway = 3
		s.poly(PackedVector2Array([Vector2(x, -7.6), Vector2(x + 1.5, -7.2), Vector2(x, -6.7)]), Props.CRIMSON)
		s.sway = 0
		s.limb(Vector2(x, -5.6), Vector2(x, -7.6), 0.06, 0.05, Props.WOOD)
	return s.build()


## One metre of the bridge: a plank, its rope underneath and the rope rail.
static func plank() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.limb(Vector2(-0.52, -1.12), Vector2(0.52, -1.12), 0.045, 0.045, Color("#D9A766"))
	s.limb(Vector2(-0.52, 0.46), Vector2(0.52, 0.46), 0.08, 0.08, Color("#5E3A30"))
	s.poly(PackedVector2Array([Vector2(-0.47, -0.04), Vector2(0.45, -0.04), Vector2(0.43, 0.38), Vector2(-0.44, 0.40)]), Color("#C07E4C"), Color("#6B3F31"))
	s.limb(Vector2(-0.3, 0.06), Vector2(0.25, 0.05), 0.02, 0.02, Color("#E9B27C"))
	return s.build()


static func bridge_post() -> ArrayMesh:
	var s: Shape = Shape.new()
	s.limb(Vector2(0, 0.3), Vector2(0, -1.25), 0.06, 0.05, Props.WOOD)
	s.point_sway = PackedInt32Array([0, 0, 2])
	s.poly(PackedVector2Array([Vector2(-0.22, -1.1), Vector2(0.22, -1.1), Vector2(0, -0.6)]), Props.CRIMSON)
	return s.build()


## The wall of a giant well, from its rim down: tier after tier of stairs.
static func well_wall(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var half: float = WELL_WIDE * 0.5 + 0.05
	var tiers: int = int(WELL_DEEP / TIER)
	for r: int in tiers:
		var y: float = TIER * float(r)
		var deep: float = minf(float(r) / 26.0, 1.0)
		var wall: Color = Props.STONE_LIGHT.lerp(Color("#8A5548"), deep)
		var stair: Color = Props.STONE.lerp(Color("#6A3E3E"), deep)
		var dark: Color = Props.STONE_SHADE.lerp(Color("#4A2C34"), deep)
		s.rect(-half, y, WELL_WIDE + 0.1, TIER + 0.1, wall, wall.lerp(dark, 0.4))
		s.rect(-half, y + TIER - 0.3, WELL_WIDE + 0.1, 0.34, wall.lightened(0.14))
		if r % 4 == 3 and variant < 2:
			# A shaded gallery instead of stairs.
			for k: int in 8:
				s.poly(Shape.arch(-half + 0.55 + 3.25 * float(k), y + 0.35, 2.1, 2.6, 9), dark.darkened(0.3))
			continue
		for k: int in 5:
			# Stairs on the edge are continued by the next piece of wall.
			var x: float = -half - 3.25 * float((r + 1) % 2) + 3.25 + 6.5 * float(k) - 3.25 * float(r % 2)
			for step: int in 4:
				var wide: float = 2.5 - 0.62 * float(step)
				var left: float = maxf(x - wide, -half)
				if left > half or x + wide < -half:
					continue
				s.rect(left, y + TIER - 0.95 - 0.62 * float(step), minf(x + wide, half) - left, 0.64, stair.lerp(wall, 0.18 * float(step)), dark)
	s.rect(-half, -0.5, WELL_WIDE + 0.1, 0.7, Props.STONE_LIGHT.lightened(0.12), Props.STONE)
	return s.build()


## Little lamps in niches along a dark tunnel, warm spots to ride towards.
static func niches() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 4:
		var x: float = -9.75 + 6.5 * float(k)
		s.poly(Shape.arch(x - 0.62, -2.9, 1.24, 1.9), Color("#3A2027"))
		s.rect(x - 0.8, -1.05, 1.6, 0.2, Props.STONE_SHADE)
		s.tag = Shape.TAG_LAMP
		s.glow(Vector2(x, -1.7), 2.3, Color(1.0, 0.70, 0.34, 0.75))
		s.ellipse(Vector2(x, -1.18), 0.26, 0.12, Color("#B9552F"), Color.TRANSPARENT, 0.0, 12)
		s.poly(PackedVector2Array([Vector2(x - 0.12, -1.24), Vector2(x, -1.75), Vector2(x + 0.12, -1.24)]), Color("#FFE08A"))
		s.tag = 0
	return s.build()


# ----------------------------------------------------------------- camels

const BODY: int = 0
const NECK: int = 1
const HEAD: int = 2
const LEGS: int = 3
const TAIL: int = 11
const BELL: int = 12
const LEG: float = 0.74


## A tall camel with a wide padded saddle, its top flat and 2.15 m up.
static func camel(variant: int) -> ArrayMesh:
	var fur: Color = [Color("#C99463"), Color("#DDBB8C"), Color("#B07A50")][variant % 3]
	var far: Color = fur.darkened(0.28)
	var cloth: Color = Props.CLOTHS[[1, 2, 4, 5][variant % 4]]
	var s: Shape = Shape.new()
	for k: int in 4:
		var tone: Color = far if k < 2 else fur.darkened(0.06)
		s.tag = LEGS + k * 2
		s.limb(Vector2.ZERO, Vector2(LEG, 0), 0.16, 0.10, tone)
		s.tag = LEGS + k * 2 + 1
		s.limb(Vector2.ZERO, Vector2(LEG, 0), 0.10, 0.07, tone)
		s.ellipse(Vector2(LEG + 0.02, 0), 0.09, 0.13, far.darkened(0.2), Color.TRANSPARENT, 0.0, 10)
	s.tag = TAIL
	s.stroke(PackedVector2Array([Vector2.ZERO, Vector2(-0.25, 0.3), Vector2(-0.30, 0.8)]), 0.09, 0.05, far)
	s.tag = NECK
	s.stroke(PackedVector2Array([Vector2(-0.15, 0.1), Vector2(0.45, 0.12), Vector2(0.85, -0.35), Vector2(0.98, -1.05)]), 0.56, 0.27, fur)
	s.tag = HEAD
	s.limb(Vector2(-0.05, -0.02), Vector2(0.50, 0.12), 0.21, 0.13, fur)
	s.limb(Vector2(-0.08, -0.18), Vector2(-0.15, -0.36), 0.06, 0.025, far)
	s.ellipse(Vector2(0.12, -0.06), 0.04, 0.045, Color("#2B1B26"), Color.TRANSPARENT, 0.0, 10)
	s.stroke(PackedVector2Array([Vector2(-0.12, -0.14), Vector2(0.16, 0.0), Vector2(0.30, 0.22)]), 0.05, 0.05, cloth)
	s.ellipse(Vector2(-0.05, -0.30), 0.10, 0.08, Props.MARIGOLD, Color.TRANSPARENT, 0.0, 10)
	s.stroke(PackedVector2Array([Vector2(0.30, 0.17), Vector2(0.42, 0.14), Vector2(0.54, 0.19)]), 0.03, 0.03, far.darkened(0.3))
	s.tag = BELL
	s.limb(Vector2(0, 0), Vector2(0, 0.22), 0.03, 0.03, Props.CRIMSON)
	s.poly(PackedVector2Array([Vector2(-0.10, 0.2), Vector2(0.10, 0.2), Vector2(0.22, 0.58), Vector2(-0.22, 0.58)]), Color("#FFD36A"), Color("#C98A2C"))
	s.ellipse(Vector2(0, 0.62), 0.07, 0.07, Color("#8A5A20"), Color.TRANSPARENT, 0.0, 10)
	s.tag = BODY
	s.poly(PackedVector2Array([Vector2(-1.25, 0.0), Vector2(-1.2, -0.45), Vector2(-0.7, -0.62), Vector2(0.7, -0.62), Vector2(1.15, -0.35), Vector2(1.05, 0.22), Vector2(0.3, 0.44), Vector2(-0.8, 0.38)]), fur, fur.darkened(0.18))
	# The saddle: a long cushion with a fringe, wide enough to land on.
	s.poly(PackedVector2Array([Vector2(-1.18, -0.55), Vector2(1.12, -0.55), Vector2(0.95, 0.30), Vector2(-1.0, 0.30)]), cloth, cloth.darkened(0.25))
	s.stroke(PackedVector2Array([Vector2(-1.06, 0.0), Vector2(0.0, 0.05), Vector2(1.02, 0.0)]), 0.12, 0.12, Props.CREAM)
	for k: int in 7:
		var x: float = -0.92 + 0.30 * float(k)
		s.poly(PackedVector2Array([Vector2(x - 0.14, 0.26), Vector2(x + 0.14, 0.26), Vector2(x, 0.56)]), Props.MARIGOLD)
	s.limb(Vector2(-1.32, -0.68), Vector2(1.26, -0.68), 0.17, 0.17, Props.MARIGOLD, Props.MARIGOLD.darkened(0.2))
	s.limb(Vector2(-1.32, -0.78), Vector2(1.26, -0.78), 0.05, 0.05, Color("#FFE08A"))
	return s.build()


static func pose_camel(p: Puppet, phase: float, dip: float, bell: float, look: float = 0.0) -> void:
	var bob: float = 0.05 * sin(phase * 2.0)
	var hips: float = -1.36 + bob + dip
	var rock: float = 0.025 * cos(phase)
	p.set_bone(BODY, Vector2(0, hips), rock)
	p.set_bone(TAIL, Vector2(-1.2, hips - 0.3), 0.15 * sin(phase))
	var chest: Vector2 = Vector2(1.0, hips - 0.1)
	var nod: float = 0.06 * sin(phase + 0.7) + dip * 0.5
	p.set_bone(NECK, chest, nod)
	p.set_bone(HEAD, chest + Vector2(1.0, -1.12).rotated(nod), nod + 0.05 * sin(phase * 2.0) + look)
	p.set_bone(BELL, chest + Vector2(0.62, 0.05).rotated(nod), bell)
	for k: int in 4:
		var front: bool = k % 2 == 1
		var turn: float = phase + (0.0 if front else PI * 0.5) + (PI if k < 2 else 0.0)
		var root: Vector2 = Vector2(0.78 if front else -0.86, hips + 0.12) + Vector2(0.10 if k < 2 else 0.0, 0.0)
		var foot: Vector2 = Vector2(root.x + 0.42 * cos(turn), -0.08 - maxf(sin(turn), 0.0) * 0.22)
		var knee: Vector2 = Puppet.joint(root, foot, LEG, LEG, -1.0 if front else 1.0)
		p.set_bone(LEGS + k * 2, root, (knee - root).angle())
		p.set_bone(LEGS + k * 2 + 1, knee, (foot - knee).angle())
