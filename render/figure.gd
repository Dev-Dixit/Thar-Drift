class_name Figure
extends RefCounted
## Draws the riders: about six heads tall, each with her own body, clothes and
## face. Everything belongs to one bone, so a figure is a single draw call.
## Limbs lie along +x from their joint. Chest and head stand on their joint.

enum Bone {
	BOARD, THIGH_B, SHIN_B, FOOT_B, THIGH_F, SHIN_F, FOOT_F, HIPS, CHEST, HEAD,
	UPPER_B, LOWER_B, HAND_B, UPPER_F, LOWER_F, HAND_F,
	HAIR_A, HAIR_B, HAIR_C, HAIR_D, CLOTH_A, CLOTH_B, CLOTH_C, PANEL_B, PANEL_F, LOAD,
	EYES, PUPILS, SHUT, HAPPY, SPIRAL, BROW_N, BROW_F, SMILE, OPEN, GRIM,
}

const INK: Color = Color("#2B1626")
const WHITE: Color = Color("#FFF8EC")
const GOLD: Color = Color("#F4B43C")
## Where the parts of the face sit on the head.
const EYE_N: Vector2 = Vector2(0.078, -0.262)
const EYE_F: Vector2 = Vector2(0.172, -0.266)
const MOUTH: Vector2 = Vector2(0.140, -0.135)

var skin: Color
var top: Color
var trim: Color
var legs: Color
var hair: Color
var wood: Color
var kind: String
var build: Dictionary
var s: Shape = Shape.new()


static func draw(entry: Dictionary) -> ArrayMesh:
	var f: Figure = Figure.new()
	f.skin = Color(String(entry["skin"]))
	f.top = Color(String(entry["top"]))
	f.trim = Color(String(entry["trim"]))
	f.legs = Color(String(entry["legs"]))
	f.hair = Color(String(entry["hair"]))
	f.wood = Color(String(entry["board"]))
	f.kind = entry["head"]
	f.build = entry["build"]
	f._all()
	return f.s.build()


func size(key: String) -> float:
	return float(build[key])


## A closed, soft outline through these points.
func blob(points: PackedVector2Array, color: Color, low: Color = Color.TRANSPARENT, steps: int = 4) -> void:
	s.poly(smooth(points, steps), color, low)


static func smooth(points: PackedVector2Array, steps: int = 4) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = points.size()
	for i: int in n:
		var a: Vector2 = points[(i + n - 1) % n]
		var b: Vector2 = points[i]
		var c: Vector2 = points[(i + 1) % n]
		var d: Vector2 = points[(i + 2) % n]
		for k: int in steps:
			var t: float = float(k) / float(steps)
			out.append(b.cubic_interpolate(c, a, d, t))
	return out


## A line through these points, curved.
func line(points: PackedVector2Array, w0: float, w1: float, color: Color) -> void:
	var out: PackedVector2Array = PackedVector2Array()
	var n: int = points.size()
	for i: int in n - 1:
		var a: Vector2 = points[maxi(i - 1, 0)]
		var d: Vector2 = points[mini(i + 2, n - 1)]
		for k: int in 4:
			out.append(points[i].cubic_interpolate(points[i + 1], a, d, float(k) / 4.0))
	out.append(points[n - 1])
	s.stroke(out, w0, w1, color)


func dot(at: Vector2, r: float, color: Color) -> void:
	s.ellipse(at, r, r, color, Color.TRANSPARENT, 0.0, 8 if r < 0.03 else 12)


func _all() -> void:
	_cloth_and_hair()
	_arm(Bone.UPPER_B, Bone.LOWER_B, Bone.HAND_B, true)
	_load()
	_leg(Bone.THIGH_B, Bone.SHIN_B, true)
	_board()
	_foot(Bone.FOOT_B, true)
	_leg(Bone.THIGH_F, Bone.SHIN_F, false)
	_foot(Bone.FOOT_F, false)
	_body()
	_head()
	_arm(Bone.UPPER_F, Bone.LOWER_F, Bone.HAND_F, false)


func _board() -> void:
	# Carved wood, long and thin, curled up at the nose, with brass and thread.
	s.tag = Bone.BOARD
	var deck: PackedVector2Array = PackedVector2Array()
	for k: int in 21:
		var t: float = float(k) / 20.0
		deck.append(Vector2(lerpf(-1.22, 1.34, t), -0.075 - 0.34 * pow(maxf(t - 0.80, 0.0) * 5.0, 2.2) - 0.15 * pow(maxf(0.14 - t, 0.0) * 7.1, 2.0)))
	s.stroke(deck, 0.135, 0.095, wood.darkened(0.25))
	for k: int in deck.size():
		deck[k] += Vector2(0, -0.022)
	s.stroke(deck, 0.09, 0.07, wood)
	s.stroke(PackedVector2Array([Vector2(-0.95, -0.118), Vector2(0.0, -0.118), Vector2(0.86, -0.118)]), 0.022, 0.022, wood.lightened(0.28))
	for k: int in 7:
		var x: float = -0.84 + 0.27 * float(k)
		s.poly(PackedVector2Array([Vector2(x, -0.045), Vector2(x + 0.055, -0.085), Vector2(x + 0.11, -0.045), Vector2(x + 0.055, -0.02)]), trim)
	line(PackedVector2Array([Vector2(1.27, -0.40), Vector2(1.36, -0.47), Vector2(1.33, -0.55), Vector2(1.25, -0.53)]), 0.075, 0.04, wood)
	dot(Vector2(1.285, -0.505), 0.035, GOLD)


