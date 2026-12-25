class_name Cards
extends RefCounted
## The eight postcard pictures, 10 units wide and 6 high, origin at the top
## left, and the small signs for the same places on the map.

const WIDE: float = 10.0
const TALL: float = 6.0
const SKIN: Color = Color("#96603C")
const INK: Color = Color("#2B1B26")

## Sky above, sky below, far sand, near sand.
const TONES: Array = [
	["#6FB6C4", "#FBE0B0", "#E9B27A", "#C97F4E"],
	["#5FA9D6", "#F6E3C4", "#E3B489", "#C07A52"],
	["#E58A5C", "#FBD08A", "#C96F4C", "#8E4340"],
	["#7CC0B4", "#F9E7BE", "#DDB37F", "#B97950"],
	["#F0A366", "#FCE1A6", "#CB7D55", "#7E4540"],
	["#4E93C9", "#FCE3B4", "#EBB06F", "#C4693F"],
	["#7A3B45", "#E58D55", "#A9553F", "#6B2F38"],
	["#1D2450", "#6D5C95", "#3E3A70", "#272650"],
]


## Everything that stands still in the picture.
static func scene(place: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var tones: Array = TONES[place]
	var low: Color = Color(String(tones[1]))
	var far: Color = Color(String(tones[2]))
	var near: Color = Color(String(tones[3]))
	s.rect(-0.1, -0.1, WIDE + 0.2, 4.4, Color(String(tones[0])), low)
	s.rect(-0.1, 4.2, WIDE + 0.2, 2.0, low)
	if place == 7:
		for k: int in 26:
			var star: Vector2 = Vector2(fposmod(float(k) * 3.77, 10.0), fposmod(float(k) * 1.37, 2.9))
			s.ellipse(star, 0.022 + 0.012 * float(k % 3), 0.022 + 0.012 * float(k % 3), Color(1, 0.96, 0.85, 0.8), Color.TRANSPARENT, 0.0, 6)
		s.ellipse(Vector2(7.2, 1.5), 0.86, 0.86, Color("#FFF0C8"))
	else:
		s.ellipse(Vector2([7.9, 1.6, 6.9, 8.3, 2.2, 8.4, 8.6][place], [1.4, 1.2, 2.5, 1.2, 2.6, 1.3, 1.5][place]), 0.62, 0.62, low.lightened(0.4))
	_dune(s, 3.75, 0.32, 0.4, far.lerp(low, 0.45))
	_dune(s, 4.25, 0.30, 2.1, far)
	match place:
		0:
			_home(s)
		1:
			_town(s)
		2:
			_camp(s)
		3:
			_well(s)
		4:
			_bridge(s)
		5:
			_fair(s)
		6:
			_storm(s)
		7:
			_lake(s)
	if place != 3 and place != 4 and place != 7:
		_dune(s, 5.35, 0.20, 1.2, near)
	return s.build()


static func _dune(s: Shape, y: float, swell: float, turn: float, tone: Color) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 25:
		var x: float = -0.1 + (WIDE + 0.2) * float(k) / 24.0
		points.append(Vector2(x, y - swell * sin(x * 0.62 + turn) - swell * 0.4 * sin(x * 1.3 + turn * 2.0)))
	points.append(Vector2(WIDE + 0.1, TALL + 0.1))
	points.append(Vector2(-0.1, TALL + 0.1))
	s.poly(points, tone, tone.darkened(0.16))


## A house with a flat roof, a door and arched windows.
static func house(s: Shape, x: float, foot: float, w: float, h: float, wash: Color, windows: int, dome: bool = false) -> void:
	s.rect(x, foot - h, w, h, wash, wash.darkened(0.18))
	s.rect(x - 0.05, foot - h - 0.09, w + 0.1, 0.13, wash.lightened(0.25))
	if dome:
		Props.chhatri(s, Vector2(x + w * 0.5, foot - h - 0.08), 0.16, wash.lightened(0.15), wash.darkened(0.2), wash.lightened(0.3))
	for k: int in windows:
		var wx: float = x + (float(k) + 0.5) * w / float(windows)
		s.poly(Shape.arch(wx - 0.13, foot - h + 0.25, 0.26, 0.42), wash.darkened(0.55))
		if h > 1.7:
			s.poly(Shape.arch(wx - 0.13, foot - h + 0.95, 0.26, 0.42), Color("#FFC56A") if k % 2 == 0 else wash.darkened(0.55))


## Somebody standing, seen from the side and looking right.
static func person(s: Shape, at: Vector2, k: float, robe: Color, hair: Color, turban: Color, reach: Vector2, beard: bool = false) -> void:
	s.poly(PackedVector2Array([at + Vector2(-0.13, -0.92) * k, at + Vector2(0.13, -0.92) * k, at + Vector2(0.26, 0.0) * k, at + Vector2(-0.24, 0.0) * k]), robe, robe.darkened(0.22))
	s.stroke(PackedVector2Array([at + Vector2(0.02, -0.80) * k, at + Vector2(0.02, -0.80) * k + reach * 0.5 + Vector2(0, 0.05) * k, at + Vector2(0.02, -0.80) * k + reach]), 0.13 * k, 0.09 * k, robe.lightened(0.08))
	s.ellipse(at + Vector2(0.02, -0.80) * k + reach, 0.055 * k, 0.055 * k, SKIN, Color.TRANSPARENT, 0.0, 10)
	s.ellipse(at + Vector2(-0.03, -1.10) * k, 0.18 * k, 0.18 * k, hair, Color.TRANSPARENT, 0.0, 16)
	s.ellipse(at + Vector2(0.03, -1.07) * k, 0.14 * k, 0.15 * k, SKIN, Color.TRANSPARENT, 0.0, 16)
	if beard:
		s.poly(PackedVector2Array([at + Vector2(-0.06, -1.02) * k, at + Vector2(0.17, -1.04) * k, at + Vector2(0.13, -0.80) * k, at + Vector2(0.02, -0.76) * k]), Color("#F4EFEA"))
	if turban.a > 0.0:
		s.ellipse(at + Vector2(-0.01, -1.22) * k, 0.21 * k, 0.12 * k, turban, turban.darkened(0.15), -0.12, 16)
	else:
		# A braid with a flower at its end.
		s.stroke(PackedVector2Array([at + Vector2(-0.17, -1.05) * k, at + Vector2(-0.27, -0.85) * k, at + Vector2(-0.25, -0.62) * k]), 0.10 * k, 0.05 * k, hair)
		s.ellipse(at + Vector2(-0.25, -0.59) * k, 0.05 * k, 0.05 * k, Props.MARIGOLD, Color.TRANSPARENT, 0.0, 8)


static func mira(s: Shape, at: Vector2, k: float, reach: Vector2) -> void:
	person(s, at, k, Color("#155E6B"), INK, Color.TRANSPARENT, reach)


static func _home(s: Shape) -> void:
	house(s, 5.9, 5.3, 1.7, 1.5, Color("#E9C9A0"), 2)
	house(s, 7.5, 5.4, 1.5, 2.1, Color("#D9A77C"), 2, true)
	house(s, 0.8, 5.5, 3.5, 2.0, Color("#EBC59A"), 4)
	for k: int in 7:
		var x: float = 0.95 + 0.5 * float(k)
		s.poly(PackedVector2Array([Vector2(x - 0.13, 3.62), Vector2(x + 0.13, 3.62), Vector2(x, 3.88)]), Props.CLOTHS[k % 6])
	person(s, Vector2(2.7, 3.45), 1.25, Color("#F6EBDD"), Color("#E9E4E2"), Props.CRIMSON, Vector2(0.42, -0.34), true)
	mira(s, Vector2(1.75, 3.45), 0.80, Vector2(0.26, -0.24))


static func _town(s: Shape) -> void:
	for k: int in 7:
		var tone: Color = Scenery.BLUES[(k * 2 + 1) % 5]
		house(s, -0.3 + 1.5 * float(k), 5.4, 1.55, [2.3, 3.1, 1.9, 2.7, 3.3, 2.1, 2.9][k], tone.darkened(0.06), 2, k % 3 == 1)
	for k: int in 5:
		var tone: Color = Scenery.BLUES[(k + 1) % 5].lightened(0.12)
		house(s, 0.2 + 2.05 * float(k), 5.7, 1.8, [1.2, 1.5, 1.0, 1.35, 1.1][k], tone, 2)
	for k: int in 6:
		s.rect(2.2 + 0.34 * float(k), 4.02 + 0.10 * sin(float(k) * 0.6), 0.24, 0.42, Props.CLOTHS[k])
	s.stroke(PackedVector2Array([Vector2(1.9, 3.95), Vector2(3.1, 4.10), Vector2(4.4, 3.95)]), 0.03, 0.03, INK)


static func _tent(s: Shape, x: float, foot: float, tall: float, tone: Color) -> void:
	for j: int in 4:
		var t0: float = -1.0 + 0.5 * float(j)
		var c: Color = tone if j % 2 == 0 else Props.CREAM
		s.poly(PackedVector2Array([Vector2(x + t0 * 0.05, foot - tall), Vector2(x + (t0 + 0.5) * 0.05, foot - tall), Vector2(x + (t0 + 0.5) * tall * 0.75, foot), Vector2(x + t0 * tall * 0.75, foot)]), c, c.darkened(0.2))
	s.poly(PackedVector2Array([Vector2(x, foot - tall * 0.55), Vector2(x + 0.2, foot), Vector2(x - 0.2, foot)]), INK.lightened(0.1))


## A walking camel, drawn small.
static func small_camel(s: Shape, at: Vector2, k: float, fur: Color, cloth: Color) -> void:
	for x: float in [-0.42, -0.26, 0.28, 0.44]:
		s.limb(at + Vector2(x, -0.62) * k, at + Vector2(x + 0.05, 0.0) * k, 0.07 * k, 0.045 * k, fur.darkened(0.2))
	s.ellipse(at + Vector2(0, -0.82) * k, 0.62 * k, 0.27 * k, fur, fur.darkened(0.2), 0.0, 20)
	s.ellipse(at + Vector2(-0.03, -1.06) * k, 0.26 * k, 0.24 * k, fur, Color.TRANSPARENT, 0.0, 16)
	s.stroke(PackedVector2Array([at + Vector2(0.48, -0.85) * k, at + Vector2(0.80, -0.92) * k, at + Vector2(0.92, -1.42) * k]), 0.22 * k, 0.13 * k, fur)
	s.limb(at + Vector2(0.90, -1.46) * k, at + Vector2(1.16, -1.38) * k, 0.10 * k, 0.06 * k, fur)
	s.poly(PackedVector2Array([at + Vector2(-0.33, -1.22) * k, at + Vector2(0.27, -1.22) * k, at + Vector2(0.35, -0.66) * k, at + Vector2(-0.40, -0.66) * k]), cloth, cloth.darkened(0.2))


static func _camp(s: Shape) -> void:
	_tent(s, 1.7, 5.25, 1.9, Props.CRIMSON)
	_tent(s, 8.6, 5.2, 1.6, Props.INDIGO)
	for k: int in 3:
		small_camel(s, Vector2(3.7 + 1.65 * float(k), 5.2), 1.0 - 0.1 * float(k), [Color("#C99463"), Color("#DDBB8C"), Color("#B07A50")][k], Props.CLOTHS[[1, 2, 4][k]])
	s.glow(Vector2(2.9, 5.0), 0.9, Color(1.0, 0.7, 0.3, 0.6))
	s.poly(PackedVector2Array([Vector2(2.75, 5.2), Vector2(2.9, 4.75), Vector2(3.05, 5.2)]), Color("#FFB347"))


static func _well(s: Shape) -> void:
	var light: Color = Color("#E8C394")
	s.rect(-0.1, 2.7, WIDE + 0.2, 3.4, light, Color("#9A6450"))
	for row: int in 5:
		var y: float = 2.85 + 0.5 * float(row)
		s.rect(-0.1, y, WIDE + 0.2, 0.07, light.lightened(0.2))
		for k: int in 9:
			var x: float = 0.1 + 1.2 * float(k) - 0.6 * float(row % 2)
			for j: int in 3:
				var w: float = 0.42 - 0.13 * float(j)
				s.rect(x - w, y + 0.38 - 0.13 * float(j), w * 2.0, 0.13, Color("#C58E64").darkened(0.06 * float(row + j)))
	# The pool at the bottom, and the steps in front of it.
	s.poly(PackedVector2Array([Vector2(1.8, 5.35), Vector2(8.2, 5.35), Vector2(9.0, 6.1), Vector2(1.0, 6.1)]), Color("#2F8F96"), Color("#1D5C72"))
	for k: int in 4:
		s.stroke(PackedVector2Array([Vector2(2.6 + 1.3 * float(k), 5.62), Vector2(3.0 + 1.3 * float(k), 5.60), Vector2(3.4 + 1.3 * float(k), 5.62)]), 0.03, 0.03, Color("#BFEAE0", 0.8))
	Props.chhatri(s, Vector2(1.5, 2.72), 0.30, light, Color("#A8704F"), light.lightened(0.2))
	Props.chhatri(s, Vector2(8.5, 2.72), 0.30, light, Color("#A8704F"), light.lightened(0.2))


static func _bridge(s: Shape) -> void:
	for side: int in 2:
		var x0: float = -0.1 if side == 0 else WIDE + 0.1
		var way: float = 1.0 if side == 0 else -1.0
		s.poly(PackedVector2Array([Vector2(x0, 3.5), Vector2(x0 + 2.0 * way, 3.6), Vector2(x0 + 2.3 * way, 4.4), Vector2(x0 + 1.9 * way, 5.2), Vector2(x0 + 2.4 * way, 6.1), Vector2(x0, 6.1)]), Color("#B56A48"), Color("#4B2A38"))
	var deck: PackedVector2Array = PackedVector2Array()
	var rail: PackedVector2Array = PackedVector2Array()
	for k: int in 17:
		var t: float = float(k) / 16.0
		deck.append(Vector2(lerpf(1.9, 8.1, t), 3.62 + 3.0 * t * (1.0 - t)))
		rail.append(deck[k] + Vector2(0, -0.52))
	for k: int in 16:
		if k > 3 and k < 6:
			continue
		s.limb(deck[k], deck[k + 1] - Vector2(0.09, 0), 0.075, 0.075, Color("#8A5236"))
		s.limb(rail[k], deck[k], 0.018, 0.018, INK)
	s.stroke(rail, 0.035, 0.035, Color("#5E3A30"))
	s.limb(Vector2(3.6, 4.9), Vector2(3.9, 5.1), 0.07, 0.07, Color("#8A5236"))
	s.limb(Vector2(3.9, 5.5), Vector2(4.1, 5.3), 0.07, 0.07, Color("#8A5236"))
	for x: float in [1.85, 8.15]:
		s.rect(x - 0.11, 2.5, 0.22, 1.3, Color("#C06A48"), Color("#7A3F3A"))
		s.rect(x - 0.17, 2.42, 0.34, 0.12, Props.MARIGOLD)


static func _fair(s: Shape) -> void:
	for k: int in 9:
		var at: Vector2 = Vector2(0.7 + 1.08 * float(k), 0.8 + 1.7 * fposmod(float(k) * 0.618, 1.0))
		var c: Color = Props.CLOTHS[k % 6]
		s.limb(at, Vector2(at.x + 0.9, 4.8), 0.008, 0.008, Color("#FFF4DF", 0.7))
		s.poly(PackedVector2Array([at + Vector2(0, -0.30), at + Vector2(0.26, 0), at + Vector2(0, 0.28), at + Vector2(-0.26, 0)]), c, c.darkened(0.12))
		s.poly(PackedVector2Array([at + Vector2(0, -0.30), at + Vector2(0.26, 0), at]), Props.CREAM)
	for k: int in 13:
		var c: Color = Props.CLOTHS[(k * 5 + 1) % 6]
		person(s, Vector2(0.4 + 0.78 * float(k), 5.35 + 0.08 * float(k % 2)), 0.80, c, INK, Props.CLOTHS[(k * 3 + 2) % 6], Vector2(0.18, -0.38))


static func _storm(s: Shape) -> void:
	for layer: int in 3:
		var tone: Color = [Color("#C9784E"), Color("#9C4E40"), Color("#5F2A34")][layer]
		var edge: float = 5.0 - 1.35 * float(layer)
		var points: PackedVector2Array = PackedVector2Array([Vector2(-0.2, -0.2)])
		for k: int in 61:
			var y: float = -0.2 + 6.4 * float(k) / 60.0
			points.append(Vector2(edge - 0.056 * y * y + 0.30 * absf(sin(y * 1.9 + float(layer) * 1.3)) + 0.10 * absf(sin(y * 4.7 + float(layer))), y))
		points.append(Vector2(-0.2, 6.2))
		s.poly(points, tone, tone.darkened(0.2))
	for k: int in 10:
		var y: float = 0.7 + 0.45 * float(k)
		s.limb(Vector2(4.6 + 0.6 * float(k % 3), y), Vector2(6.0 + 0.8 * float(k % 4), y - 0.05), 0.012, 0.012, Color("#FFE3B0", 0.6))


static func _lake(s: Shape) -> void:
	s.rect(-0.1, 4.05, WIDE + 0.2, 2.1, Color("#4A4A86"), Color("#20264F"))
	for k: int in 7:
		var w: float = 0.75 - 0.08 * float(k)
		s.limb(Vector2(7.2 - w, 4.25 + 0.22 * float(k)), Vector2(7.2 + w, 4.25 + 0.22 * float(k)), 0.035, 0.035, Color("#FFF0C8", 0.65))
	house(s, 4.5, 4.35, 1.3, 0.8, Color("#C9B8D8"), 3, true)
	Props.chhatri(s, Vector2(4.35, 3.56), 0.13, Color("#C9B8D8"), Color("#7D6D9C"), Color("#E9DCEF"))
	Props.chhatri(s, Vector2(5.95, 3.56), 0.13, Color("#C9B8D8"), Color("#7D6D9C"), Color("#E9DCEF"))
	s.poly(PackedVector2Array([Vector2(-0.1, 4.75), Vector2(1.8, 4.7), Vector2(3.6, 5.0), Vector2(5.0, 5.6), Vector2(5.4, 6.1), Vector2(-0.1, 6.1)]), Color("#3A3566"), Color("#1C1B40"))
	mira(s, Vector2(2.55, 4.88), 1.35, Vector2(0.36, -0.42))


# --------------------------------------------------------------- the map

## The sheet of old paper, 10 by 6 units, with a few ink dunes.
static func paper(spots: PackedVector2Array) -> ArrayMesh:
	var s: Shape = Shape.new()
	var edge: PackedVector2Array = PackedVector2Array()
	for k: int in 72:
		var t: float = float(k) / 18.0
		var side: int = int(t)
		var f: float = t - float(side)
		var p: Vector2 = [Vector2(f * 10.0, 0), Vector2(10.0, f * 6.0), Vector2(10.0 - f * 10.0, 6.0), Vector2(0, 6.0 - f * 6.0)][side]
		edge.append(p + Vector2(sin(float(k) * 2.3), cos(float(k) * 3.1)) * 0.05)
	s.poly(edge, Color("#F6E3BC"), Color("#E9C993"))
	var line: Color = Color("#B9824F", 0.55)
	for k: int in 17:
		var at: Vector2 = Vector2(0.9 + fposmod(float(k) * 2.93, 8.4), 0.7 + fposmod(float(k) * 1.61, 4.8))
		var free: bool = true
		for spot: Vector2 in spots:
			free = free and absf(at.x - spot.x) + absf(at.y + 0.2 - spot.y) > 1.45
		if not free:
			continue
		for j: int in 2:
			var arc: PackedVector2Array = PackedVector2Array()
			for i: int in 11:
				var t: float = float(i) / 10.0
				arc.append(at + Vector2(0.24 * float(j), 0.09 * float(j)) + Vector2(-0.36 + 0.72 * t, -0.17 * sin(t * PI)) * (1.0 - 0.25 * float(j)))
			s.stroke(arc, 0.032, 0.032, line)
	# A compass that is a kite.
	var c: Vector2 = Vector2(9.25, 5.2)
	s.poly(PackedVector2Array([c + Vector2(0, -0.42), c + Vector2(0.20, 0), c + Vector2(0, 0.34), c + Vector2(-0.20, 0)]), Color("#B5533C"))
	s.poly(PackedVector2Array([c + Vector2(0, -0.42), c + Vector2(0.20, 0), c]), Color("#F6E3BC"))
	s.poly(PackedVector2Array([c + Vector2(0, 0.34), c + Vector2(-0.20, 0), c]), Color("#F6E3BC"))
	return s.build()


## Short strokes of ink from one place to the next.
static func trail(from: Vector2, to: Vector2, bow: float, tone: Color) -> ArrayMesh:
	var s: Shape = Shape.new()
	var steps: int = maxi(int(from.distance_to(to) / 0.13), 6)
	var side: Vector2 = (to - from).orthogonal() * bow
	for k: int in range(2, steps - 1, 2):
		var p: PackedVector2Array = PackedVector2Array()
		for j: int in 2:
			var t: float = float(k + j) / float(steps)
			p.append(from.lerp(to, t) + side * 4.0 * t * (1.0 - t))
		s.limb(p[0], p[1], 0.035, 0.035, tone)
	return s.build()


## A small sign for each place, about one unit wide, standing on 0, 0.
static func sign_of(place: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	match place:
		0:
			house(s, -0.42, 0.3, 0.84, 0.62, Color("#E0A877"), 2)
			s.poly(PackedVector2Array([Vector2(0.1, -0.75), Vector2(0.26, -0.56), Vector2(0.1, -0.38), Vector2(-0.06, -0.56)]), Props.CRIMSON)
		1:
			house(s, -0.55, 0.3, 0.42, 0.65, Scenery.BLUES[0], 1)
			house(s, -0.16, 0.3, 0.40, 0.95, Scenery.BLUES[2], 1, true)
			house(s, 0.21, 0.3, 0.38, 0.55, Scenery.BLUES[1], 1)
		2:
			_tent(s, -0.33, 0.3, 0.75, Props.CRIMSON)
			small_camel(s, Vector2(0.32, 0.3), 0.52, Color("#C08850"), Props.INDIGO)
		3:
			for k: int in 4:
				var w: float = 0.60 - 0.13 * float(k)
				s.rect(-w, -0.32 + 0.16 * float(k), w * 2.0, 0.17, Color("#D49A6A").darkened(0.12 * float(k)))
			s.rect(-0.16, 0.24, 0.32, 0.10, Color("#2F8F96"))
			Props.chhatri(s, Vector2(-0.42, -0.32), 0.15, Color("#E8C394"), Color("#A8704F"), Color("#F6E0C0"))
		4:
			s.rect(-0.62, -0.05, 0.26, 0.4, Color("#A55C41"))
			s.rect(0.36, -0.05, 0.26, 0.4, Color("#A55C41"))
			s.stroke(PackedVector2Array([Vector2(-0.4, -0.05), Vector2(-0.15, 0.07), Vector2(0.15, 0.07), Vector2(0.4, -0.05)]), 0.08, 0.08, Color("#6B3F31"))
			s.stroke(PackedVector2Array([Vector2(-0.4, -0.42), Vector2(-0.15, -0.24), Vector2(0.15, -0.24), Vector2(0.4, -0.42)]), 0.035, 0.035, Color("#6B3F31"))
			for x: float in [-0.42, 0.42]:
				s.rect(x - 0.05, -0.55, 0.10, 0.55, Color("#B5533C"))
		5:
			for k: int in 3:
				var at: Vector2 = Vector2(-0.38 + 0.38 * float(k), [-0.15, -0.5, -0.08][k])
				s.limb(at, Vector2(0.0, 0.34), 0.012, 0.012, INK)
				s.poly(PackedVector2Array([at + Vector2(0, -0.22), at + Vector2(0.19, 0), at + Vector2(0, 0.2), at + Vector2(-0.19, 0)]), Props.CLOTHS[[0, 2, 4][k]])
		6:
			for k: int in 4:
				var w: float = 0.55 - 0.11 * float(k)
				s.stroke(PackedVector2Array([Vector2(-w, -0.45 + 0.21 * float(k)), Vector2(0, -0.36 + 0.21 * float(k)), Vector2(w, -0.47 + 0.21 * float(k))]), 0.15, 0.10, Color("#A9553F").lightened(0.08 * float(k)))
		7:
			s.ellipse(Vector2(0, 0.16), 0.62, 0.20, Color("#3F5FA8"), Color("#2C3F7E"), 0.0, 24)
			s.ellipse(Vector2(0.08, -0.34), 0.25, 0.25, Color("#D9A441"), Color.TRANSPARENT, 0.0, 20)
			s.limb(Vector2(-0.16, 0.16), Vector2(0.24, 0.16), 0.02, 0.02, Color("#FFF0C8"))
	return s.build()


## The golden kite with its two long ribbons, about 2 units across.
static func golden(entry: Dictionary) -> ArrayMesh:
	var s: Shape = Shape.new()
	for side: float in [-1.0, 1.0]:
		s.sway = 3
		s.stroke(PackedVector2Array([Vector2(0.05 * side, 0.85), Vector2(0.35 * side, 1.4), Vector2(0.10 * side, 1.9), Vector2(0.45 * side, 2.5)]), 0.16, 0.04, Color("#B5391F") if side < 0.0 else Color("#FFE08A"))
	s.sway = 0
	var mesh: ArrayMesh = s.build()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, KiteView.draw_kite(entry).surface_get_arrays(0))
	return mesh


## Two tall poles with a garland: here a new place begins.
static func gate() -> ArrayMesh:
	var s: Shape = Shape.new()
	for x: float in [-3.4, 3.4]:
		s.limb(Vector2(x, 1.0), Vector2(x, -8.4), 0.20, 0.15, Props.WOOD, Props.WOOD.darkened(0.2))
		for k: int in 5:
			s.rect(x - 0.2, -7.4 + 1.5 * float(k), 0.4, 0.5, Props.CRIMSON if k % 2 == 0 else Props.CREAM)
		s.ellipse(Vector2(x, -8.5), 0.30, 0.30, Props.MARIGOLD)
		s.sway = 4
		s.poly(PackedVector2Array([Vector2(x, -8.3), Vector2(x + 2.0, -7.8), Vector2(x, -7.2)]), Color("#F0A81E"))
		s.sway = 0
	var line: PackedVector2Array = PackedVector2Array()
	for k: int in 17:
		var t: float = float(k) / 16.0
		line.append(Vector2(lerpf(-3.4, 3.4, t), -6.9 + 4.6 * t * (1.0 - t)))
	s.stroke(line, 0.07, 0.07, Props.WOOD)
	for k: int in 16:
		var p: Vector2 = line[k].lerp(line[k + 1], 0.5)
		s.ellipse(p, 0.24, 0.24, Props.MARIGOLD if k % 2 == 0 else Color("#D8433F"), Color.TRANSPARENT, 0.0, 12)
		if k % 3 == 1:
			s.point_sway = PackedInt32Array([0, 0, 2])
			s.poly(PackedVector2Array([p + Vector2(-0.3, 0.1), p + Vector2(0.3, 0.1), p + Vector2(0, 0.95)]), Props.CLOTHS[k % 6])
	return s.build()
