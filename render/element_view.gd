class_name ElementView
extends Node2D
## Draws the obstacles and rideable things near the camera with pooled nodes.
## Two parents: things behind the sand line and things on top of it.

const GRAVITY: float = 26.0
const POOL_SIZES: PackedInt32Array = [8, 4, 3, 5, 2, 4, 3, 0, 2, 3, 3, 2, 5, 0, 0, 0, 0, 0, 0]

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
	_wall_soft.set_shader_parameter("quiet", 0.90)
	_wall_soft.set_shader_parameter("sun", 0.5)
	_gap_soft.set_shader_parameter("flat_tint", 1.0)
	_water.shader = load("res://render/shaders/water.gdshader")
	for v: int in 4:
		_meshes["rock%d" % v] = Props.rock(v)
		_meshes["pot%d" % v] = Props.pot(v)
		_meshes["awning%d" % v] = Props.awning(v)
		_meshes["beam%d" % v] = Props.beam(v)
	_meshes["cart"] = Props.hay_cart()
	_meshes["wheel"] = Props.wheel()
	_meshes["post"] = Props.guard_post()
	_meshes["flags"] = Props.flags()
	for kind: int in POOL_SIZES.size():
		var pool: Array[MeshInstance2D] = []
		for i: int in POOL_SIZES[kind]:
			pool.append(_make_node(kind))
		_free.append(pool)


## Walls are rare, and what nobody sees is not sent to the graphics chip.
func _walls_shown() -> bool:
	return _free[Element.Kind.WALL].size() < POOL_SIZES[Element.Kind.WALL] or _free[Element.Kind.ROOF].size() < POOL_SIZES[Element.Kind.ROOF]


func hush(her: Vector2, kite: Vector2, metre: float) -> void:
	if not _walls_shown():
		return
	_wall_soft.set_shader_parameter("metre", metre)
	_wall_soft.set_shader_parameter("her", her)
	_wall_soft.set_shader_parameter("kite", kite)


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
		Element.Kind.WALL, Element.Kind.ROOF:
			node.material = _wall_soft
			node.mesh = ArrayMesh.new()
		Element.Kind.CART:
			node.mesh = _meshes["cart"]
			for x: float in [-0.92, 0.92]:
				var wheel: MeshInstance2D = MeshInstance2D.new()
				wheel.mesh = _meshes["wheel"]
				wheel.material = _soft
				wheel.position = Vector2(x, -0.44)
				node.add_child(wheel)
		Element.Kind.CRUMBLE:
			node.material = _gap_soft
			node.mesh = ArrayMesh.new()
			var slabs: Puppet = Puppet.new(false)
			slabs.mesh = ArrayMesh.new()
			slabs.visible = false
			node.set_meta("slabs", slabs)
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
	if kind == Element.Kind.WATER or kind == Element.Kind.RAVINE or kind == Element.Kind.CRUMBLE:
		front.add_child(node)
		if kind == Element.Kind.CRUMBLE:
			front.add_child(node.get_meta("slabs") as Puppet)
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
	elif e.kind == Element.Kind.CRUMBLE:
		(node.get_meta("slabs") as Puppet).visible = false
	_free[e.kind].append(node)
	_active.erase(id)


func paint(near: Color) -> void:
	_gap_soft.set_shader_parameter("tint", Vector4(near.r, near.g, near.b, 1.0))


func update(terrain: Terrain, left: float, right: float, sag: float, dt: float = 0.0) -> void:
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
			Element.Kind.CART:
				_roll(terrain, e, node, dt)
			Element.Kind.CRUMBLE:
				_crumble(e, node, dt)
			Element.Kind.ROPE:
				var m: ShaderMaterial = node.material
				m.set_shader_parameter("load_amount", e.load_amount * sag)
				m.set_shader_parameter("load_x", e.load_x - e.x0)
			Element.Kind.AWNING:
				# The cloth gives way and swings back after a bounce.
				e.bounce_age += dt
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