func _leg(thigh: int, shin: int, far: bool) -> void:
	var tone: Color = legs.darkened(0.26) if far else legs
	var r: float = size("leg")
	var long_a: float = size("thigh")
	var long_b: float = size("shin")
	s.tag = thigh
	if kind == "turban":
		# A dhoti: wide cloth that gathers below the knee.
		s.limb(Vector2(-0.02, 0), Vector2(long_a, 0), r * 1.25, r * 1.22, tone, tone.darkened(0.10))
		s.tag = shin
		blob(PackedVector2Array([Vector2(-0.10, -r * 1.05), Vector2(0.14, -r * 1.35), Vector2(0.34, -r * 0.75), Vector2(0.37, r * 0.7), Vector2(0.16, r * 1.5), Vector2(-0.10, r * 1.1)]), tone, tone.darkened(0.10))
		s.limb(Vector2(0.28, 0), Vector2(long_b, 0), r * 0.52, r * 0.40, skin.darkened(0.2 if far else 0.0))
		if not far:
			for k: int in 3:
				line(PackedVector2Array([Vector2(-0.02 + 0.08 * float(k), -r * 0.9), Vector2(0.10 + 0.08 * float(k), 0.0), Vector2(0.24 + 0.04 * float(k), r * 0.6)]), 0.018, 0.010, tone.darkened(0.22))
		return
	s.limb(Vector2.ZERO, Vector2(long_a, 0), r * 1.12, r * 0.80, tone, tone.darkened(0.08))
	s.tag = shin
	if kind == "shawl":
		# Short, sturdy calves below a wide skirt.
		s.limb(Vector2.ZERO, Vector2(long_b, 0), r * 0.80, r * 0.56, tone)
		s.stroke(PackedVector2Array([Vector2(long_b - 0.05, -r * 0.62), Vector2(long_b - 0.035, 0.0), Vector2(long_b - 0.05, r * 0.62)]), 0.035, 0.035, GOLD)
		return
	# The calf is fuller at the back than the shin in front.
	blob(PackedVector2Array([Vector2(-0.05, -r * 0.62), Vector2(0.05, -r * 0.80), Vector2(long_b * 0.55, -r * 0.52), Vector2(long_b, -r * 0.42), Vector2(long_b + 0.03, 0.0),
		Vector2(long_b, r * 0.42), Vector2(long_b * 0.62, r * 0.66), Vector2(long_b * 0.28, r * 1.0), Vector2(0.0, r * 0.78), Vector2(-0.08, 0.0)]), tone, tone.darkened(0.06))
	if far:
		return
	if kind == "braid":
		# Churidar: the long trousers fold above the ankle.
		for k: int in 4:
			var x: float = long_b - 0.03 - 0.055 * float(k)
			line(PackedVector2Array([Vector2(x + 0.02, -r * 0.45), Vector2(x - 0.005, 0.0), Vector2(x + 0.02, r * 0.48)]), 0.014, 0.014, tone.darkened(0.20))
	else:
		line(PackedVector2Array([Vector2(0.04, r * 0.4), Vector2(long_b * 0.5, r * 0.3), Vector2(long_b - 0.04, 0.0)]), 0.016, 0.010, tone.lightened(0.16))
		s.stroke(PackedVector2Array([Vector2(long_b - 0.09, -r * 0.44), Vector2(long_b - 0.085, 0.0), Vector2(long_b - 0.09, r * 0.46)]), 0.045, 0.045, trim)


func _foot(bone: int, far: bool) -> void:
	# The ankle is the joint. The sole is 0.085 below it.
	s.tag = bone
	var dark: float = 0.28 if far else 0.0
	if kind == "shawl" or kind == "turban":
		# Bare feet with toes; Dadi wears a silver anklet.
		var tone: Color = skin.darkened(dark)
		blob(PackedVector2Array([Vector2(-0.075, -0.03), Vector2(0.03, -0.06), Vector2(0.13, -0.005), Vector2(0.215, 0.035), Vector2(0.225, 0.075), Vector2(0.12, 0.085), Vector2(-0.07, 0.085), Vector2(-0.105, 0.04)]), tone)
		if not far:
			for k: int in 3:
				line(PackedVector2Array([Vector2(0.155 + 0.026 * float(k), 0.05), Vector2(0.165 + 0.026 * float(k), 0.078)]), 0.008, 0.008, tone.darkened(0.3))
		return
	# Mojari: a leather shoe with a curled toe and gold thread.
	var leather: Color = (trim if kind == "bun" else Color("#B8432F")).darkened(dark)
	blob(PackedVector2Array([Vector2(-0.085, -0.02), Vector2(0.02, -0.035), Vector2(0.11, 0.005), Vector2(0.20, 0.03), Vector2(0.262, -0.01), Vector2(0.285, 0.005), Vector2(0.25, 0.065), Vector2(0.14, 0.085), Vector2(-0.08, 0.085), Vector2(-0.11, 0.03)]), leather, leather.darkened(0.15))
	if not far:
		line(PackedVector2Array([Vector2(0.015, -0.02), Vector2(0.10, 0.02), Vector2(0.21, 0.045)]), 0.014, 0.012, GOLD)


func _arm(upper: int, lower: int, hand: int, far: bool) -> void:
	var dark: float = 0.26 if far else 0.0
	var r: float = size("arm")
	var long_a: float = size("upper")
	var long_b: float = size("lower")
	var sleeve: Color = top.lightened(0.05).darkened(dark)
	var bare: Color = skin.darkened(dark)
	s.tag = lower
	if kind == "bun":
		# A long wide sleeve.
		blob(PackedVector2Array([Vector2(-0.05, -r * 0.8), Vector2(long_b * 0.5, -r * 0.9), Vector2(long_b * 0.86, -r * 1.05), Vector2(long_b * 0.88, r * 1.5), Vector2(long_b * 0.4, r * 1.15), Vector2(-0.05, r * 0.9)]), sleeve)
		s.stroke(PackedVector2Array([Vector2(long_b * 0.86, -r * 1.0), Vector2(long_b * 0.885, 0.0), Vector2(long_b * 0.86, r * 1.4)]), 0.04, 0.04, trim.darkened(dark))
	else:
		s.limb(Vector2.ZERO, Vector2(long_b, 0), r * 0.82, r * 0.60, bare, bare.darkened(0.08))
	s.tag = upper
	if kind == "turban":
		# A short wide sleeve and a strong arm.
		s.limb(Vector2.ZERO, Vector2(long_a, 0), r * 1.0, r * 0.88, bare, bare.darkened(0.08))
		s.limb(Vector2.ZERO, Vector2(long_a * 0.55, 0), r * 1.35, r * 1.28, Color("#F7EBD3").darkened(dark), Color("#E3CFAE").darkened(dark))
	else:
		s.limb(Vector2.ZERO, Vector2(long_a, 0), r * 1.12, r * 0.92, sleeve, sleeve.darkened(0.10))
	if not far and kind != "turban":
		line(PackedVector2Array([Vector2(0.05, r * 0.6), Vector2(long_a * 0.5, r * 0.35), Vector2(long_a * 0.9, r * 0.6)]), 0.016, 0.010, sleeve.darkened(0.22))
	if kind == "braid" or kind == "shawl":
		s.stroke(PackedVector2Array([Vector2(long_a - 0.05, -r * 0.92), Vector2(long_a - 0.035, 0.0), Vector2(long_a - 0.05, r * 0.92)]), 0.036, 0.036, trim.darkened(dark))
	s.tag = lower
	if kind == "braid":
		# Bangles, more than her mother likes.
		for k: int in 4:
			var x: float = long_b - 0.02 - 0.036 * float(k)
			s.stroke(PackedVector2Array([Vector2(x, -r * 0.80), Vector2(x + 0.010, 0.0), Vector2(x, r * 0.80)]), 0.022, 0.022, ([GOLD, Color("#D8433F")][k % 2] as Color).darkened(dark))
	elif kind == "turban":
		s.stroke(PackedVector2Array([Vector2(long_b - 0.05, -r * 0.8), Vector2(long_b - 0.035, 0.0), Vector2(long_b - 0.05, r * 0.8)]), 0.05, 0.05, GOLD.darkened(dark + 0.1))
	elif kind == "shawl":
		for k: int in 2:
			s.stroke(PackedVector2Array([Vector2(long_b - 0.03 - 0.045 * float(k), -r * 0.75), Vector2(long_b - 0.02 - 0.045 * float(k), 0.0), Vector2(long_b - 0.03 - 0.045 * float(k), r * 0.75)]), 0.026, 0.026, Color("#D9D6E2").darkened(dark))
	# A hand with a thumb and fingers that curl a little.
	s.tag = hand
	var big: float = r / 0.066
	s.limb(Vector2(0.02, -0.022) * big, Vector2(0.085, -0.062) * big, 0.019 * big, 0.015 * big, bare)
	blob(PackedVector2Array([Vector2(-0.02, -0.036) * big, Vector2(0.05, -0.044) * big, Vector2(0.105, -0.030) * big, Vector2(0.148, -0.004) * big, Vector2(0.140, 0.026) * big, Vector2(0.085, 0.046) * big, Vector2(0.02, 0.042) * big, Vector2(-0.025, 0.03) * big]), bare, bare.darkened(0.06))
	if not far:
		for k: int in 2:
			line(PackedVector2Array([Vector2(0.082, -0.012 + 0.026 * float(k)) * big, Vector2(0.135, -0.002 + 0.020 * float(k)) * big]), 0.007, 0.007, bare.darkened(0.28))


