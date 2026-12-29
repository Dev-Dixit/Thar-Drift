class_name KiteView
extends Node2D
## The kite, its string and its tail. String and tail are real chains of
## points, so the kite lags, tugs and flutters by itself.

const POINTS: int = 16
## From the middle of the cloth to its furthest corner.
const REACH: float = 0.92
const RIBBON_COLORS: PackedColorArray = [
	Color("#F4A02C"), Color("#D8433F"), Color("#2BA09A"), Color("#FCEBCB"),
	Color("#E46F86"), Color("#5B6BC0"), Color("#FFC94F"), Color("#8E3B78"),
]

var kite_at: Vector2 = Vector2(-4, -4)
## The kite stays below this height, so it never hides behind the numbers.
var ceiling: float = -100000.0
## And right of this one, inside the picture.
var edge: float = -100000.0
var _velocity: Vector2 = Vector2.ZERO
var _turn: float = 0.0
var _string: PackedVector2Array = PackedVector2Array()
var _string_old: PackedVector2Array = PackedVector2Array()
var _tail: PackedVector2Array = PackedVector2Array()
var _tail_old: PackedVector2Array = PackedVector2Array()
var _grow: PackedFloat32Array = PackedFloat32Array()
var _left_over: float = 0.0
var _clock: float = 0.0
var _string_item: MeshInstance2D = MeshInstance2D.new()
var _tail_item: MeshInstance2D = MeshInstance2D.new()
var _body: Puppet = Puppet.new(true)
var _glow: MeshInstance2D = MeshInstance2D.new()
var _string_material: ShaderMaterial = ShaderMaterial.new()
var _tail_material: ShaderMaterial = ShaderMaterial.new()
var _meshes: Dictionary = {}
var _charge_shown: float = 0.0


func _init() -> void:
	_string.resize(POINTS)
	_string_old.resize(POINTS)
	_tail.resize(POINTS)
	_tail_old.resize(POINTS)
	_grow.resize(8)
	var shader: Shader = load("res://render/shaders/strand.gdshader")
	_string_material.shader = shader
	_string_material.set_shader_parameter("width", 0.028)
	_string_material.set_shader_parameter("tip_width", 0.028)
	_tail_material.shader = shader
	_tail_material.set_shader_parameter("width", 0.075)
	_tail_material.set_shader_parameter("tip_width", 0.03)
	_string_item.mesh = strand_mesh(Color("#FFF4DF"), false)
	_string_item.material = _string_material
	_tail_item.mesh = strand_mesh(Color("#D8433F"), true)
	_tail_item.material = _tail_material
	var light: Shape = Shape.new()
	light.glow(Vector2.ZERO, 2.6, Color(1.0, 0.83, 0.48, 0.55))
	_glow.mesh = light.build()
	for item: CanvasItem in [_glow, _string_item, _tail_item, _body]:
		add_child(item)


func _ready() -> void:
	Shape.never_cull(_string_item)
	Shape.never_cull(_tail_item)


