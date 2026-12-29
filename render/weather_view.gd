class_name WeatherView
extends RefCounted
## Screen-wide weather: dust behind and in front, blowing sand and rain.

const STREAKS: int = 170
const RUSH_FROM: float = 28.0

var back: MeshInstance2D = MeshInstance2D.new()
var front: MeshInstance2D = MeshInstance2D.new()
var sand: MeshInstance2D = MeshInstance2D.new()
var rain: MeshInstance2D = MeshInstance2D.new()
## Thin lines of wind that show how fast she is above RUSH_FROM.
var rush: MeshInstance2D = MeshInstance2D.new()
var flash: float = 0.0
## True only in the frame in which lightning starts.
var struck: bool = false
## Strength of the sunbeams and where the sun stands, set by the world.
var beams: float = 0.0
var sun_at: Vector2 = Vector2.ZERO
## Switched off only from the tuning panel.
var dusty: bool = true
var _rush: float = 0.0
var _flash_wait: float = 6.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(quad: ArrayMesh) -> void:
	_rng.seed = 5
	for node: MeshInstance2D in [back, front]:
		node.mesh = quad
		node.material = _material("veil")
	back.mesh = _fan(192, 14)
	(back.material as ShaderMaterial).set_shader_parameter("fan", 1.0)
	var drops: ArrayMesh = _streak_mesh()
	for node: MeshInstance2D in [sand, rain, rush]:
		node.mesh = drops
		node.material = _material("streaks")


## A round sheet, close lines near the middle. The shader puts it on the sun.
static func _fan(spokes: int, rings: int) -> ArrayMesh:
	var v: PackedVector2Array = PackedVector2Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	for ring: int in rings + 1:
		var part: float = float(ring) / float(rings)
		# Far enough for every corner, also when the camera leans.
		var r: float = maxf(3.0 * pow(part, 1.6), 0.0005)
		for k: int in spokes + 1:
			# Counted as filling the picture, so it is never left out.
			v.append(Vector2(float(k) / float(spokes), part))
			uv.append(Vector2.from_angle(TAU * float(k) / float(spokes)) * r)
			if ring > 0 and k > 0:
				var b: int = v.size() - 1
				var up: int = b - spokes - 1
				index.append_array(PackedInt32Array([up - 1, up, b, up - 1, b, b - 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _material(file: String) -> ShaderMaterial:
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/%s.gdshader" % file)
	return m


func _streak_mesh() -> ArrayMesh:
	var v: PackedVector2Array = PackedVector2Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var c: PackedColorArray = PackedColorArray()
	var index: PackedInt32Array = PackedInt32Array()
	for i: int in STREAKS:
		var tone: Color = Color(_rng.randf(), _rng.randf(), _rng.randf(), float(i) / float(STREAKS))
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(corner * 0.5)
			uv.append(corner)
			c.append(tone)
		var b: int = i * 4
		index.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func set_time(seconds: float) -> void:
	_flash_wait = seconds


func update(dt: float, screen: Vector2, ambience: Ambience, rider: RiderSim, shift: Vector2, colors: PackedColorArray, calm_light: bool) -> void:
	var dust: Color = Palette.DUST.lerp(colors[Palette.HORIZON], 0.45)
	var aspect: float = screen.x / screen.y
	for node: MeshInstance2D in [back, front]:
		var m: ShaderMaterial = node.material
		node.scale = screen
		var strength: float = ambience.storm * (0.46 if node == back else 0.16) + ambience.wind * (0.05 if node == back else 0.0) if dusty else 0.0
		var rays: float = beams if node == back else 0.0
		node.visible = strength > 0.004 or rays > 0.01
		# Nothing is sent to the graphics chip for a sheet nobody sees.
		if not node.visible:
			continue
		m.set_shader_parameter("beams", rays)
		m.set_shader_parameter("sun_at", sun_at)
		m.set_shader_parameter("beam_color", colors[Palette.SUN])
		m.set_shader_parameter("strength", strength)
		m.set_shader_parameter("color", dust)
		m.set_shader_parameter("aspect", aspect)
		m.set_shader_parameter("scroll", shift.x * 0.0016)
	var blow: float = clampf(ambience.wind * 0.42 + ambience.storm * 0.58, 0.0, 1.0)
	sand.visible = blow > 0.02 and dusty
	if sand.visible:
		var s: ShaderMaterial = sand.material
		s.set_shader_parameter("area", screen)
		s.set_shader_parameter("amount", blow)
		s.set_shader_parameter("shift", shift)
		s.set_shader_parameter("velocity", Vector2(-620.0 - 420.0 * ambience.storm, 70.0) * screen.y / 720.0)
		s.set_shader_parameter("streak", Vector2(70.0 + rider.speed * 2.2 + 50.0 * ambience.storm, 4.2) * screen.y / 720.0)
		s.set_shader_parameter("color", Color(colors[Palette.HORIZON].lerp(Color("#FFE3B5"), 0.4), 0.26))
	rain.visible = ambience.rain > 0.02
	if rain.visible:
		var r: ShaderMaterial = rain.material
		r.set_shader_parameter("area", screen)
		r.set_shader_parameter("amount", ambience.rain)
		r.set_shader_parameter("shift", shift)
		r.set_shader_parameter("velocity", Vector2(-260.0, 1250.0) * screen.y / 720.0)
		r.set_shader_parameter("streak", Vector2(46.0, 2.2) * screen.y / 720.0)
		r.set_shader_parameter("color", Color(colors[Palette.HORIZON].lerp(Color("#DCE9F5"), 0.7), 0.40))
	var fast: float = clampf((rider.speed - RUSH_FROM) / 7.0, 0.0, 1.0) if rider.state != RiderSim.State.CRASH else 0.0
	_rush = move_toward(_rush, fast * (0.4 if calm_light else 1.0), dt * 2.5)
	rush.visible = _rush > 0.01
	if rush.visible:
		var w: ShaderMaterial = rush.material
		w.set_shader_parameter("area", screen)
		w.set_shader_parameter("amount", 0.05 + 0.22 * _rush)
		w.set_shader_parameter("shift", shift * 1.6)
		w.set_shader_parameter("velocity", Vector2(-1500.0, 1500.0 * tan(rider.angle) * -0.35 if rider.is_grounded() else 0.0) * screen.y / 720.0)
		w.set_shader_parameter("streak", Vector2(190.0 + 170.0 * _rush, 2.6) * screen.y / 720.0)
		w.set_shader_parameter("color", Color(Color("#FFF6E4"), 0.55 * _rush))
	# Distant lightning: a soft glow in the clouds, never a hard flash.
	struck = false
	flash = maxf(flash - dt * 1.6, 0.0)
	if ambience.rain > 0.6 and not calm_light:
		_flash_wait -= dt
		if _flash_wait <= 0.0:
			_flash_wait = _rng.randf_range(5.0, 11.0)
			flash = 1.0
			struck = true