func _body() -> void:
	var w: float = size("waist")
	var c: float = size("chest")
	var h: float = size("hips")
	var up: float = -size("spine")
	var belly: float = size("belly")
	var low: float = size("panel")
	var side: float = size("flare")
	# The lower half of the clothes: a panel for each leg, so cloth follows knees.
	for far: bool in [true, false] as Array[bool]:
		s.tag = Bone.PANEL_B if far else Bone.PANEL_F
		var cloth: Color = _panel_color()
		if far:
			cloth = cloth.darkened(0.13)
		if low > 0.0:
			blob(PackedVector2Array([Vector2(-0.10, -h * 0.92), Vector2(low * 0.5, -h - side * 0.45), Vector2(low, -h - side), Vector2(low + 0.03, 0.0), Vector2(low, h + side), Vector2(low * 0.5, h + side * 0.45), Vector2(-0.10, h * 0.92)]), cloth, cloth.darkened(0.06))
			var hem: PackedVector2Array = PackedVector2Array([Vector2(low - 0.03, -h - side * 0.93), Vector2(low - 0.002, 0.0), Vector2(low - 0.03, h + side * 0.93)])
			line(hem, 0.052, 0.052, trim if kind != "shawl" else GOLD)
			if not far:
				_panel_pattern(low, h, side)
				for k: int in 3:
					var y: float = (-0.55 + 0.55 * float(k)) * h
					line(PackedVector2Array([Vector2(0.06, y * 0.6), Vector2(low * 0.5, y * 1.05), Vector2(low - 0.09, y * 1.3)]), 0.010, 0.020, cloth.darkened(0.16))
	s.tag = Bone.HIPS
	s.ellipse(Vector2(0, -0.01), h * 1.02, h * 0.82, _panel_color())
	s.tag = Bone.CHEST
	var cloth_top: Color = top
	if kind == "turban":
		cloth_top = Color("#F7EBD3")
	blob(PackedVector2Array([Vector2(-h * 0.94, 0.05), Vector2(-w * 1.02, up * 0.30), Vector2(-c * 1.02, up * 0.68), Vector2(-c * 0.80, up * 0.95), Vector2(-0.05, up * 1.03), Vector2(0.09, up * 1.02),
		Vector2(c * 0.84, up * 0.92), Vector2(c * 1.0, up * 0.66), Vector2(w * 1.02 + belly, up * 0.30), Vector2(h * 0.94 + belly * 0.7, 0.05), Vector2(0.0, 0.10)]), cloth_top.lightened(0.04), cloth_top.darkened(0.08))
	match kind:
		"braid":
			_mira_body(w, c, h, up)
		"turban":
			_kabir_body(w, c, h, up, belly)
		"bun":
			_tara_body(w, c, h, up)
		"shawl":
			_dadi_body(w, c, h, up)


func _panel_color() -> Color:
	return legs if kind == "shawl" else Color("#F7EBD3") if kind == "turban" else top


func _panel_pattern(low: float, h: float, side: float) -> void:
	match kind:
		"braid":
			# Little mirrors above the hem.
			for k: int in 5:
				dot(Vector2(low - 0.085, (-0.80 + 0.40 * float(k)) * (h + side * 0.8)), 0.019, WHITE)
		"bun":
			for at: Vector2 in [Vector2(0.18, -0.08), Vector2(0.32, 0.07), Vector2(0.44, -0.10), Vector2(0.55, 0.04), Vector2(0.62, -0.13)] as Array[Vector2]:
				star(at * Vector2(low / 0.7, 1.0), 0.030)
		"shawl":
			for row: int in 2:
				for k: int in 6:
					var at: Vector2 = Vector2(low - 0.10 - 0.10 * float(row), (-0.85 + 0.34 * float(k)) * (h + side * (0.85 - 0.2 * float(row))))
					s.poly(PackedVector2Array([at + Vector2(-0.032, 0), at + Vector2(0, -0.026), at + Vector2(0.032, 0), at + Vector2(0, 0.026)]), GOLD if row == 0 else trim)


