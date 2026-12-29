class_name Shadows
extends MultiMeshInstance2D
## Every shadow and every pool of light on the sand, in one draw call. Each is
## a soft shape that lies on the ground and follows its curve. They stretch
## when the sun is low and shrink and fade when their owner leaves the ground.

enum Look { BLOB, TREE, WALL, ARCH, LIGHT }

const MOST: int = 56
const COLUMNS: int = 16

var terrain: Terrain
## How far a shadow reaches per metre of height, and how dark it is.
var reach: float = 1.0
var dark: float = 0.4
var tone: Color = Color("#2A1636")
## What the picture shows of the sand, in metres.
var left: float = -1.0e9
var right: float = 1.0e9
var _count: int = 0
var _look: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _strip()
	mm.instance_count = MOST
	mm.visible_instance_count = 0
	multimesh = mm
	_look.shader = load("res://render/shaders/shadow.gdshader")
	material = _look


func _ready() -> void:
	Shape.never_cull(self)


static func _strip() -> ArrayMesh:
	var v: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	for k: int in COLUMNS + 1:
		v.append(Vector2(float(k) / float(COLUMNS), 0.0))
		v.append(Vector2(float(k) / float(COLUMNS), 1.0))
		if k > 0:
			var b: int = k * 2 - 2
			index.append_array(PackedInt32Array([b, b + 2, b + 3, b, b + 3, b + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = v
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## elevation is the height of the sun or moon in radians, strength 0 to 1.
func light(elevation: float, strength: float, hard: float) -> void:
	reach = clampf(1.0 / tan(maxf(elevation, 0.12)), 0.25, 2.6)
	dark = strength
	_look.set_shader_parameter("hard", hard)


func start() -> void:
	_count = 0


func finish() -> void:
	multimesh.visible_instance_count = _count


## A thing that stands on the sand: wide at its foot, tall metres high.
func standing(x: float, wide: float, tall: float, look: Look, much: float = 1.0) -> void:
	var long: float = tall * reach
	_lay(x + wide * 0.5, -(wide + long), clampf(0.26 + tall * 0.13, 0.34, 0.95), look, Color(tone, dark * much))


## A thing in the air, its foot is up metres above the sand at x.
func flying(x: float, up: float, wide: float, tall: float, much: float = 1.0) -> void:
	var away: float = maxf(up, 0.0)
	var near: float = 1.0 / (1.0 + away * 0.32)
	var size: float = (wide + tall * reach) * lerpf(0.55, 1.0, near)
	_lay(x - away * minf(reach, 1.2) + wide * 0.5, -size, 0.24 + 0.22 * near, Look.BLOB, Color(tone, dark * much * near))


## A warm pool under a lamp or a window.
func pool(x: float, wide: float, color: Color) -> void:
	_lay(x + wide * 0.5, -wide, 0.95, Look.LIGHT, color)


func _lay(x: float, long: float, deep: float, look: Look, color: Color) -> void:
	if minf(x, x + long) > right or maxf(x, x + long) < left:
		return
	if _count >= MOST or color.a < 0.012 or terrain.ravine_at(x) != null or terrain.ravine_at(x + long) != null:
		return
	if maxf(x, x - long) + 2.0 > float(terrain.generated_to):
		return
	var y: float = terrain.y_at(x)
	var half: float = terrain.y_at(x + long * 0.5) - y
	var end: float = terrain.y_at(x + long) - y
	var bend: float = (end - 2.0 * half) * 2.0 / (long * long)
	var slope: float = (4.0 * half - end) / long
	multimesh.set_instance_transform_2d(_count, Transform2D(0.0, Vector2(x, y)))
	multimesh.set_instance_color(_count, color)
	multimesh.set_instance_custom_data(_count, Color(long, float(look) + minf(deep, 0.95), slope, bend))
	_count += 1
