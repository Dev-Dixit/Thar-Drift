class_name Flock
extends Node2D
## Two small flocks resting on the sand. They lift off as Mira comes near.

const SLOT: float = 190.0

var _nodes: Array[MeshInstance2D] = []
var _slots: PackedInt32Array = PackedInt32Array([-9999, -9999])
var _age: PackedFloat32Array = PackedFloat32Array([-1.0, -1.0])
var _home: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2.ZERO])


func _init() -> void:
	var mesh: ArrayMesh = _draw_birds()
	for i: int in 2:
		var node: MeshInstance2D = MeshInstance2D.new()
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load("res://render/shaders/birds.gdshader")
		node.mesh = mesh
		node.material = m
		_nodes.append(node)
		add_child(node)


func _ready() -> void:
	for node: MeshInstance2D in _nodes:
		Shape.never_cull(node)


## Seven birds in one mesh. Colour red is the bird, green how far out a point
## is on the wing.
static func _draw_birds() -> ArrayMesh:
	var s: Shape = Shape.new()
	for k: int in 7:
		var id: float = float(k) / 10.0
		var at: Vector2 = Vector2(float(k) * 0.85 - 2.5 + 0.3 * sin(float(k) * 2.2), 0.0)
		var tone: Color = Color(id, 0, 0)
		s.poly(PackedVector2Array([at + Vector2(0.20, -0.27), at + Vector2(0.10, -0.15), at + Vector2(-0.10, -0.13), at + Vector2(-0.46, -0.20), at + Vector2(-0.12, -0.27), at + Vector2(0.10, -0.33)]), tone)
		s.ellipse(at + Vector2(0.20, -0.31), 0.075, 0.07, tone, Color.TRANSPARENT, 0.0, 12)
		s.poly(PackedVector2Array([at + Vector2(0.25, -0.34), at + Vector2(0.35, -0.30), at + Vector2(0.25, -0.28)]), tone)
		# The wing is drawn raised. The shader beats it or folds it.
		var from: int = s._v.size()
		s.poly(PackedVector2Array([at + Vector2(0.12, -0.24), at + Vector2(-0.14, -0.22), at + Vector2(-0.30, -0.80), at + Vector2(-0.16, -0.74)]), tone)
		for i: int in range(from, s._v.size()):
			var c: Color = s._c[i]
			c.g = clampf((-0.24 - s._v[i].y) / 0.56, 0.0, 1.0)
			s._c[i] = c
	return s.build()


func forget() -> void:
	_slots.fill(-9999)


func cast(shadows: Shadows, terrain: Terrain) -> void:
	for i: int in 2:
		if not _nodes[i].visible or _slots[i] < 0:
			continue
		var at: Vector2 = _nodes[i].position
		var up: float = maxf(terrain.y_at(at.x) - at.y, 0.0) if at.x < float(terrain.generated_to) - 2.0 else 99.0
		for k: int in 3:
			shadows.flying(at.x - 1.8 + 1.7 * float(k), up, 0.6, 0.15, 0.7)


func update(dt: float, terrain: Terrain, rider: Vector2, tint: Color) -> void:
	var first: int = floori((rider.x - 60.0) / SLOT)
	for n: int in range(first, first + 2):
		var i: int = posmod(n, 2)
		var node: MeshInstance2D = _nodes[i]
		if _slots[i] != n:
			var x: float = (float(n) + 0.35 + 0.3 * float(posmod(hash([terrain.seed_value, n, "birds"]), 100)) / 100.0) * SLOT
			if x + 10.0 > float(terrain.generated_to):
				node.visible = false
				continue
			_slots[i] = n
			_age[i] = -1.0
			_home[i] = Vector2(x, terrain.y_at(x) + 0.02)
			node.visible = n >= 0
			node.rotation = atan(terrain.slope_at(x))
		if _age[i] < 0.0 and rider.x > _home[i].x - 15.0:
			_age[i] = 0.0
		var m: ShaderMaterial = node.material
		var t: float = 0.0
		if _age[i] >= 0.0:
			_age[i] += dt
			t = _age[i]
			node.visible = t < 9.0
		m.set_shader_parameter("flying", clampf(t * 4.0, 0.0, 1.0))
		m.set_shader_parameter("spread", minf(t, 4.0) * 0.9)
		m.set_shader_parameter("tint", tint)
		node.position = _home[i] + Vector2(t * 12.0 + t * t * 0.9, -t * 3.2 - t * t * 0.35 + t * 1.6)
