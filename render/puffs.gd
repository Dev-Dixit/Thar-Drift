class_name Puffs
extends MultiMeshInstance2D
## A fixed ring of particles. Script only writes each one at birth, the shader
## does the rest, so a full storm of them costs nothing per frame.

const COUNT: int = 320

var _next: int = 0
var _material: ShaderMaterial = ShaderMaterial.new()


func _init(gravity: float, drag: float, grow: float, hard: float, glow: float) -> void:
	_material.shader = load("res://render/shaders/puff.gdshader")
	for pair: Array in [["gravity", gravity], ["drag", drag], ["grow", grow], ["hard", hard], ["glow", glow]]:
		_material.set_shader_parameter(pair[0], pair[1])
	material = _material
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)])
	arrays[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var quad: ArrayMesh = ArrayMesh.new()
	quad.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_2D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	clear()


func _ready() -> void:
	Shape.never_cull(self)


func clear() -> void:
	for i: int in COUNT:
		multimesh.set_instance_transform_2d(i, Transform2D(Vector2.ZERO, Vector2(-1000.0, 0.01), Vector2.ZERO))


func set_unit(unit: float) -> void:
	_material.set_shader_parameter("unit", unit)


func emit(now: float, at: Vector2, velocity: Vector2, size: float, life: float, color: Color) -> void:
	multimesh.set_instance_transform_2d(_next, Transform2D(velocity, Vector2(now, life), at))
	multimesh.set_instance_color(_next, color)
	multimesh.set_instance_custom_data(_next, Color(size, color.a, 0.0, 0.0))
	_next = (_next + 1) % COUNT
