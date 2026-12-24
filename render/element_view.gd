class_name ElementView
extends Node2D
## Draws the obstacles and rideable things near the camera with pooled nodes.
## Two parents: things behind the sand line and things on top of it.

const POOL_SIZES: PackedInt32Array = [6, 4, 3, 3, 2, 3, 3, 0, 2]

var front: Node2D = Node2D.new()
var _back: Node2D = Node2D.new()
var _free: Array[Array] = []
var _active: Dictionary = {}
var _meshes: Dictionary = {}
var _soft: ShaderMaterial = ShaderMaterial.new()
var _wall_soft: ShaderMaterial = ShaderMaterial.new()
var _gap_soft: ShaderMaterial = ShaderMaterial.new()
var _water: ShaderMaterial = ShaderMaterial.new()
var _flags: Array[MeshInstance2D] = []


func _init() -> void:
	add_child(_back)
	var soft: Shader = load("res://render/shaders/soft.gdshader")
	for m: ShaderMaterial in [_soft, _wall_soft, _gap_soft]:
		m.shader = soft
	_wall_soft.set_shader_parameter("haze", 0.22)
	_gap_soft.set_shader_parameter("flat_tint", 1.0)
	_water.shader = load("res://render/shaders/water.gdshader")
	for v: int in 4:
		_meshes["rock%d" % v] = Props.rock(v)
		_meshes["pot%d" % v] = Props.pot(v)
		_meshes["awning%d" % v] = Props.awning(v)
	_meshes["post"] = Props.guard_post()
	_meshes["flags"] = Props.flags()
	for kind: int in POOL_SIZES.size():
		var pool: Array[MeshInstance2D] = []
		for i: int in POOL_SIZES[kind]:
			pool.append(_make_node(kind))
		_free.append(pool)


func _make_node(kind: int) -> MeshInstance2D:
	var node: MeshInstance2D = MeshInstance2D.new()
	node.visible = false
	node.material = _soft
	match kind:
		Element.Kind.ROPE:
			var m: ShaderMaterial = ShaderMaterial.new()
			m.shader = load("res://render/shaders/rope.gdshader")
			node.material = m
			node.mesh = ArrayMesh.new()
		Element.Kind.WALL:
			node.material = _wall_soft
			node.mesh = ArrayMesh.new()
		Element.Kind.WATER:
			node.material = _water
			node.mesh = ArrayMesh.new()
		Element.Kind.RAVINE:
			node.material = _gap_soft
			node.mesh = ArrayMesh.new()
			var pair: MeshInstance2D = MeshInstance2D.new()
			pair.mesh = _meshes["flags"]
			pair.material = _soft
			pair.visible = false
			node.set_meta("flags", pair)
			_back.add_child(pair)
			_flags.append(pair)
	if kind == Element.Kind.WATER or kind == Element.Kind.RAVINE:
		front.add_child(node)
	else:
		_back.add_child(node)
	return node


func forget() -> void:
	for id: int in _active.keys():
		_release(id)


func _release(id: int) -> void:
	var entry: Array = _active[id]
	var node: MeshInstance2D = entry[1]
	var e: Element = entry[0]
	node.visible = false
	if e.kind == Element.Kind.RAVINE:
		(node.get_meta("flags") as MeshInstance2D).visible = false
	_free[e.kind].append(node)
	_active.erase(id)


func paint(near: Color) -> void:
	_gap_soft.set_shader_parameter("tint", Vector4(near.r, near.g, near.b, 1.0))


func update(terrain: Terrain, left: float, right: float, sag: float) -> void:
	for id: int in _active.keys():
		var entry: Array = _active[id]
		var e: Element = entry[0]
		if e.x1 < left - 9.0:
			_release(id)
			continue
		var node: MeshInstance2D = entry[1]
		match e.kind:
			Element.Kind.ROCK, Element.Kind.POT:
				node.visible = not e.broken
			Element.Kind.ROPE:
				var m: ShaderMaterial = node.material
				m.set_shader_parameter("load_amount", e.load_amount * sag)
				m.set_shader_parameter("load_x", e.load_x - e.x0)
			Element.Kind.AWNING:
				# The cloth gives way and swings back after a bounce.
				e.bounce_age += 1.0 / 60.0
				var t: float = e.bounce_age
				node.scale.y = 1.0 + 0.10 * exp(-t * 5.0) * cos(t * 24.0) if t < 1.5 else 1.0
	for e: Element in terrain.elements:
		if e.x0 > right + 14.0:
			break
		if e.kind == Element.Kind.FLOWERS or e.x1 < left - 9.0 or _active.has(e.id) or e.x1 + 4.0 > float(terrain.generated_to):
			continue
		var pool: Array = _free[e.kind]
		if pool.is_empty():
			continue
		var node: MeshInstance2D = pool.pop_back()
		_active[e.id] = [e, node]
		_show(terrain, e, node)
		return