## Shadows of the things she can meet, and the glow of town windows.
func cast(shadows: Shadows, lamp: float) -> void:
	for id: int in _active:
		var entry: Array = _active[id]
		var e: Element = entry[0]
		if e.broken:
			continue
		var middle: float = (e.x0 + e.x1) * 0.5
		match e.kind:
			Element.Kind.ROCK:
				shadows.standing(middle, e.x1 - e.x0, e.h * 0.8, Shadows.Look.BLOB, 1.1)
			Element.Kind.POT:
				shadows.standing(middle, 1.0, 1.0, Shadows.Look.BLOB, 1.1)
			Element.Kind.CART:
				shadows.standing(middle, 3.0, 1.2, Shadows.Look.BLOB, 1.1)
			Element.Kind.BEAM:
				shadows.standing(middle, 2.4, 2.6, Shadows.Look.ARCH, 0.9)
			Element.Kind.POST:
				shadows.standing(e.x0, 3.2, 3.4, Shadows.Look.WALL)
				shadows.standing(e.x0 + 4.2, 2.4, 1.6, Shadows.Look.BLOB)
				shadows.pool(e.x0 + 0.5, 5.0, Color(1.0, 0.66, 0.30, 0.35 * lamp))
			Element.Kind.AWNING:
				shadows.flying(middle, 1.0, e.x1 - e.x0, 0.6, 1.2)
			Element.Kind.ROOF, Element.Kind.WALL:
				# Windows of a row of houses, one pool every few metres.
				var n: int = clampi(int((e.x1 - e.x0) / 9.0), 1, 5)
				for k: int in n:
					shadows.pool(lerpf(e.x0, e.x1, (float(k) + 0.5) / float(n)), 5.0, Color(1.0, 0.66, 0.30, 0.30 * lamp))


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
		Element.Kind.BEAM:
			var middle: float = (e.x0 + e.x1) * 0.5
			node.mesh = _meshes["beam%d" % e.variant]
			node.position = Vector2(middle, terrain.y_at(middle))
			node.rotation = atan(terrain.slope_at(middle)) * 0.5
		Element.Kind.CART:
			e.bounce_age = 99.0
			_roll(terrain, e, node, 0.0)
		Element.Kind.ROOF:
			node.position = Vector2(e.x0, 0.0)
			_build_houses(terrain, e, node)
		Element.Kind.CRUMBLE:
			node.position = Vector2.ZERO
			_build_crumble(terrain, e, node)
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
	var wide: float = (e.x1 - e.x0) / 7.0
	node.transform = Transform2D(Vector2(wide, rise * wide), Vector2(0.0, 1.0), Vector2(e.x0, e.y0 + 0.35))


## The cart rolls along, and its hay is pressed flat when she bounces on it.
func _roll(terrain: Terrain, e: Element, node: MeshInstance2D, dt: float) -> void:
	node.visible = not e.broken
	var middle: float = (e.x0 + e.x1) * 0.5
	node.position = Vector2(middle, terrain.y_at(middle) + 0.02)
	node.rotation = atan(terrain.slope_at(middle))
	e.bounce_age += dt
	var t: float = e.bounce_age
	node.scale.y = 1.0 - 0.22 * exp(-t * 5.0) * cos(t * 20.0) if t < 1.5 else 1.0
	for wheel: Node in node.get_children():
		(wheel as MeshInstance2D).rotation = middle / 0.46


## Loose slabs tremble under her weight, then drop one after the other.
func _crumble(e: Element, node: MeshInstance2D, dt: float) -> void:
	var slabs: Puppet = node.get_meta("slabs")
	node.visible = e.open
	if e.clock < 0.0 or (e.open and e.touch > 3.0):
		slabs.visible = not e.open
		return
	if e.open:
		e.touch += dt
	var count: int = _slab_count(e)
	var wide: float = (e.x1 - e.x0) / float(count)
	var ys: PackedFloat32Array = slabs.get_meta("ys")
	for k: int in count:
		var shake: float = 0.0 if e.open else minf(e.clock, 0.7) * 0.07
		var t: float = maxf(e.touch - 0.05 * float(k), 0.0)
		var wave: float = float(k) * 2.4 + e.clock * 50.0 + t * 20.0
		slabs.set_bone(k, Vector2(e.x0 + (float(k) + 0.5) * wide, ys[k] + shake * sin(wave) + 0.5 * GRAVITY * t * t), shake * 0.5 * cos(wave) + t * (0.9 if k % 2 == 0 else -0.7))
	slabs.push()


