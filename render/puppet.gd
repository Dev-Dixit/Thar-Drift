class_name Puppet
extends MeshInstance2D
## A jointed figure drawn in one call. The script only moves the bones.

const MAX_BONES: int = 36

var bones: PackedVector4Array = PackedVector4Array()
var _material: ShaderMaterial = ShaderMaterial.new()


func _init(lifted: bool) -> void:
	bones.resize(MAX_BONES)
	bones.fill(Vector4(0, 0, 0, 1))
	_material.shader = load("res://render/shaders/puppet.gdshader")
	_material.set_shader_parameter("use_lift", 1.0 if lifted else 0.0)
	material = _material


func _ready() -> void:
	Shape.never_cull(self)


func set_bone(i: int, at: Vector2, angle: float, size: float = 1.0) -> void:
	bones[i] = Vector4(at.x, at.y, angle, size)


func push() -> void:
	_material.set_shader_parameter("bones", bones)


## 0 to 1: how close the next lamp is at night.
func set_warm(value: float) -> void:
	_material.set_shader_parameter("warm", value)


func set_lift(value: float) -> void:
	_material.set_shader_parameter("use_lift", value)


func set_fade(value: float) -> void:
	_material.set_shader_parameter("fade", value)


## Elbow or knee position for two equal-ish bones, bending to one side.
static func joint(a: Vector2, b: Vector2, la: float, lb: float, bend: float) -> Vector2:
	var d: Vector2 = b - a
	var dist: float = clampf(d.length(), 0.02, la + lb - 0.005)
	var along: float = (la * la - lb * lb + dist * dist) / (2.0 * dist)
	var out: float = sqrt(maxf(la * la - along * along, 0.0))
	var dir: Vector2 = d.normalized()
	return a + dir * along + Vector2(-dir.y, dir.x) * out * bend


## 0 to 1: how much sand she wears.
func set_cover(value: float) -> void:
	_material.set_shader_parameter("cover", value)