## A strip along the strand, and eight ribbons if wanted.
static func strand_mesh(color: Color, ribbons: bool) -> ArrayMesh:
	var v: PackedVector2Array = PackedVector2Array()
	var c: PackedColorArray = PackedColorArray()
	var uv: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	for strip: int in (9 if ribbons else 1):
		var columns: int = 61 if strip == 0 else 15
		var tone: Color = color if strip == 0 else RIBBON_COLORS[strip - 1]
		for k: int in columns:
			var t: float = float(k) / float(columns - 1)
			for row: int in 4:
				var side: float = -1.0 if row < 2 else 1.0
				var outer: bool = row == 0 or row == 3
				v.append(Vector2(t, side))
				c.append(Color(tone, 0.0 if outer else 1.0))
				uv.append(Vector2(float(strip), side if outer else 0.0))
			if k > 0:
				var b: int = v.size() - 8
				for q: int in 3:
					index.append_array(PackedInt32Array([b + q, b + q + 1, b + q + 5, b + q, b + q + 5, b + q + 4]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func wear(entry: Dictionary) -> void:
	var id: String = entry["id"]
	if not _meshes.has(id):
		_meshes[id] = draw_kite(entry)
	_body.mesh = _meshes[id]


## All designs on the same diamond, about 1.7 m across.
static func draw_kite(entry: Dictionary) -> ArrayMesh:
	var a: Color = Color(String(entry["a"]))
	var b: Color = Color(String(entry["b"]))
	var c: Color = Color(String(entry["c"]))
	var s: Shape = Shape.new()
	var top: Vector2 = Vector2(0, -0.92)
	var right: Vector2 = Vector2(0.86, -0.02)
	var low: Vector2 = Vector2(0, 0.86)
	var left: Vector2 = Vector2(-0.86, -0.02)
	var cloth: PackedVector2Array = PackedVector2Array([top, Vector2(0.47, -0.52), right, low, left, Vector2(-0.47, -0.52)])
	s.poly(PackedVector2Array([low + Vector2(0, -0.16), low + Vector2(0.24, 0.24), low + Vector2(-0.24, 0.24)]), c)
	s.poly(cloth, a.lightened(0.06), a)
	match String(entry["design"]):
		"diamond":
			s.poly(PackedVector2Array([top, Vector2(0.47, -0.52), right, Vector2(0, -0.02)]), b)
			s.poly(PackedVector2Array([Vector2(0, -0.02), left, low]), b.lerp(a, 0.15))
			s.ellipse(Vector2(0, -0.04), 0.17, 0.17, c)
		"feather":
			for k: int in 5:
				var turn: float = -1.0 + 0.5 * float(k)
				s.ellipse(Vector2(0, 0.34) + Vector2(sin(turn), -cos(turn)) * 0.66, 0.13, 0.25, b, Color.TRANSPARENT, turn)
				s.ellipse(Vector2(0, 0.34) + Vector2(sin(turn), -cos(turn)) * 0.74, 0.07, 0.09, c, Color.TRANSPARENT, turn, 12)
		"rays":
			for k: int in 5:
				var t: float = -1.15 + 0.575 * float(k)
				var d: Vector2 = Vector2(sin(t), -cos(t))
				s.poly(PackedVector2Array([Vector2(0, 0.42), Vector2(0, 0.42) + d.rotated(-0.10) * 0.82, Vector2(0, 0.42) + d.rotated(0.10) * 0.82]), b)
			s.ellipse(Vector2(0, 0.40), 0.24, 0.24, c)
		"bird":
			s.poly(PackedVector2Array([Vector2(0, -0.44), Vector2(0.62, -0.10), Vector2(0.20, -0.02), Vector2(0.12, 0.46), Vector2(0, 0.30), Vector2(-0.12, 0.46), Vector2(-0.20, -0.02), Vector2(-0.62, -0.10)]), b)
			s.ellipse(Vector2(0, -0.46), 0.10, 0.10, c, Color.TRANSPARENT, 0.0, 12)
		"mirrors":
			s.stroke(PackedVector2Array([Vector2(-0.62, 0.0), Vector2(0, -0.62), Vector2(0.62, 0.0), Vector2(0, 0.58), Vector2(-0.58, 0.02)]), 0.07, 0.07, c)
			for at: Vector2 in [Vector2(0, -0.30), Vector2(0.31, -0.02), Vector2(0, 0.28), Vector2(-0.31, -0.02), Vector2.ZERO]:
				s.ellipse(at, 0.105, 0.105, b, Color.TRANSPARENT, 0.0, 14)
		"lotus":
			for k: int in 5:
				var turn: float = [-1.05, 1.05, -0.52, 0.52, 0.0][k]
				s.ellipse(Vector2(0, 0.30) + Vector2(sin(turn), -cos(turn)) * 0.38, 0.17, 0.40, b if k % 2 == 0 else b.lerp(a, 0.45), Color.TRANSPARENT, turn)
			s.ellipse(Vector2(0, 0.36), 0.26, 0.10, c)
		"eyes":
			for side: float in [-1.0, 1.0]:
				s.poly(PackedVector2Array([Vector2(0.10 * side, -0.16), Vector2(0.56 * side, -0.34), Vector2(0.48 * side, 0.02), Vector2(0.22 * side, 0.06)]), c)
				s.ellipse(Vector2(0.33 * side, -0.10), 0.07, 0.10, a, Color.TRANSPARENT, 0.0, 12)
			for k: int in 5:
				var x: float = -0.32 + 0.16 * float(k)
				s.poly(PackedVector2Array([Vector2(x - 0.08, 0.26), Vector2(x + 0.08, 0.26), Vector2(x, 0.46)]), b)
			s.stroke(PackedVector2Array([Vector2(-0.44, 0.25), Vector2(0.0, 0.29), Vector2(0.44, 0.25)]), 0.05, 0.05, b)
		"sun":
			# The heirloom: a sun with a face of gold thread.
			for k: int in 12:
				var d: Vector2 = Vector2.from_angle(TAU * float(k) / 12.0)
				var far: float = 0.52 if k % 2 == 0 else 0.42
				s.poly(PackedVector2Array([Vector2(0, -0.03) + d.rotated(-0.16) * 0.25, Vector2(0, -0.03) + d * far, Vector2(0, -0.03) + d.rotated(0.16) * 0.25]), b)
			s.ellipse(Vector2(0, -0.03), 0.24, 0.24, b)
			s.ellipse(Vector2(0, -0.03), 0.17, 0.17, c, Color.TRANSPARENT, 0.0, 16)
			for at: Vector2 in [Vector2(0.62, -0.05), Vector2(-0.62, -0.05), Vector2(0, -0.72), Vector2(0, 0.62)]:
				s.ellipse(at, 0.06, 0.06, c, Color.TRANSPARENT, 0.0, 12)
		"tiger":
			for side: float in [-1.0, 1.0]:
				for k: int in 3:
					var y: float = -0.42 + 0.27 * float(k)
					var reach: float = 0.86 - absf(y) * 0.92
					s.poly(PackedVector2Array([Vector2(reach * side, y - 0.07), Vector2(0.14 * side, y + 0.07), Vector2(reach * 0.96 * side, y + 0.09)]), b)
			s.ellipse(Vector2(0, -0.02), 0.13, 0.30, c)
		"moon":
			s.ellipse(Vector2(-0.02, -0.05), 0.42, 0.42, b)
			s.ellipse(Vector2(0.15, -0.13), 0.35, 0.35, a.lightened(0.03))
			for at: Vector2 in [Vector2(0.20, -0.22), Vector2(0.40, 0.02), Vector2(0.10, 0.10), Vector2(0.0, 0.58), Vector2(-0.56, 0.02), Vector2(0.0, -0.66)]:
				s.ellipse(at, 0.045, 0.045, c, Color.TRANSPARENT, 0.0, 10)
		"serpent":
			var body: PackedVector2Array = PackedVector2Array()
			for k: int in 23:
				var t: float = float(k) / 22.0
				body.append(Vector2(sin(t * TAU * 1.25) * 0.34 * (0.45 + 0.75 * sin(t * PI)), 0.62 - 1.14 * t))
			s.stroke(body, 0.06, 0.17, b)
			s.ellipse(body[22] + Vector2(0, -0.03), 0.13, 0.11, b)
			s.ellipse(body[22] + Vector2(0.05, -0.05), 0.032, 0.032, a, Color.TRANSPARENT, 0.0, 8)
			for k: int in [4, 9, 14, 18]:
				s.ellipse(body[k], 0.04, 0.04, c, Color.TRANSPARENT, 0.0, 10)
	# Bamboo spars
	s.stroke(PackedVector2Array([top, Vector2(0.02, 0.0), low]), 0.035, 0.035, Color("#8A5A3A"))
	s.stroke(PackedVector2Array([left, Vector2(-0.46, -0.27), Vector2(0, -0.36), Vector2(0.46, -0.27), right]), 0.03, 0.03, Color("#8A5A3A"))
	return s.build()


## Puts everything in place at once when a new world is loaded.
func snap(rider_at: Vector2) -> void:
	kite_at = rider_at + Vector2(-4.0, -4.6)
	_velocity = Vector2.ZERO
	for i: int in POINTS:
		var t: float = float(i) / float(POINTS - 1)
		_string[i] = (rider_at + Vector2(0.3, -1.2)).lerp(kite_at, t)
		_tail[i] = kite_at + Vector2(-0.16, 0.10) * float(i) + Vector2(0, 0.8)
		_string_old[i] = _string[i]
		_tail_old[i] = _tail[i]
	_grow.fill(0.0)


## Keeps the cloth inside a picture that may lean.
func stay_in(camera: CameraRig) -> void:
	if camera.title >= 0.5:
		ceiling = -100000.0
		edge = -100000.0
		return
	ceiling = camera.top_at(kite_at.x) + REACH + 0.38
	edge = camera.left_at(kite_at.y) + REACH + 0.25


func update(dt: float, rider: RiderSim, hand: Vector2, at: Vector2, ribbons: int, charge: float, wind: float) -> void:
	_clock += dt
	var goal: Vector2 = at + Vector2(-3.0 - rider.speed * 0.02, -4.2 - 0.16 * float(mini(ribbons, 8)))
	var stiff: float = 34.0
	if rider.state == RiderSim.State.GLIDE:
		goal = at + Vector2(-0.35, -3.35)
		stiff = 90.0
	elif rider.state == RiderSim.State.SIT:
		goal = at + Vector2(-3.1, -4.0)
	elif rider.state == RiderSim.State.CRASH:
		goal = at + Vector2(-2.6, -3.2)
	var gust: float = 0.35 + 0.65 * wind
	goal += Vector2(sin(_clock * 1.3) * 0.35 + sin(_clock * 3.1) * 0.12, sin(_clock * 1.9 + 1.0) * 0.30 + sin(_clock * 4.3) * 0.10) * gust
	goal.y = maxf(goal.y, ceiling)
	goal.x = maxf(goal.x, edge)
	# The kite rides in moving air, so follow the rider's speed plus a spring.
	var carry: Vector2 = Vector2(rider.vx, rider.vy)
	if rider.state == RiderSim.State.SIT or rider.state == RiderSim.State.CRASH:
		carry = Vector2.ZERO
	var h: float = minf(dt, 0.04)
	_velocity += ((goal - kite_at) * stiff + (carry - _velocity) * 6.5) * h
	kite_at += _velocity * h
	# A gust or a sudden stop may throw it, but never out of the picture.
	if kite_at.y < ceiling - 0.2:
		kite_at.y = ceiling - 0.2
		_velocity.y = maxf(_velocity.y, 0.0)
	if kite_at.x < edge - 0.1:
		kite_at.x = edge - 0.1
		_velocity.x = maxf(_velocity.x, 0.0)
	if kite_at.distance_squared_to(at) > 400.0:
		snap(at)
	_left_over = minf(_left_over + dt, 0.05)
	while _left_over >= 1.0 / 60.0:
		_left_over -= 1.0 / 60.0
		_step_chains(hand, wind)
	var pull: Vector2 = hand - kite_at
	var want: float = pull.angle() - PI * 0.5 + 0.55 + 0.10 * sin(_clock * 2.3) + clampf((_velocity.y - rider.vy) * 0.05, -0.4, 0.4)
	_turn = lerp_angle(_turn, want, 1.0 - exp(-9.0 * dt))
	_string[0] = hand
	_string[POINTS - 1] = kite_at
	_show(dt, ribbons, charge)


func _step_chains(hand: Vector2, wind: float) -> void:
	var span: float = hand.distance_to(kite_at)
	var link: float = span * 1.012 / float(POINTS - 1)
	_string[0] = hand
	_string[POINTS - 1] = kite_at
	_string_old[POINTS - 1] = kite_at
	_chain(_string, _string_old, Vector2(-0.004, 0.0035), link)
	# A taut string has no kinks: every point leans towards its neighbours.
	for turn: int in 2:
		for i: int in range(1, POINTS - 1):
			_string[i] = _string[i].lerp((_string[i - 1] + _string[i + 1]) * 0.5, 0.45)
	var root: Vector2 = kite_at + Vector2(0, 0.95).rotated(_turn)
	var blow: Vector2 = Vector2(-0.012 - 0.006 * wind, 0.005 + 0.004 * sin(_clock * 4.0))
	blow.y += 0.012 * sin(_clock * 6.5)
	_chain(_tail, _tail_old, blow, 0.24)
	# The tail stays clear of the numbers as well, but keeps waving.
	for i: int in range(1, POINTS):
		var limit: float = ceiling + 0.1 + 0.30 * sin(_clock * 7.0 - float(i) * 0.55) + 0.05 * float(i)
		_tail[i].y += maxf(limit - _tail[i].y, 0.0) * 0.4
	_tail[0] = root


## One step of a hanging chain: carry on moving, then restore the link length.
func _chain(p: PackedVector2Array, old: PackedVector2Array, push: Vector2, link: float) -> void:
	for i: int in range(1, POINTS):
		var now: Vector2 = p[i]
		p[i] = now + (now - old[i]) * 0.955 + push
		old[i] = now
	old[0] = p[0]
	for turn: int in 3:
		for i: int in POINTS - 1:
			var d: Vector2 = p[i + 1] - p[i]
			var length: float = d.length()
			if length < 0.0001:
				continue
			var fix: Vector2 = d * ((length - link) / length)
			if i == 0:
				p[1] -= fix
			else:
				p[i] += fix * 0.35
				p[i + 1] -= fix * 0.65


func _show(dt: float, ribbons: int, charge: float) -> void:
	for i: int in 8:
		_grow[i] = move_toward(_grow[i], 1.0 if i < ribbons else 0.0, dt * 3.2)
	var a: Vector2 = _tail[4]
	var b: Vector2 = _tail[13]
	var flow: Vector2 = (b - a).normalized()
	# Ribbons are up to 1.75 m long and must not reach the numbers either.
	flow.y = maxf(flow.y, clampf((ceiling - 0.4 - a.y) / 1.75, -1.0, 0.0))
	_string_material.set_shader_parameter("points", _string)
	_tail_material.set_shader_parameter("points", _tail)
	_tail_material.set_shader_parameter("grow", _grow)
	_tail_material.set_shader_parameter("flow", flow if flow != Vector2.ZERO else Vector2.LEFT)
	_body.set_bone(0, kite_at, _turn, 1.0 + 0.03 * sin(_clock * 6.0))
	_body.push()
	_charge_shown = move_toward(_charge_shown, 1.0 if charge >= 1.0 else 0.0, dt * 2.0)
	_glow.position = kite_at
	_glow.visible = _charge_shown > 0.01
	_glow.modulate.a = _charge_shown * (0.8 + 0.2 * sin(_clock * 3.0))