static func _slab_count(e: Element) -> int:
	return clampi(roundi((e.x1 - e.x0) / 1.9), 3, 20)


func _build_crumble(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
	_build_gap(terrain, e, node)
	node.visible = e.open
	var slabs: Puppet = node.get_meta("slabs")
	var s: Shape = Shape.new()
	var count: int = _slab_count(e)
	var wide: float = (e.x1 - e.x0) / float(count)
	var ys: PackedFloat32Array = PackedFloat32Array()
	for k: int in count:
		var x: float = e.x0 + (float(k) + 0.5) * wide
		var y: float = terrain.y_at(x)
		var a: float = terrain.y_at(x - wide * 0.5) - y
		var b: float = terrain.y_at(x + wide * 0.5) - y
		var h: float = wide * 0.5 - 0.035
		var tone: Color = Props.STONE_LIGHT if k % 2 == 0 else Props.STONE_LIGHT.lerp(Props.STONE, 0.45)
		s.tag = k
		s.poly(PackedVector2Array([Vector2(-h, a - 0.05), Vector2(h, b - 0.05), Vector2(h * 0.86, b + 0.62), Vector2(h * 0.1, (a + b) * 0.5 + 0.92), Vector2(-h * 0.9, a + 0.55)]), tone, Props.STONE_SHADE)
		var jag: float = 0.25 if k % 3 == 0 else -0.2
		s.stroke(PackedVector2Array([Vector2(jag * wide, (a + b) * 0.5 - 0.03), Vector2(jag * wide * 0.4, (a + b) * 0.5 + 0.28), Vector2(jag * wide * 0.9, (a + b) * 0.5 + 0.6)]), 0.07, 0.02, Props.STONE_DARK)
		ys.append(y)
		slabs.set_bone(k, Vector2(x, y), 0.0)
	s.build(slabs.mesh as ArrayMesh)
	slabs.set_meta("ys", ys)
	slabs.visible = not e.open
	slabs.push()
	e.touch = 0.0


## A row of houses whose flat roofs make one line to ride on.
func _build_houses(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
	var s: Shape = Shape.new()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = e.id
	var length: float = e.x1 - e.x0
	var count: int = maxi(roundi(length / 9.0), 1)
	var w: float = length / float(count)
	for k: int in count:
		var x: float = float(k) * w
		var top0: float = lerpf(e.y0, e.y1, x / length)
		var top1: float = lerpf(e.y0, e.y1, (x + w) / length)
		var foot: float = maxf(terrain.y_at(e.x0 + x), terrain.y_at(e.x0 + x + w)) + 1.2
		var wash: Color = [Props.STONE_LIGHT, Color("#C9A7A0"), Color("#E3B77C"), Color("#A9B7C4")][rng.randi_range(0, 3)]
		if e.theme == MomentSim.ROOFTOPS + 1:
			wash = Scenery.BLUES[rng.randi_range(0, Scenery.BLUES.size() - 1)]
		s.poly(PackedVector2Array([Vector2(x + 0.05, top0 + 0.1), Vector2(x + w - 0.05, top1 + 0.1), Vector2(x + w - 0.05, foot), Vector2(x + 0.05, foot)]), wash, wash.lerp(Props.STONE_SHADE, 0.55))
		var tall: float = foot - 1.2 - maxf(top0, top1)
		for j: int in 3:
			var wx: float = x + w * (0.2 + 0.3 * float(j))
			var wy: float = lerpf(top0, top1, 0.2 + 0.3 * float(j)) + 0.95
			if tall > 2.4:
				s.poly(Shape.arch(wx - 0.38, wy, 0.76, minf(1.15, tall - 1.6)), Props.STONE_DARK)
				s.rect(wx - 0.52, wy + minf(1.15, tall - 1.6), 1.04, 0.13, wash.lightened(0.15))
		if tall > 4.6:
			s.poly(Shape.arch(x + w * 0.5 - 0.6, foot - 3.3, 1.2, 2.4), [Props.TEAL, Props.CRIMSON, Props.INDIGO][rng.randi_range(0, 2)].darkened(0.15))
	# The edge she slides on, with bunting underneath.
	var rise: float = (e.y1 - e.y0)
	s.poly(PackedVector2Array([Vector2(-0.35, e.y0), Vector2(length + 0.35, e.y1), Vector2(length + 0.35, e.y1 + 0.34), Vector2(-0.35, e.y0 + 0.34)]), Color("#F7DDB2"), Props.STONE)
	var flags: int = int(length / 0.9)
	for k: int in flags:
		var x: float = (float(k) + 0.5) * length / float(flags)
		var y: float = e.y0 + rise * x / length + 0.33
		s.point_sway = PackedInt32Array([0, 0, 1])
		s.poly(PackedVector2Array([Vector2(x - 0.24, y), Vector2(x + 0.24, y), Vector2(x, y + 0.42)]), Props.CLOTHS[(k + e.variant) % Props.CLOTHS.size()])
	s.build(node.mesh as ArrayMesh)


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
	if e.theme == MomentSim.ROOFTOPS + 1:
		_hang_washing(s, e)
	var pennants: int = int((e.x1 - e.x0) / 0.95) if e.theme != MomentSim.ROOFTOPS + 1 else 0
	for k: int in pennants:
		var x: float = (float(k) + 0.5) * 0.95
		var y: float = e.rope_y(e.x0 + x, 0.7) + 0.06
		var tone: Color = Props.CLOTHS[(k + e.variant) % Props.CLOTHS.size()]
		s.point_sway = PackedInt32Array([0, 0, 1, 2, 1])
		s.poly(PackedVector2Array([Vector2(x - 0.26, y), Vector2(x + 0.26, y), Vector2(x + 0.13, y + 0.32), Vector2(x, y + 0.62), Vector2(x - 0.13, y + 0.32)]), tone)
	s.build(node.mesh as ArrayMesh)
	(node.material as ShaderMaterial).set_shader_parameter("span", span)


## Shirts and long cloths instead of flags between the roofs of the town.
func _hang_washing(s: Shape, e: Element) -> void:
	var x: float = 0.9
	var k: int = e.variant
	while x < e.x1 - e.x0 - 1.6:
		var y: float = e.rope_y(e.x0 + x, 0.7) + 0.05
		var tone: Color = Props.CLOTHS[k % Props.CLOTHS.size()]
		if k % 3 == 0:
			s.point_sway = PackedInt32Array([0, 0, 3, 3])
			s.poly(PackedVector2Array([Vector2(x, y), Vector2(x + 1.5, y), Vector2(x + 1.45, y + 1.75), Vector2(x + 0.05, y + 1.7)]), tone, tone.darkened(0.18))
			x += 1.85
		else:
			s.point_sway = PackedInt32Array([0, 0, 1, 1, 2, 2, 1, 1])
			s.poly(PackedVector2Array([Vector2(x + 0.25, y), Vector2(x + 0.85, y), Vector2(x + 1.25, y + 0.42), Vector2(x + 0.95, y + 0.58), Vector2(x + 0.88, y + 1.15), Vector2(x + 0.22, y + 1.15), Vector2(x + 0.15, y + 0.58), Vector2(x - 0.15, y + 0.42)]), tone, tone.darkened(0.15))
			x += 1.6
		k += 1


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
	if e.theme == MomentSim.BRIDGE + 1:
		# Missing planks: the bridge itself shows them.
		(node.mesh as ArrayMesh).clear_surfaces()
	else:
		_build_gap(terrain, e, node)
	var flags: MeshInstance2D = node.get_meta("flags")
	var fx: float = e.x0 - 11.0
	flags.visible = true
	flags.position = Vector2(fx, terrain.y_at(fx + 0.8))


func _build_gap(terrain: Terrain, e: Element, node: MeshInstance2D) -> void:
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
