class_name Strand
extends Node2D
## One line through 16 points: a kite string or a lasso. A wide faint copy
## underneath makes a dangerous string glow, so it is never missed.

const POINTS: int = 16

var points: PackedVector2Array = PackedVector2Array()
var _items: Array[MeshInstance2D] = []


func _init(color: Color, width: float, halo: float = 0.0) -> void:
	points.resize(POINTS)
	if halo > 0.0:
		_add(color, halo)
		_items[0].modulate.a = 0.30
	_add(color, width)


func _add(color: Color, width: float) -> void:
	var item: MeshInstance2D = MeshInstance2D.new()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/strand.gdshader")
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("tip_width", width)
	item.material = m
	item.mesh = KiteView.strand_mesh(color, false)
	_items.append(item)
	add_child(item)


func _ready() -> void:
	for item: MeshInstance2D in _items:
		Shape.never_cull(item)


## A line from a to b that hangs through a little.
func span(a: Vector2, b: Vector2, sag: float) -> void:
	for i: int in POINTS:
		var t: float = float(i) / float(POINTS - 1)
		points[i] = a.lerp(b, t) + Vector2(0.0, sag * 4.0 * t * (1.0 - t))


func push() -> void:
	for item: MeshInstance2D in _items:
		(item.material as ShaderMaterial).set_shader_parameter("points", points)


## How strongly the halo shines, 0 to 1.
func shine(amount: float) -> void:
	_items[0].modulate.a = amount