func star(at: Vector2, r: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in 8:
		points.append(at + Vector2.from_angle(TAU * float(k) / 8.0) * (r if k % 2 == 0 else r * 0.36))
	s.poly(points, Color("#FFE7A8"))


func _mira_body(w: float, c: float, h: float, up: float) -> void:
	# Embroidered yoke, button line, sash and the scarf across her chest.
	line(PackedVector2Array([Vector2(0.09, up * 0.98), Vector2(0.10, up * 0.70), Vector2(0.07, up * 0.42)]), 0.035, 0.022, trim)
	for k: int in 3:
		dot(Vector2(0.10, up * (0.86 - 0.14 * float(k))), 0.012, INK)
	line(PackedVector2Array([Vector2(-w * 1.05, up * 0.18), Vector2(0.0, up * 0.13), Vector2(w * 1.12, up * 0.18)]), 0.085, 0.085, Color("#D8433F"))
	line(PackedVector2Array([Vector2(-w * 1.05, up * 0.20), Vector2(0.0, up * 0.15), Vector2(w * 1.12, up * 0.20)]), 0.016, 0.016, GOLD)
	blob(PackedVector2Array([Vector2(-c * 0.98, up * 0.72), Vector2(-c * 0.55, up * 1.03), Vector2(0.02, up * 1.09), Vector2(0.14, up * 1.0), Vector2(0.06, up * 0.87), Vector2(-c * 0.35, up * 0.80), Vector2(-c * 0.92, up * 0.56)]), Color("#E8603C"), Color("#C9402F"))
	line(PackedVector2Array([Vector2(-c * 0.85, up * 0.68), Vector2(-c * 0.35, up * 0.90), Vector2(0.10, up * 0.98)]), 0.016, 0.016, Color("#FFC36A"))
	_patch_strap(c, h, up)


## The strap of her bag, from the shoulder to the hip.
func _patch_strap(c: float, h: float, up: float) -> void:
	line(PackedVector2Array([Vector2(c * 0.70, up * 0.90), Vector2(0.02, up * 0.50), Vector2(-h * 0.95, up * 0.02)]), 0.034, 0.034, Color("#7A4A2E"))


func _kabir_body(w: float, c: float, h: float, up: float, belly: float) -> void:
	# An open waistcoat over his shirt, a wide sash, and the strap of the drum.
	var vest: Color = top
	blob(PackedVector2Array([Vector2(-h * 1.0, 0.0), Vector2(-w * 1.10, up * 0.32), Vector2(-c * 1.07, up * 0.68), Vector2(-c * 0.84, up * 0.97), Vector2(-0.07, up * 1.03), Vector2(-0.02, up * 0.80), Vector2(0.02, up * 0.45), Vector2(-0.03, up * 0.02)]), vest.lightened(0.04), vest.darkened(0.12))
	blob(PackedVector2Array([Vector2(0.12, up * 1.0), Vector2(c * 0.88, up * 0.92), Vector2(c * 1.05, up * 0.66), Vector2(w * 1.05 + belly, up * 0.34), Vector2(h + belly * 0.8, up * 0.04), Vector2(c * 0.72, up * 0.10), Vector2(c * 0.62, up * 0.55)]), vest, vest.darkened(0.12))
	line(PackedVector2Array([Vector2(-0.07, up * 1.0), Vector2(-0.01, up * 0.78), Vector2(0.03, up * 0.45), Vector2(-0.02, up * 0.04)]), 0.03, 0.03, GOLD)
	line(PackedVector2Array([Vector2(0.13, up * 0.98), Vector2(c * 0.60, up * 0.55), Vector2(c * 0.70, up * 0.10)]), 0.026, 0.026, GOLD)
	line(PackedVector2Array([Vector2(-h * 1.0, up * 0.08), Vector2(0.0, up * 0.0), Vector2(h * 1.0 + belly * 0.8, up * 0.08)]), 0.13, 0.13, hair)
	line(PackedVector2Array([Vector2(-h * 1.0, up * 0.10), Vector2(0.0, up * 0.02), Vector2(h * 1.0 + belly * 0.8, up * 0.10)]), 0.022, 0.022, hair.darkened(0.25))
	line(PackedVector2Array([Vector2(c * 0.78, up * 0.93), Vector2(0.03, up * 0.62), Vector2(-c * 0.96, up * 0.34)]), 0.05, 0.05, Color("#6E3B22"))
	# A string of beads.
	for k: int in 5:
		dot(Vector2(0.0 + 0.036 * float(k), up * (0.93 - 0.05 * sin(PI * float(k) / 4.0))), 0.017, Color("#2F6F62"))


func _tara_body(w: float, c: float, h: float, up: float) -> void:
	line(PackedVector2Array([Vector2(0.08, up * 0.98), Vector2(0.085, up * 0.5), Vector2(0.06, 0.04)]), 0.020, 0.020, trim)
	for at: Vector2 in [Vector2(-0.07, 0.72), Vector2(-0.02, 0.48), Vector2(-0.09, 0.28), Vector2(0.12, 0.62)] as Array[Vector2]:
		star(Vector2(at.x, up * at.y), 0.026)
	line(PackedVector2Array([Vector2(-w * 1.03, up * 0.22), Vector2(0.0, up * 0.18), Vector2(w * 1.05, up * 0.22)]), 0.045, 0.045, trim)
	# A high collar and a long scarf wound twice.
	blob(PackedVector2Array([Vector2(-c * 0.62, up * 0.93), Vector2(-0.06, up * 1.12), Vector2(0.12, up * 1.11), Vector2(c * 0.72, up * 0.95), Vector2(0.09, up * 0.88), Vector2(-0.05, up * 0.87)]), trim, trim.darkened(0.12))
	line(PackedVector2Array([Vector2(-c * 0.52, up * 0.96), Vector2(0.0, up * 1.01), Vector2(c * 0.62, up * 0.97)]), 0.014, 0.014, trim.darkened(0.25))
	line(PackedVector2Array([Vector2(-c * 0.9, up * 0.30), Vector2(0.0, up * 0.62), Vector2(c * 0.72, up * 0.90)]), 0.028, 0.028, Color("#7A4A2E"))
	s.ellipse(Vector2(h * 0.4, up * 0.12), 0.02, 0.02, GOLD)


func _dadi_body(w: float, c: float, h: float, up: float) -> void:
	# The shawl lies around her like a small hill.
	line(PackedVector2Array([Vector2(-w * 1.05, up * 0.16), Vector2(0.0, up * 0.10), Vector2(w * 1.12, up * 0.16)]), 0.09, 0.09, GOLD.darkened(0.1))
	blob(PackedVector2Array([Vector2(-h * 1.35, up * 0.06), Vector2(-c * 1.38, up * 0.45), Vector2(-c * 1.12, up * 0.92), Vector2(-0.06, up * 1.14), Vector2(0.12, up * 1.10), Vector2(c * 1.0, up * 0.86), Vector2(c * 1.08, up * 0.60),
		Vector2(c * 0.55, up * 0.46), Vector2(0.0, up * 0.34), Vector2(-c * 0.6, up * 0.12)]), trim, trim.darkened(0.16))
	line(PackedVector2Array([Vector2(-h * 1.28, up * 0.10), Vector2(-c * 0.55, up * 0.17), Vector2(0.02, up * 0.39), Vector2(c * 0.55, up * 0.50), Vector2(c * 1.05, up * 0.63)]), 0.045, 0.045, top)
	for k: int in 5:
		dot(Vector2(lerpf(-h * 1.0, c * 0.7, float(k) / 4.0), up * lerpf(0.24, 0.66, float(k) / 4.0)), 0.021, Color("#4C4A86"))
	line(PackedVector2Array([Vector2(-c * 0.95, up * 0.85), Vector2(-c * 0.8, up * 0.5), Vector2(-c * 0.95, up * 0.22)]), 0.012, 0.018, trim.darkened(0.22))
	line(PackedVector2Array([Vector2(-c * 0.35, up * 0.98), Vector2(-c * 0.25, up * 0.65), Vector2(-c * 0.4, up * 0.33)]), 0.012, 0.018, trim.darkened(0.22))


## What she carries on her back.
func _load() -> void:
	s.tag = Bone.LOAD
	match kind:
		"braid":
			# The patched bag of a kite maker, with sticks and a spool in it.
			for k: int in 3:
				line(PackedVector2Array([Vector2(-0.07 + 0.05 * float(k), 0.0), Vector2(-0.12 + 0.06 * float(k), -0.24 - 0.03 * float(k))]), 0.018, 0.014, Color("#E9C48E"))
			s.poly(PackedVector2Array([Vector2(-0.16, -0.16), Vector2(-0.05, -0.23), Vector2(0.02, -0.12), Vector2(-0.08, -0.04)]), Color("#D8433F"))
			blob(PackedVector2Array([Vector2(-0.17, -0.08), Vector2(0.10, -0.10), Vector2(0.17, 0.10), Vector2(0.11, 0.24), Vector2(-0.13, 0.25), Vector2(-0.21, 0.10)]), Color("#B9783F"), Color("#8E5630"))
			s.poly(PackedVector2Array([Vector2(-0.13, 0.05), Vector2(-0.01, 0.03), Vector2(0.01, 0.15), Vector2(-0.11, 0.17)]), Color("#2BA09A"))
			s.poly(PackedVector2Array([Vector2(0.03, 0.09), Vector2(0.12, 0.10), Vector2(0.10, 0.20), Vector2(0.02, 0.19)]), Color("#F4A02C"))
			line(PackedVector2Array([Vector2(-0.18, -0.02), Vector2(-0.02, 0.01), Vector2(0.14, -0.02)]), 0.03, 0.03, Color("#6E3B22"))
		"turban":
			# His dhol, a big barrel drum with ropes.
			blob(PackedVector2Array([Vector2(-0.24, -0.30), Vector2(-0.03, -0.355), Vector2(0.18, -0.30), Vector2(0.18, 0.30), Vector2(-0.03, 0.355), Vector2(-0.24, 0.30)]), Color("#B4552E"), Color("#7F3420"))
			for k: int in 5:
				var y: float = -0.24 + 0.12 * float(k)
				line(PackedVector2Array([Vector2(-0.23, y), Vector2(-0.03, y * 1.12 + 0.05), Vector2(0.17, y)]), 0.016, 0.016, Color("#FCE6BE"))
			s.ellipse(Vector2(-0.245, 0.0), 0.062, 0.305, Color("#F3DDB4"), Color("#D9B988"))
			s.ellipse(Vector2(-0.248, 0.0), 0.030, 0.140, Color("#4A2A22"))
			s.stroke(PackedVector2Array([Vector2(0.19, -0.29), Vector2(0.215, 0.0), Vector2(0.19, 0.29)]), 0.045, 0.045, Color("#E8A33B"))
		"bun":
			# The rolled star map, longer than her back.
			s.limb(Vector2(-0.10, 0.36), Vector2(0.10, -0.52), 0.072, 0.072, Color("#EBD3A0"), Color("#C9A66B"))
			s.ellipse(Vector2(0.105, -0.545), 0.066, 0.040, Color("#FFF1CF"), Color.TRANSPARENT, 0.22)
			line(PackedVector2Array([Vector2(0.075, -0.55), Vector2(0.115, -0.558), Vector2(0.125, -0.538), Vector2(0.10, -0.53)]), 0.010, 0.010, Color("#A67F48"))
			for y: float in [-0.30, 0.16] as Array[float]:
				s.stroke(PackedVector2Array([Vector2(-0.075 - y * 0.226, y - 0.016), Vector2(0.075 - y * 0.226, y + 0.016)]), 0.045, 0.045, Color("#C93A4B"))
		"shawl":
			# The walking stick under her arm, pointing at whatever comes.
			line(PackedVector2Array([Vector2(-0.86, 0.10), Vector2(-0.2, 0.02), Vector2(0.62, -0.05)]), 0.045, 0.036, Color("#6B4128"))
			line(PackedVector2Array([Vector2(-0.84, 0.10), Vector2(-0.98, 0.09), Vector2(-1.04, 0.00), Vector2(-0.98, -0.08), Vector2(-0.90, -0.06)]), 0.052, 0.045, Color("#6B4128"))
			s.ellipse(Vector2(0.62, -0.05), 0.030, 0.026, Color("#D9D6E2"))


func _cloth_and_hair() -> void:
	var width: float = 0.0
	match kind:
		"braid":
			for k: int in 3:
				s.tag = Bone.CLOTH_A + k
				width = [0.105, 0.125, 0.145][k]
				var cloth: Color = Color("#E8603C").darkened(0.10)
				s.poly(PackedVector2Array([Vector2(-0.03, -width), Vector2(0.36, -width - 0.015), Vector2(0.36, width + 0.015), Vector2(-0.03, width)]), cloth, cloth.darkened(0.14))
				line(PackedVector2Array([Vector2(-0.02, -width * 0.86), Vector2(0.34, -width * 0.92)]), 0.018, 0.018, GOLD)
				line(PackedVector2Array([Vector2(-0.02, width * 0.2), Vector2(0.34, width * 0.3)]), 0.014, 0.014, cloth.darkened(0.18))
				if k == 2:
					for t: int in 5:
						var y: float = (-0.8 + 0.4 * float(t)) * 0.15
						line(PackedVector2Array([Vector2(0.35, y), Vector2(0.44, y * 1.1)]), 0.020, 0.012, GOLD)
			for k: int in 4:
				s.tag = Bone.HAIR_A + k
				width = 0.078 - 0.010 * float(k)
				# Woven: two rows of strands that cross.
				for j: int in 2:
					s.ellipse(Vector2(0.045 + 0.09 * float(j), -0.016), 0.066, width, hair, Color.TRANSPARENT, 0.45, 12)
					s.ellipse(Vector2(0.080 + 0.09 * float(j), 0.020), 0.062, width * 0.86, hair.lightened(0.10), Color.TRANSPARENT, -0.45, 12)
			s.stroke(PackedVector2Array([Vector2(0.17, -0.05), Vector2(0.18, 0.0), Vector2(0.17, 0.05)]), 0.045, 0.045, GOLD)
			blob(PackedVector2Array([Vector2(0.17, -0.03), Vector2(0.27, -0.065), Vector2(0.36, -0.04), Vector2(0.35, 0.03), Vector2(0.27, 0.065), Vector2(0.17, 0.03)]), Color("#D8433F"), Color("#A62F35"), 3)
		"turban":
			for k: int in 4:
				s.tag = Bone.HAIR_A + k
				width = 0.085 + 0.016 * float(k)
				s.poly(PackedVector2Array([Vector2(-0.03, -width), Vector2(0.24, -width - 0.014), Vector2(0.24, width + 0.014), Vector2(-0.03, width)]), hair.darkened(0.06), hair.darkened(0.22))
				line(PackedVector2Array([Vector2(-0.02, width * 0.25), Vector2(0.23, width * 0.35)]), 0.018, 0.018, Color("#C9402F"))
				if k == 3:
					line(PackedVector2Array([Vector2(0.215, -width), Vector2(0.225, 0.0), Vector2(0.215, width)]), 0.045, 0.045, GOLD)
		"bun":
			for k: int in 3:
				s.tag = Bone.CLOTH_A + k
				width = 0.062 + 0.010 * float(k)
				s.poly(PackedVector2Array([Vector2(-0.03, -width), Vector2(0.28, -width - 0.01), Vector2(0.28, width + 0.01), Vector2(-0.03, width)]), trim.darkened(0.08), trim.darkened(0.22))
				if k == 2:
					for j: int in 2:
						line(PackedVector2Array([Vector2(0.17 + 0.05 * float(j), -width), Vector2(0.17 + 0.05 * float(j), width)]), 0.020, 0.020, WHITE)
		"shawl":
			for k: int in 3:
				s.tag = Bone.CLOTH_A + k
				width = [0.24, 0.22, 0.17][k]
				s.poly(PackedVector2Array([Vector2(-0.05, -width), Vector2(0.24, -width * 0.95), Vector2(0.24, width * 0.95), Vector2(-0.05, width)]), trim.darkened(0.12), trim.darkened(0.24))
				if k == 2:
					line(PackedVector2Array([Vector2(0.19, -width * 0.9), Vector2(0.20, 0.0), Vector2(0.19, width * 0.9)]), 0.05, 0.05, top)
					for j: int in 5:
						line(PackedVector2Array([Vector2(0.23, (-0.8 + 0.4 * float(j)) * width), Vector2(0.31, (-0.85 + 0.42 * float(j)) * width)]), 0.018, 0.010, trim)


func _head() -> void:
	s.tag = Bone.HEAD
	var shade: Color = skin.darkened(0.16)
	if kind == "braid":
		blob(PackedVector2Array([Vector2(-0.10, -0.06), Vector2(-0.20, -0.20), Vector2(-0.19, -0.38), Vector2(-0.06, -0.485), Vector2(0.10, -0.475), Vector2(0.19, -0.37), Vector2(0.05, -0.20)]), hair)
	elif kind == "bun":
		s.ellipse(Vector2(-0.10, -0.535), 0.105, 0.095, hair)
		line(PackedVector2Array([Vector2(-0.24, -0.61), Vector2(-0.08, -0.53), Vector2(0.06, -0.47)]), 0.020, 0.016, GOLD)
		star(Vector2(-0.25, -0.615), 0.045)
		blob(PackedVector2Array([Vector2(-0.09, -0.08), Vector2(-0.18, -0.20), Vector2(-0.18, -0.38), Vector2(-0.06, -0.485), Vector2(0.10, -0.475), Vector2(0.18, -0.37), Vector2(0.05, -0.20)]), hair)
	elif kind == "shawl":
		# The shawl over her silver hair.
		blob(PackedVector2Array([Vector2(-0.20, 0.10), Vector2(-0.245, -0.18), Vector2(-0.215, -0.40), Vector2(-0.07, -0.525), Vector2(0.11, -0.50), Vector2(0.19, -0.39), Vector2(0.10, -0.12), Vector2(0.08, 0.08)]), trim, trim.darkened(0.14))
	else:
		blob(PackedVector2Array([Vector2(-0.10, -0.08), Vector2(-0.18, -0.20), Vector2(-0.15, -0.36), Vector2(0.0, -0.42), Vector2(0.10, -0.30)]), Color("#2B1B26"))
	# Neck, then a face in three-quarter view with a real nose and chin.
	s.limb(Vector2(-0.005, 0.04), Vector2(0.015, -0.12), size("neck"), size("neck") * 0.92, shade)
	var jaw: float = size("jaw")
	blob(PackedVector2Array([Vector2(-0.10, -0.24), Vector2(-0.07, -0.37), Vector2(0.03, -0.435), Vector2(0.15, -0.415), Vector2(0.200, -0.335), Vector2(0.203, -0.270), Vector2(0.212, -0.215), Vector2(0.205, -0.150),
		Vector2(0.165 + jaw * 0.4, -0.075), Vector2(0.10 + jaw * 0.3, -0.045 + jaw * 0.2), Vector2(0.01, -0.075 + jaw * 0.3), Vector2(-0.07 - jaw * 0.3, -0.145)]), skin, skin.darkened(0.07))
	s.ellipse(Vector2(0.045, -0.170), 0.036, 0.024, Color("#D8553F").lerp(skin, 0.62), Color.TRANSPARENT, 0.0, 12)
	# Nose: a small shape of its own with a shadow below.
	var nose: float = size("nose")
	blob(PackedVector2Array([Vector2(0.140, -0.262), Vector2(0.158 + nose * 0.5, -0.215), Vector2(0.172 + nose, -0.188), Vector2(0.150 + nose * 0.6, -0.170), Vector2(0.122, -0.180)]), skin.lightened(0.07), shade, 3)
	# Ear with an earring.
	if kind != "shawl":
		s.ellipse(Vector2(-0.075, -0.225), 0.036, 0.052, skin.darkened(0.05), Color.TRANSPARENT, 0.15, 14)
		s.ellipse(Vector2(-0.072, -0.222), 0.018, 0.030, shade, Color.TRANSPARENT, 0.15, 10)
	match kind:
		"braid":
			dot(Vector2(-0.075, -0.160), 0.022, GOLD)
			blob(PackedVector2Array([Vector2(-0.14, -0.20), Vector2(-0.16, -0.36), Vector2(-0.03, -0.475), Vector2(0.12, -0.46), Vector2(0.205, -0.36), Vector2(0.200, -0.315), Vector2(0.10, -0.385), Vector2(0.0, -0.365), Vector2(-0.055, -0.28), Vector2(-0.075, -0.16)]), hair)
			line(PackedVector2Array([Vector2(-0.06, -0.44), Vector2(0.03, -0.455), Vector2(0.13, -0.42)]), 0.012, 0.010, hair.lightened(0.24))
			# A strand that never stays where it should.
			line(PackedVector2Array([Vector2(0.17, -0.38), Vector2(0.225, -0.33), Vector2(0.215, -0.27)]), 0.018, 0.008, hair)
			# A red thread band with a marigold.
			line(PackedVector2Array([Vector2(-0.175, -0.345), Vector2(-0.05, -0.425), Vector2(0.10, -0.445), Vector2(0.195, -0.385)]), 0.034, 0.030, trim)
			for k: int in 6:
				dot(Vector2(-0.115, -0.335) + Vector2.from_angle(TAU * float(k) / 6.0) * 0.036, 0.026, Color("#FFC24A"))
			dot(Vector2(-0.115, -0.335), 0.022, Color("#D8641F"))
			dot(Vector2(0.142, -0.335), 0.010, Color("#D8433F"))
		"turban":
			_turban()
		"bun":
			blob(PackedVector2Array([Vector2(-0.13, -0.18), Vector2(-0.16, -0.36), Vector2(-0.03, -0.475), Vector2(0.12, -0.46), Vector2(0.205, -0.375), Vector2(0.17, -0.365), Vector2(0.06, -0.41), Vector2(-0.04, -0.345), Vector2(-0.075, -0.20)]), hair)
			line(PackedVector2Array([Vector2(-0.10, -0.40), Vector2(0.0, -0.45), Vector2(0.11, -0.44)]), 0.012, 0.010, hair.lightened(0.26))
			dot(Vector2(-0.075, -0.155), 0.018, trim)
		"shawl":
			# Silver hair with a parting, laugh lines and a big nose ring.
			blob(PackedVector2Array([Vector2(-0.085, -0.17), Vector2(-0.10, -0.33), Vector2(0.01, -0.445), Vector2(0.13, -0.435), Vector2(0.200, -0.345), Vector2(0.12, -0.385), Vector2(0.02, -0.355), Vector2(-0.045, -0.25)]), hair, hair.darkened(0.08))
			line(PackedVector2Array([Vector2(0.09, -0.435), Vector2(0.02, -0.38), Vector2(-0.05, -0.27)]), 0.010, 0.010, hair.darkened(0.25))
			line(PackedVector2Array([Vector2(-0.07, -0.02), Vector2(-0.115, -0.20), Vector2(-0.10, -0.37), Vector2(0.02, -0.475), Vector2(0.14, -0.455), Vector2(0.205, -0.37)]), 0.050, 0.040, top)
			line(PackedVector2Array([Vector2(0.010, -0.205), Vector2(-0.012, -0.225)]), 0.008, 0.006, shade)
			line(PackedVector2Array([Vector2(0.008, -0.228), Vector2(-0.016, -0.258)]), 0.008, 0.006, shade)
			line(PackedVector2Array([Vector2(0.085, -0.170), Vector2(0.075, -0.135), Vector2(0.088, -0.105)]), 0.009, 0.007, shade)
			dot(Vector2(0.142, -0.330), 0.013, Color("#D8433F"))
	_face()


func _turban() -> void:
	# A wound safa, wider than his shoulders deserve, with a jewel and a fan.
	blob(PackedVector2Array([Vector2(-0.02, -0.60), Vector2(-0.10, -0.78), Vector2(0.02, -0.84), Vector2(0.13, -0.76), Vector2(0.11, -0.60)]), hair.lightened(0.12), hair.darkened(0.08))
	for k: int in 3:
		line(PackedVector2Array([Vector2(0.03, -0.60), Vector2(-0.04 + 0.06 * float(k), -0.80)]), 0.010, 0.012, hair.darkened(0.25))
	blob(PackedVector2Array([Vector2(-0.20, -0.30), Vector2(-0.285, -0.42), Vector2(-0.24, -0.58), Vector2(-0.06, -0.675), Vector2(0.14, -0.645), Vector2(0.265, -0.53), Vector2(0.255, -0.40), Vector2(0.12, -0.365), Vector2(-0.05, -0.32)]), hair, hair.darkened(0.16))
	for k: int in 4:
		var t: float = float(k) / 3.0
		line(PackedVector2Array([Vector2(-0.26 + 0.02 * float(k), -0.37 - 0.055 * float(k)), Vector2(lerpf(-0.05, -0.02, t), -0.44 - 0.055 * float(k)), Vector2(0.24 - 0.035 * float(k), -0.42 - 0.06 * float(k))]), 0.020, 0.014, hair.darkened(0.24) if k % 2 == 0 else Color("#C9402F"))
	s.ellipse(Vector2(0.125, -0.505), 0.038, 0.048, GOLD, Color.TRANSPARENT, 0.2, 14)
	s.ellipse(Vector2(0.125, -0.505), 0.020, 0.028, Color("#2F8F74"), Color.TRANSPARENT, 0.2, 12)
	# The best moustache of the desert, and the beard that carries it.
	blob(PackedVector2Array([Vector2(-0.07, -0.20), Vector2(-0.02, -0.130), Vector2(0.06, -0.105), Vector2(0.13, -0.085), Vector2(0.195, -0.105), Vector2(0.185, -0.045), Vector2(0.11, -0.005), Vector2(0.01, -0.035), Vector2(-0.07, -0.11)]), Color("#2B1B26"))


func _face() -> void:
	var lash: Color = INK
	var small: float = 0.80 if kind == "shawl" else 1.12 if kind == "bun" else 1.0
	s.tag = Bone.EYES
	s.ellipse(EYE_N, 0.041 * small, 0.047 * small, WHITE, Color.TRANSPARENT, 0.0, 16)
	s.ellipse(EYE_F, 0.026 * small, 0.043 * small, WHITE, Color.TRANSPARENT, 0.0, 14)
	line(PackedVector2Array([EYE_N + Vector2(-0.052, -0.012) * small, EYE_N + Vector2(-0.020, -0.046) * small, EYE_N + Vector2(0.026, -0.044) * small, EYE_N + Vector2(0.046, -0.016) * small]), 0.018, 0.014, lash)
	line(PackedVector2Array([EYE_F + Vector2(-0.030, -0.018) * small, EYE_F + Vector2(0.0, -0.045) * small, EYE_F + Vector2(0.030, -0.018) * small]), 0.014, 0.014, lash)
	s.tag = Bone.PUPILS
	s.ellipse(EYE_N, 0.024 * small, 0.029 * small, Color("#3B1D1A"), Color.TRANSPARENT, 0.0, 14)
	s.ellipse(EYE_F, 0.017 * small, 0.027 * small, Color("#3B1D1A"), Color.TRANSPARENT, 0.0, 12)
	dot(EYE_N + Vector2(0.008, -0.011), 0.008, Color.WHITE)
	dot(EYE_F + Vector2(0.006, -0.011), 0.006, Color.WHITE)
	s.tag = Bone.SHUT
	line(PackedVector2Array([EYE_N + Vector2(-0.042, -0.002), EYE_N + Vector2(0.0, 0.016), EYE_N + Vector2(0.040, -0.002)]), 0.016, 0.016, lash)
	line(PackedVector2Array([EYE_F + Vector2(-0.024, -0.002), EYE_F + Vector2(0.0, 0.014), EYE_F + Vector2(0.024, -0.002)]), 0.014, 0.014, lash)
	s.tag = Bone.HAPPY
	line(PackedVector2Array([EYE_N + Vector2(-0.042, 0.020), EYE_N + Vector2(-0.004, -0.014), EYE_N + Vector2(0.032, 0.020)]), 0.014, 0.014, lash)
	line(PackedVector2Array([EYE_F + Vector2(-0.018, 0.018), EYE_F + Vector2(0.004, -0.012), EYE_F + Vector2(0.026, 0.018)]), 0.013, 0.013, lash)
	s.tag = Bone.SPIRAL
	for eye: Vector2 in [EYE_N, EYE_F] as Array[Vector2]:
		var r: float = 0.050 if eye == EYE_N else 0.038
		s.ellipse(eye, r, r * 1.05, WHITE, Color.TRANSPARENT, 0.0, 16)
		var curl: PackedVector2Array = PackedVector2Array()
		for k: int in 13:
			curl.append(eye + Vector2.from_angle(float(k) * 0.95) * r * (0.10 + 0.068 * float(k)))
		s.stroke(curl, 0.010, 0.012, lash)
	if kind == "bun":
		# Round glasses, in front of every kind of eye.
		s.tag = Bone.HEAD
		for ring: int in 2:
			var eye: Vector2 = EYE_N if ring == 0 else EYE_F + Vector2(0.006, 0)
			var r: Vector2 = Vector2(0.066, 0.068) if ring == 0 else Vector2(0.042, 0.064)
			s.ellipse(eye, r.x, r.y, Color(0.75, 0.92, 1.0, 0.16), Color.TRANSPARENT, 0.0, 20)
			for part: int in 3:
				var circle: PackedVector2Array = PackedVector2Array()
				for k: int in 8:
					circle.append(eye + Vector2.from_angle(TAU * (float(part) + float(k) / 6.8) / 3.0) * r)
				s.stroke(circle, 0.017, 0.017, GOLD.darkened(0.12))
		line(PackedVector2Array([Vector2(0.012, -0.268), Vector2(-0.070, -0.250)]), 0.014, 0.012, GOLD.darkened(0.12))
	var brow: Color = hair if kind == "braid" or kind == "bun" else Color("#2B1B26") if kind == "turban" else hair.darkened(0.12)
	var thick: float = 0.030 if kind == "turban" else 0.013 if kind == "bun" else 0.017
	s.tag = Bone.BROW_N
	line(PackedVector2Array([Vector2(-0.046, 0.010), Vector2(-0.008, -0.010), Vector2(0.040, 0.004)]), thick * 0.8, thick, brow)
	s.tag = Bone.BROW_F
	line(PackedVector2Array([Vector2(-0.028, 0.002), Vector2(0.004, -0.010), Vector2(0.030, 0.008)]), thick, thick * 0.7, brow)
	var lip: Color = Color("#7A2430") if kind != "shawl" else Color("#6B2A33")
	s.tag = Bone.SMILE
	line(PackedVector2Array([Vector2(-0.052, -0.012), Vector2(-0.012, 0.016), Vector2(0.040, -0.006)]), 0.014, 0.012, lip)
	s.tag = Bone.OPEN
	blob(PackedVector2Array([Vector2(-0.044, -0.014), Vector2(0.0, -0.020), Vector2(0.038, -0.012), Vector2(0.028, 0.024), Vector2(-0.004, 0.038), Vector2(-0.034, 0.020)]), Color("#5A1426"))
	line(PackedVector2Array([Vector2(-0.030, -0.009), Vector2(0.0, -0.013), Vector2(0.027, -0.007)]), 0.012, 0.011, WHITE)
	s.ellipse(Vector2(-0.003, 0.023), 0.018, 0.010, Color("#E0606A"), Color.TRANSPARENT, 0.0, 10)
	s.tag = Bone.GRIM
	line(PackedVector2Array([Vector2(-0.042, 0.010), Vector2(-0.020, -0.004), Vector2(0.002, 0.008), Vector2(0.020, -0.004), Vector2(0.038, 0.008)]), 0.013, 0.013, lip)
	if kind == "turban":
		s.tag = Bone.HEAD
		for side: float in [-1.0, 1.0] as Array[float]:
			line(PackedVector2Array([Vector2(0.150, -0.160), Vector2(0.150 + 0.060 * side - 0.012, -0.142), Vector2(0.150 + 0.105 * side - 0.018, -0.175), Vector2(0.150 + 0.095 * side - 0.018, -0.215)]), 0.044, 0.012, Color("#2B1B26"))
	elif kind == "shawl":
		s.tag = Bone.HEAD
		var ring: PackedVector2Array = PackedVector2Array()
		for k: int in 13:
			ring.append(Vector2(0.142, -0.158) + Vector2.from_angle(TAU * float(k) / 12.0) * 0.024)
		s.stroke(ring, 0.009, 0.009, GOLD)
