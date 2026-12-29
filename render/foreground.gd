class_name Foreground
extends Node2D
## Dark tufts, stones and flag poles that whip past close to the eye. They
## stay in the lowest part of the picture and never hide the track.

const COUNT: int = 4
const FOLLOW: float = 1.75
const GAP: float = 23.0
const TALL: float = 0.13

var _nodes: Array[MeshInstance2D] = []
var _slots: PackedInt32Array = PackedInt32Array()
var _meshes: Array[ArrayMesh] = []


func _init() -> void:
	var soft: ShaderMaterial = ShaderMaterial.new()
	soft.shader = load("res://render/shaders/soft.gdshader")
	for k: int in 5:
		_meshes.append(_draw_tuft(k))
	for i: int in COUNT:
		var node: MeshInstance2D = MeshInstance2D.new()
		node.material = soft
		_nodes.append(node)
		_slots.append(-999999)
		add_child(node)


## One unit high, brightness only: the node gets the colour of the sand.
static func _draw_tuft(kind: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 300 + kind
	var tone: Color = Color.WHITE
	match kind:
		0, 1, 2:
			s.sway = 1
			for k: int in 11:
				var a: float = lerpf(-1.1, 1.1, float(k) / 10.0) + rng.randf_range(-0.12, 0.12)
				var tip: Vector2 = Vector2(sin(a) * 1.1, -cos(a)) * rng.randf_range(0.6, 1.05)
				s.stroke(PackedVector2Array([Vector2(a * 0.25, 0.4), tip * 0.5 + Vector2(0, -0.08), tip]), 0.13, 0.02, tone)
		3:
			var points: PackedVector2Array = PackedVector2Array([Vector2(1.6, 0.5), Vector2(-1.6, 0.5)])
			for k: int in 9:
				var a: float = PI + PI * float(k) / 8.0
				points.append(Vector2(cos(a) * 1.35, sin(a) * 0.72) * rng.randf_range(0.88, 1.08))
			s.poly(points, tone)
		4:
			s.limb(Vector2(0, 0.5), Vector2(0.06, -1.0), 0.05, 0.035, tone)
			s.sway = 3
			s.poly(PackedVector2Array([Vector2(0.05, -0.98), Vector2(-0.75, -0.80), Vector2(0.04, -0.60)]), tone)
	return s.build()


func forget() -> void:
	_slots.fill(-999999)


func update(camera: CameraRig, screen: Vector2, seed_value: int, near: Color) -> void:
	var unit: float = screen.x / camera.width
	var shift: float = camera.x * FOLLOW
	var first: int = floori((shift - camera.width * 0.5) / GAP - 0.3)
	for n: int in range(first, first + COUNT):
		var i: int = posmod(n, COUNT)
		var roll: int = hash([seed_value, n, "front"])
		if _slots[i] != n:
			_slots[i] = n
			_nodes[i].mesh = _meshes[posmod(roll, _meshes.size())]
			_nodes[i].visible = roll & 96 != 0
		var x: float = (float(n) + 0.5 * float(posmod(roll >> 8, 100)) / 100.0) * GAP
		var tall: float = screen.y * TALL * (0.75 + 0.25 * float(posmod(roll >> 16, 100)) / 100.0)
		_nodes[i].position = Vector2(screen.x * 0.5 + (x - shift) * unit, screen.y + tall * 0.12)
		_nodes[i].scale = Vector2(tall, tall)
		_nodes[i].rotation = -camera.tilt
		_nodes[i].modulate = near.darkened(0.62)
	modulate.a = 1.0 - camera.title