func _show(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
	node.visible = not e.broken
	match e.kind:
		Element.Kind.ROCK, Element.Kind.POT:
			var middle: float = (e.x0 + e.x1) * 0.5
			var is_rock: bool = e.kind == Element.Kind.ROCK
			node.mesh = _meshes[("rock%d" if is_rock else "pot%d") % e.variant]
			node.position = Vector2(middle, terrain.y_at(middle) + 0.06)
			node.rotation = atan(terrain.slope_at(middle)) * (1.0 if is_rock else 0.4)
			node.scale = Vector2.ONE * (e.h if is_rock else 1.28)
		Element.Kind.AWNING:
			node.mesh = _meshes["awning%d" % e.variant]
			node.position = Vector2(e.x0, e.y1)
			node.rotation = 0.0
			node.scale = Vector2.ONE
			node.position.y = e.y1
			node.skew = 0.0
			_tilt(node, e)
		Element.Kind.POST:
			node.mesh = _meshes["post"]
			node.position = Vector2(e.x0, terrain.y_at(e.x0 + 1.0) + 0.1)
			node.rotation = atan(terrain.slope_at(e.x0 + 2.0)) * 0.7
		Element.Kind.ROPE:
			node.position = Vector2(e.x0, 0.0)
			_build_rope(terrain, e, node)
		Element.Kind.WALL:
			node.position = Vector2(e.x0, 0.0)
			_build_wall(terrain, e, node)
		Element.Kind.WATER:
			node.position = Vector2(e.x0, 0.0)
			_build_water(terrain, e, node)
		Element.Kind.RAVINE:
			node.position = Vector2.ZERO
			_build_ravine(terrain, e, node)


## Slants the canopy so its cloth follows the line she bounces on.
func _tilt(node: MeshInstance2D, e: Element) -> void:
	var rise: float = (e.y1 - (e.y0 + 0.35)) / (e.x1 - e.x0)
	node.transform = Transform2D(Vector2(1.0, rise), Vector2(0.0, 1.0), Vector2(e.x0, e.y0 + 0.35))


func _build_rope(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
	var s: Shape = Shape.new()
	var spans: int = e.poles.size() - 1
	var span: float = (e.x1 - e.x0) / float(spans)
	for i: int in spans + 1:
		var x: float = float(i) * span
		s.tag = 3
		s.limb(Vector2(x, terrain.y_at(e.x0 + x) + 0.6), Vector2(x, e.poles[i] - 0.25), 0.09, 0.07, Props.WOOD)
		s.ellipse(Vector2(x, e.poles[i] - 0.32), 0.12, 0.12, Props.MARIGOLD, Color.TRANSPARENT, 0.0, 12)
		s.tag = 0
	var line: PackedVector2Array = PackedVector2Array()
	var count: int = int(e.x1 - e.x0)
	for k: int in count * 2 + 1:
		var x: float = minf(float(k) * 0.5, e.x1 - e.x0 - 0.001)
		line.append(Vector2(x, e.rope_y(e.x0 + x, 0.7) + 0.03))
	s.stroke(line, 0.085, 0.085, Color("#7A4A3A"))
	var pennants: int = int((e.x1 - e.x0) / 0.95)
	for k: int in pennants:
		var x: float = (float(k) + 0.5) * 0.95
		var y: float = e.rope_y(e.x0 + x, 0.7) + 0.06
		var tone: Color = Props.CLOTHS[(k + e.variant) % Props.CLOTHS.size()]
		s.point_sway = PackedInt32Array([0, 0, 1, 2, 1])
		s.poly(PackedVector2Array([Vector2(x - 0.26, y), Vector2(x + 0.26, y), Vector2(x + 0.13, y + 0.32), Vector2(x, y + 0.62), Vector2(x - 0.13, y + 0.32)]), tone)
	s.build(node.mesh as ArrayMesh)
	(node.material as ShaderMaterial).set_shader_parameter("span", span)


func _build_wall(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
	var s: Shape = Shape.new()
	var length: float = e.x1 - e.x0
	var count: int = maxi(roundi(length / 7.5), 3)
	var w: float = length / float(count)
	for k: int in count:
		var x: float = float(k) * w
		var top: float = terrain.y_at(e.x0 + x + w * 0.5) - e.h
		var tower: bool = k == 0 or k == count - 1
		if tower:
			top -= 1.5
		var foot: float = maxf(terrain.y_at(e.x0 + x), terrain.y_at(e.x0 + x + w)) + 1.2
		var spread: float = 0.35 if tower else 0.0
		s.poly(PackedVector2Array([Vector2(x - 0.05, top), Vector2(x + w + 0.05, top), Vector2(x + w + 0.05 + spread, foot), Vector2(x - 0.05 - spread, foot)]), Props.STONE_LIGHT, Props.STONE_SHADE)
		var teeth: int = 5
		for j: int in teeth:
			var tx: float = x + (float(j) + 0.18) * w / float(teeth)
			var tw: float = w / float(teeth) * 0.64
			s.poly(PackedVector2Array([Vector2(tx, top + 0.1), Vector2(tx, top - 0.5), Vector2(tx + tw * 0.5, top - 0.85), Vector2(tx + tw, top - 0.5), Vector2(tx + tw, top + 0.1)]), Props.STONE_LIGHT)
		s.rect(x - 0.12, top + 0.75, w + 0.24, 0.26, Props.STONE_SHADE)
		if tower:
			s.poly(Shape.arch(x + w * 0.5 - 0.55, top + 2.0, 1.1, 1.9, 9), Props.STONE_DARK)
		else:
			for j: int in 2:
				var ax: float = x + w * (0.28 + 0.44 * float(j))
				s.poly(Shape.arch(ax - 0.62, top + 1.75, 1.24, 2.1, 9), Props.STONE_SHADE)
				s.poly(Shape.arch(ax - 0.40, top + 2.05, 0.80, 1.8, 9), Props.STONE_DARK)
				s.rect(ax - 0.78, top + 3.85, 1.56, 0.20, Props.STONE_LIGHT)
	s.build(node.mesh as ArrayMesh)


func _build_water(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
	var v: PackedVector2Array = PackedVector2Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var c: PackedColorArray = PackedColorArray()
	var index: PackedInt32Array = PackedInt32Array()
	var count: int = int(e.x1 - e.x0)
	for i: int in count + 1:
		var x: float = minf(float(i), e.x1 - e.x0)
		var y: float = terrain.y_at(e.x0 + x)
		var ends: float = smoothstep(0.0, 5.0, minf(x, e.x1 - e.x0 - x))
		v.append_array(PackedVector2Array([Vector2(x, y), Vector2(x, y), Vector2(x, y + 0.02 + 0.85 * ends), Vector2(x, y + 0.02 + 0.98 * ends)]))
		uv.append_array(PackedVector2Array([Vector2(e.x0 + x, -1), Vector2(e.x0 + x, 0), Vector2(e.x0 + x, 0.9), Vector2(e.x0 + x, 1)]))
		c.append_array(PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, ends), Color(1, 1, 1, ends), Color(1, 1, 1, 0)]))
		if i > 0:
			var b: int = i * 4 - 4
			for q: int in 3:
				index.append_array(PackedInt32Array([b + q, b + q + 4, b + q + 5, b + q, b + q + 5, b + q + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = c
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = node.mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


## Two cliff edges and a dark, hazy bottom. Tones are brightness of the sand.
func _build_ravine(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = e.id
	var dark: Color = Color(0.52, 0.50, 0.58)
	var y0: float = terrain.y_at(e.x0)
	var y1: float = terrain.y_at(e.x1)
	s.poly(PackedVector2Array([Vector2(e.x0 - 0.2, y0 + 2.5), Vector2(e.x1 + 0.2, y1 + 2.5), Vector2(e.x1 + 0.2, y1 + 40.0), Vector2(e.x0 - 0.2, y0 + 40.0)]), Color(dark, 0.0), Color(dark, 1.0))
	for side: int in 2:
		var x: float = e.x0 if side == 0 else e.x1
		var y: float = y0 if side == 0 else y1
		var inward: float = 1.0 if side == 0 else -1.0
		var points: PackedVector2Array = PackedVector2Array([Vector2(x - inward * 0.9, terrain.y_at(x - inward * 0.9)), Vector2(x, y + 0.01)])
		var out: float = 0.0
		for k: int in 6:
			var depth: float = 0.5 + 2.6 * float(k)
			out = rng.randf_range(0.05, 0.42)
			points.append(Vector2(x + inward * out, y + depth))
			points.append(Vector2(x + inward * out * 0.85, y + depth + 1.9))
		points.append(Vector2(x + inward * 0.5, y + 40.0))
		for k: int in range(6, -1, -1):
			points.append(Vector2(x - inward * (0.10 + 0.26 * float(k % 2)), y + 1.1 + 2.6 * float(k)))
		s.poly(points, Color(0.66, 0.62, 0.70), Color(0.46, 0.44, 0.54))
	s.build(node.mesh as ArrayMesh)
	var flags: MeshInstance2D = node.get_meta("flags")
	var fx: float = e.x0 - 11.0
	flags.visible = true
	flags.position = Vector2(fx, terrain.y_at(fx + 0.8))
