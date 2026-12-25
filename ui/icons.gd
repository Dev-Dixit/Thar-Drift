class_name Icons
extends RefCounted
## Small flat icons, about 1 unit across, drawn with the same Shape code.

static var _cache: Dictionary = {}


static func release() -> void:
	_cache.clear()
	_material = null


static func get_mesh(name: String) -> ArrayMesh:
	if not _cache.has(name):
		_cache[name] = _draw(name)
	return _cache[name]


static func _draw(name: String) -> ArrayMesh:
	var s: Shape = Shape.new()
	var c: Color = Color.WHITE
	match name:
		"goals":
			s.limb(Vector2(-0.30, 0.46), Vector2(-0.30, -0.46), 0.05, 0.05, c)
			s.poly(PackedVector2Array([Vector2(-0.24, -0.46), Vector2(0.42, -0.36), Vector2(0.24, -0.16), Vector2(0.42, 0.04), Vector2(-0.24, 0.08)]), c)
		"guard":
			s.ellipse(Vector2(0, 0.10), 0.25, 0.28, Color("#96603C"))
			s.ellipse(Vector2(0, -0.17), 0.42, 0.24, Color("#D8433F"), Color("#A62F35"), -0.1)
			s.ellipse(Vector2(0.02, -0.36), 0.20, 0.13, Color("#F7A833"))
			s.limb(Vector2(-0.16, 0.0), Vector2(-0.04, 0.04), 0.045, 0.045, Color("#2B1B26"))
			s.limb(Vector2(0.16, 0.0), Vector2(0.04, 0.04), 0.045, 0.045, Color("#2B1B26"))
			s.stroke(PackedVector2Array([Vector2(-0.34, 0.10), Vector2(-0.17, 0.22), Vector2(0.0, 0.18), Vector2(0.17, 0.22), Vector2(0.34, 0.10)]), 0.12, 0.12, Color("#2B1B26"))
		"riders":
			s.ellipse(Vector2(0, -0.24), 0.20, 0.21, c)
			s.poly(PackedVector2Array([Vector2(-0.38, 0.42), Vector2(-0.33, 0.18), Vector2(-0.17, 0.05), Vector2(0.17, 0.05), Vector2(0.33, 0.18), Vector2(0.38, 0.42)]), c)
		"workshop":
			s.poly(PackedVector2Array([Vector2(0, -0.50), Vector2(0.40, -0.10), Vector2(0, 0.28), Vector2(-0.40, -0.10)]), c)
			s.stroke(PackedVector2Array([Vector2(0, 0.26), Vector2(0.10, 0.36), Vector2(-0.04, 0.42), Vector2(0.08, 0.52)]), 0.07, 0.05, c)
		"settings":
			for k: int in 3:
				var y: float = -0.28 + 0.28 * float(k)
				s.limb(Vector2(-0.42, y), Vector2(0.42, y), 0.038, 0.038, c)
				s.ellipse(Vector2([0.18, -0.16, 0.06][k], y), 0.11, 0.11, c)
		"calm":
			for k: int in 5:
				var turn: float = [-1.15, 1.15, -0.58, 0.58, 0.0][k]
				s.ellipse(Vector2(0, 0.26) + Vector2(sin(turn), -cos(turn)) * 0.32, 0.105, 0.31, Color(1, 1, 1, 1) if k == 4 else Color(1, 1, 1, 0.72), Color.TRANSPARENT, turn)
			s.limb(Vector2(-0.30, 0.40), Vector2(0.30, 0.40), 0.035, 0.035, c)
		"journey":
			s.poly(PackedVector2Array([Vector2(-0.46, -0.24), Vector2(-0.16, -0.36), Vector2(-0.16, 0.26), Vector2(-0.46, 0.38)]), c)
			s.poly(PackedVector2Array([Vector2(-0.10, -0.36), Vector2(0.14, -0.24), Vector2(0.14, 0.38), Vector2(-0.10, 0.26)]), Color(1, 1, 1, 0.72))
			s.poly(PackedVector2Array([Vector2(0.20, -0.24), Vector2(0.48, -0.36), Vector2(0.48, 0.26), Vector2(0.20, 0.38)]), c)
		"daily":
			s.ellipse(Vector2.ZERO, 0.22, 0.22, c)
			for k: int in 8:
				var ray: Vector2 = Vector2.from_angle(TAU * float(k) / 8.0)
				s.limb(ray * 0.34, ray * 0.46, 0.05, 0.05, c)
		"reach":
			s.poly(PackedVector2Array([Vector2(0.14, -0.46), Vector2(0.44, -0.20), Vector2(0.18, 0.08), Vector2(-0.12, -0.18)]), c)
			s.stroke(PackedVector2Array([Vector2(0.14, 0.05), Vector2(0.02, 0.14)]), 0.05, 0.05, c)
			s.stroke(PackedVector2Array([Vector2(-0.18, 0.30), Vector2(-0.44, 0.46)]), 0.05, 0.05, c)
			s.stroke(PackedVector2Array([Vector2(-0.30, 0.02), Vector2(0.10, 0.42)]), 0.09, 0.04, Style.MARIGOLD)
		"beat":
			s.poly(PackedVector2Array([Vector2(-0.36, -0.18), Vector2(0.36, -0.18), Vector2(0.26, 0.36), Vector2(-0.26, 0.36)]), c)
			s.ellipse(Vector2(0, -0.18), 0.38, 0.13, Style.MARIGOLD)
			s.limb(Vector2(0.12, -0.26), Vector2(0.42, -0.48), 0.035, 0.055, c)
		"hop":
			s.stroke(PackedVector2Array([Vector2(-0.46, 0.38), Vector2(-0.34, 0.02), Vector2(-0.16, -0.06), Vector2(0.0, 0.10)]), 0.09, 0.09, c)
			s.stroke(PackedVector2Array([Vector2(0.0, 0.10), Vector2(0.08, -0.26), Vector2(0.24, -0.40), Vector2(0.42, -0.26)]), 0.09, 0.09, Style.MARIGOLD)
			s.ellipse(Vector2(0.0, 0.16), 0.13, 0.05, c)
		"smash":
			s.poly(PackedVector2Array([Vector2(-0.44, 0.38), Vector2(-0.36, -0.02), Vector2(-0.10, -0.16), Vector2(-0.02, 0.10), Vector2(-0.12, 0.38)]), c)
			s.poly(PackedVector2Array([Vector2(0.02, 0.38), Vector2(0.10, 0.08), Vector2(0.08, -0.12), Vector2(0.34, 0.0), Vector2(0.44, 0.38)]), c)
			for ray: Vector2 in [Vector2(-0.22, -0.46), Vector2(0.04, -0.52), Vector2(0.28, -0.42)]:
				s.limb(ray * 0.62, ray, 0.03, 0.04, Style.MARIGOLD)
		"pause":
			s.limb(Vector2(-0.15, -0.26), Vector2(-0.15, 0.26), 0.075, 0.075, c)
			s.limb(Vector2(0.15, -0.26), Vector2(0.15, 0.26), 0.075, 0.075, c)
		"back":
			s.stroke(PackedVector2Array([Vector2(0.14, -0.32), Vector2(-0.18, 0.0), Vector2(0.14, 0.32)]), 0.12, 0.12, c)
		"next":
			s.stroke(PackedVector2Array([Vector2(-0.14, -0.32), Vector2(0.18, 0.0), Vector2(-0.14, 0.32)]), 0.12, 0.12, c)
		"play":
			s.poly(PackedVector2Array([Vector2(-0.22, -0.34), Vector2(0.36, 0.0), Vector2(-0.22, 0.34)]), c)
		"check":
			s.stroke(PackedVector2Array([Vector2(-0.32, 0.02), Vector2(-0.08, 0.26), Vector2(0.34, -0.26)]), 0.14, 0.14, c)
		"lock":
			s.stroke(PackedVector2Array([Vector2(-0.19, -0.02), Vector2(-0.19, -0.22), Vector2(-0.12, -0.36), Vector2(0.0, -0.41), Vector2(0.12, -0.36), Vector2(0.19, -0.22), Vector2(0.19, -0.02)]), 0.09, 0.09, c)
			s.rect(-0.30, -0.06, 0.60, 0.46, c)
		"flower":
			return Props.marigold()
		"ring":
			s.ellipse(Vector2.ZERO, 0.34, 0.34, Color(1, 1, 1, 0.28), Color.TRANSPARENT, 0.0, 64)
	return s.build()


## An icon ready to be added to a control, centred on its own origin.
static func make(name: String, size: float, color: Color = Color.WHITE) -> MeshInstance2D:
	var node: MeshInstance2D = MeshInstance2D.new()
	node.mesh = get_mesh(name)
	node.material = soft_material()
	node.scale = Vector2(size, size) * (1.55 if name == "flower" else 1.0)
	node.modulate = color
	return node


static var _material: ShaderMaterial = null


static func soft_material() -> ShaderMaterial:
	if _material == null:
		_material = ShaderMaterial.new()
		_material.shader = load("res://render/shaders/icon.gdshader")
	return _material
