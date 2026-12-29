class_name MomentView
extends RefCounted
## Draws the big moments: the places they happen in, the camels, the falling
## bridge, the tunnel and the storm. Reads the simulation only.

const SLOTS: int = 8
const HIGH_SLOTS: int = 4
const CAMELS: int = 7
const PLANKS: int = 100
const POSTS: int = 28
const POST_EVERY: int = 4
## Width of one piece of scenery for each kind, 0 for none.
const WIDE: PackedFloat32Array = [Scenery.TOWN_WIDE, 0.0, Scenery.CROWD_WIDE, 31.0, Scenery.GORGE_WIDE, Scenery.WELL_WIDE]

## The nodes, in the order they are put into the world.
var back: Node2D = Node2D.new()
var deck: Node2D = Node2D.new()
var camels: Node2D = Node2D.new()
var roof: MeshInstance2D = MeshInstance2D.new()
var _inner: MeshInstance2D = MeshInstance2D.new()
## These two cover the screen.
var storm: MeshInstance2D = MeshInstance2D.new()
var dark: MeshInstance2D = MeshInstance2D.new()
## 0 to 1: how much of the picture belongs to a deep place.
var deep: float = 0.0

var _library: Dictionary = {}
var _slots: Array[MeshInstance2D] = []
var _at: PackedInt32Array = PackedInt32Array()
var _high: Array[MeshInstance2D] = []
var _high_at: PackedInt32Array = PackedInt32Array()
var _herd: Array[Puppet] = []
var _shown: Array[Element] = []
var _camel_meshes: Array[ArrayMesh] = []
var _planks: MultiMeshInstance2D = MultiMeshInstance2D.new()
var _posts: MultiMeshInstance2D = MultiMeshInstance2D.new()
var _soft: ShaderMaterial = ShaderMaterial.new()
var _hazy: ShaderMaterial = ShaderMaterial.new()
var _flat: ShaderMaterial = ShaderMaterial.new()
var _far: ShaderMaterial = ShaderMaterial.new()
var _town: ShaderMaterial = ShaderMaterial.new()
var _tunnel: Element = null
var _clock: float = 0.0


func _init(quad: ArrayMesh) -> void:
	var soft: Shader = load("res://render/shaders/soft.gdshader")
	for m: ShaderMaterial in [_soft, _hazy, _flat, _far, _town]:
		m.shader = soft
	_soft.set_shader_parameter("haze", 0.0)
	_hazy.set_shader_parameter("haze", 0.40)
	_far.set_shader_parameter("haze", 0.12)
	_town.set_shader_parameter("haze", 0.17)
	_town.set_shader_parameter("sun", 0.55)
	_town.set_shader_parameter("quiet", 0.86)
	_flat.set_shader_parameter("flat_tint", 1.0)
	_flat.set_shader_parameter("haze", 0.20)
	for v: int in 3:
		_library["town%d" % v] = Scenery.town(v)
		_library["crowd%d" % v] = Scenery.crowd(v)
		_library["sky%d" % v] = Scenery.sky_kites(v)
		_library["camp%d" % v] = Scenery.camp(v)
		_library["gorge%d" % v] = Scenery.gorge(v)
		_library["well%d" % v] = Scenery.well_wall(v)
	_library["needle"] = Scenery.needle()
	_library["niches"] = Scenery.niches()
	_inner.mesh = ArrayMesh.new()
	_inner.visible = false
	back.add_child(_inner)
	for i: int in SLOTS:
		_slots.append(_node(back))
		_at.append(-999999)
	for i: int in HIGH_SLOTS:
		_high.append(_node(back))
		_high_at.append(-999999)
	for v: int in 4:
		_camel_meshes.append(Scenery.camel(v))
	for i: int in CAMELS:
		var p: Puppet = Puppet.new(false)
		p.visible = false
		_herd.append(p)
		_shown.append(null)
		camels.add_child(p)
	_fill_deck(_posts, Scenery.bridge_post(), POSTS)
	_fill_deck(_planks, Scenery.plank(), PLANKS)
	var cave: ShaderMaterial = ShaderMaterial.new()
	cave.shader = load("res://render/shaders/cave.gdshader")
	roof.material = cave
	roof.mesh = ArrayMesh.new()
	var wall: ShaderMaterial = ShaderMaterial.new()
	wall.shader = cave.shader
	wall.set_shader_parameter("inside", 1.0)
	wall.set_shader_parameter("stone", Color("#7A4A40"))
	_inner.material = wall
	roof.visible = false
	for pair: Array in [[storm, "storm_wall"], [dark, "dark"]]:
		var node: MeshInstance2D = pair[0]
		node.mesh = quad
		var m: ShaderMaterial = ShaderMaterial.new()
		m.shader = load("res://render/shaders/%s.gdshader" % pair[1])
		node.material = m
		node.visible = false


## Where the walls keep quiet: behind her and behind her kite.
func hush(her: Vector2, kite: Vector2, metre: float) -> void:
	if _slots[0].visible or _slots[1].visible or _slots[2].visible or _slots[3].visible:
		_town.set_shader_parameter("metre", metre)
		_town.set_shader_parameter("her", her)
		_town.set_shader_parameter("kite", kite)


func _node(parent: Node2D) -> MeshInstance2D:
	var node: MeshInstance2D = MeshInstance2D.new()
	node.material = _soft
	node.visible = false
	parent.add_child(node)
	return node


func _fill_deck(node: MultiMeshInstance2D, mesh: ArrayMesh, count: int) -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.mesh = mesh
	mm.instance_count = count
	mm.visible_instance_count = 0
	node.multimesh = mm
	node.material = _soft
	deck.add_child(node)


## Things that are drawn at places far from where their node is.
func ready() -> void:
	Shape.never_cull(_planks)
	Shape.never_cull(_posts)


func forget() -> void:
	_at.fill(-999999)
	_high_at.fill(-999999)
	_tunnel = null
	roof.visible = false
	_inner.visible = false
	deep = 0.0
	for list: Array in [_slots, _high, _herd]:
		for node: Node2D in list:
			node.visible = false
	_shown.fill(null)


func warm_up() -> void:
	var names: Array = _library.keys()
	for i: int in SLOTS:
		_slots[i].mesh = _library[names[i]]
		_slots[i].visible = true
	for i: int in CAMELS:
		_herd[i].mesh = _camel_meshes[i % 4]
		_herd[i].visible = true
	_planks.multimesh.visible_instance_count = 2
	_posts.multimesh.visible_instance_count = 2
	for node: MeshInstance2D in [storm, dark, roof, _inner]:
		node.visible = true


func paint(near: Color, horizon: Color, dim: float) -> void:
	_flat.set_shader_parameter("tint", Vector4(near.r, near.g, near.b, 1.0))
	var m: ShaderMaterial = storm.material
	var sand: Color = Color("#C27A45").lerp(near, 0.25)
	m.set_shader_parameter("color", sand.darkened(0.45 * dim))
	m.set_shader_parameter("light", Color("#F6C98B").lerp(horizon, 0.35).darkened(0.35 * dim))
	m.set_shader_parameter("dark", Color("#5B2E27").darkened(0.45 * dim))
	(dark.material as ShaderMaterial).set_shader_parameter("daylight", horizon.lerp(Color("#FFF3D6"), 0.6))


func update(dt: float, run: RunSim, alpha: float, camera: CameraRig, screen: Vector2) -> void:
	_clock += dt
	var left: float = camera.left()
	var right: float = camera.right()
	_scenery(run.terrain, left, right)
	_walk(dt, run, left, right)
	_bridge(run, left, right)
	_cave(run, left, right)
	_cover(dt, run, alpha, camera, screen)


# --------------------------------------------------------------- scenery

func _scenery(terrain: Terrain, left: float, right: float) -> void:
	for i: int in SLOTS:
		if _slots[i].visible and _slots[i].position.x + 24.0 < left:
			_slots[i].visible = false
			_at[i] = -999999
	for i: int in HIGH_SLOTS:
		if _high[i].visible and _high[i].position.x + 26.0 < left:
			_high[i].visible = false
			_high_at[i] = -999999
	for e: Element in terrain.elements:
		if e.x0 > right + 26.0:
			break
		if e.kind != Element.Kind.MOMENT or WIDE[e.variant] <= 0.0:
			continue
		var wide: float = WIDE[e.variant]
		var last: float = minf(minf(e.x1, float(terrain.generated_to) - wide), right + 26.0)
		if e.variant == MomentSim.WELL:
			last = minf(last, e.x1 - 96.0)
		var n: int = maxi(floori((left - 24.0 - e.x0) / wide), 0)
		while e.x0 + (float(n) + 0.5) * wide < last:
			_place(terrain, e, n, wide)
			n += 1
		if e.variant == MomentSim.FESTIVAL or e.variant == MomentSim.BRIDGE:
			_place_high(terrain, e, left, minf(right + 20.0, e.x1))


func _free_slot(at: PackedInt32Array, key: int) -> int:
	if at.has(key):
		return -1
	return at.find(-999999)


func _place(terrain: Terrain, e: Element, n: int, wide: float) -> void:
	var x: float = e.x0 + (float(n) + 0.5) * wide
	var gorge: bool = e.variant == MomentSim.BRIDGE
	if gorge and terrain.bridge_at(x) == null and terrain.bridge_at(x + wide * 0.5) == null and terrain.bridge_at(x - wide * 0.5) == null:
		return
	var i: int = _free_slot(_at, e.id * 100 + n)
	if i < 0:
		return
	_at[i] = e.id * 100 + n
	var node: MeshInstance2D = _slots[i]
	var pick: int = posmod(hash([terrain.seed_value, e.id, n]), 3)
	if n % 2 == 1 and wide < 20.0:
		pick = (pick + 1) % 3
	node.mesh = _library[["town%d", "", "crowd%d", "camp%d", "gorge%d", "well%d"][e.variant] % pick]
	node.material = _flat if gorge else _far if e.variant == MomentSim.WELL else _town if e.variant == MomentSim.ROOFTOPS else _hazy
	node.visible = true
	var y: float = terrain.y_at(x)
	node.transform = Transform2D(0.0, Vector2(x, y))
	match e.variant:
		MomentSim.BRIDGE:
			# Sheared, so that every piece meets its neighbours on the slope.
			node.transform = Transform2D(Vector2(1.0, Terrain.JOIN_SLOPE), Vector2(0, 1), Vector2(x, e.y0 + (x - e.x0) * Terrain.JOIN_SLOPE + 1.0))
		MomentSim.WELL:
			node.position.y = e.y0 - 1.2
			if x > terrain.tunnel_start(e.x0 + 10.0) + 14.0:
				node.mesh = _library["niches"]
				node.material = _soft
				_lean(terrain, node, x, wide)
		MomentSim.FESTIVAL:
			_lean(terrain, node, x, wide)
		MomentSim.CARAVAN:
			node.position.y = maxf(terrain.y_at(x - 6.0), terrain.y_at(x + 6.0)) + 0.1
		_:
			node.position.y = maxf(terrain.y_at(x - wide * 0.4), terrain.y_at(x + wide * 0.4)) + 0.4


## Follows the ground from end to end, so neighbours always meet.
func _lean(terrain: Terrain, node: MeshInstance2D, x: float, wide: float) -> void:
	var a: float = terrain.y_at(x - wide * 0.5)
	var b: float = terrain.y_at(x + wide * 0.5)
	node.transform = Transform2D(Vector2(1.0, (b - a) / wide), Vector2(0, 1), Vector2(x, (a + b) * 0.5 + 0.1))


## Kites over the festival, and the needles of rock that carry the bridge.
func _place_high(terrain: Terrain, e: Element, left: float, right: float) -> void:
	var wide: float = 25.0 if e.variant == MomentSim.FESTIVAL else 54.0
	var n: int = maxi(floori((left - 20.0 - e.x0) / wide), 0)
	while e.x0 + (float(n) + 1.0) * wide < minf(right + wide, float(terrain.generated_to) - 2.0):
		var x: float = e.x0 + (float(n) + 0.5) * wide
		var i: int = _free_slot(_high_at, e.id * 100 + n)
		n += 1
		if i < 0:
			continue
		var node: MeshInstance2D = _high[i]
		if e.variant == MomentSim.FESTIVAL:
			node.mesh = _library["sky%d" % posmod(e.id + n, 3)]
			node.material = _soft
			node.position = Vector2(x, terrain.y_at(x))
		else:
			# Where the deck bends most over its support.
			var best: float = 0.0
			var from: float = e.x0 + float(n - 1) * wide
			for k: int in int(wide):
				var turn: float = terrain.slope_at(from + float(k) + 5.0) - terrain.slope_at(from + float(k) - 3.0)
				if turn > best:
					best = turn
					x = from + float(k) + 1.0
			var over: Element = terrain.bridge_at(x)
			if over == null or x < over.x0 + 8.0 or x > over.x1 - 8.0:
				continue
			node.mesh = _library["needle"]
			node.material = _soft
			node.position = Vector2(x, terrain.y_at(x))
		_high_at[i] = e.id * 100 + n - 1
		node.visible = true


# ---------------------------------------------------------------- camels

func _walk(dt: float, run: RunSim, left: float, right: float) -> void:
	for i: int in CAMELS:
		var e: Element = _shown[i]
		if e != null and (e.x1 < left - 4.0 or e.x0 > right + 9.0):
			_shown[i] = null
			_herd[i].visible = false
	for e: Element in run.terrain.elements:
		if e.x0 > right + 5.0:
			break
		if e.kind == Element.Kind.CAMEL and e.x1 > left - 3.0 and not _shown.has(e) and e.x1 + 5.0 < float(run.terrain.generated_to):
			var free: int = _shown.find(null)
			if free >= 0:
				_shown[free] = e
				_herd[free].mesh = _camel_meshes[e.variant % 4]
				_herd[free].visible = true
	for i: int in CAMELS:
		var e: Element = _shown[i]
		if e == null:
			continue
		e.bounce_age += dt
		var x: float = (e.x0 + e.x1) * 0.5
		var t: float = e.bounce_age
		var dip: float = 0.20 * exp(-t * 6.0) * cos(t * 17.0) if t < 1.5 else 0.0
		var ring: float = 1.1 * exp(-t * 2.2) * sin(t * 13.0) if t < 3.0 else 0.0
		var phase: float = maxf(e.clock, 0.0) * 4.6 + float(e.variant) * 1.9
		_herd[i].position = Vector2(x, run.terrain.y_at(x))
		_herd[i].rotation = atan(run.terrain.slope_at(x)) * 0.75
		# He turns his head after her as she comes by.
		var near: float = clampf(1.0 - absf(x - run.rider.x) / 12.0, 0.0, 1.0)
		Scenery.pose_camel(_herd[i], phase, dip, ring + 0.14 * sin(phase * 1.1), -0.75 * near * near)
		_herd[i].push()


# ---------------------------------------------------------------- bridge

## Only planks close to the break move; the others hang still.
func _bridge(run: RunSim, left: float, right: float) -> void:
	var terrain: Terrain = run.terrain
	var e: Element = null
	for other: Element in terrain.elements:
		if other.x0 > right:
			break
		if other.kind == Element.Kind.BRIDGE and other.x1 > left:
			e = other
	deck.visible = e != null
	if e == null:
		return
	var planks: MultiMesh = _planks.multimesh
	var posts: MultiMesh = _posts.multimesh
	var used: int = 0
	var stood: int = 0
	var from: int = floori(maxf(left - 2.0, e.x0))
	var to: int = mini(floori(minf(right + 2.0, e.x1)), terrain.generated_to - 2)
	for x: int in range(from, to):
		var middle: float = float(x) + 0.5
		var hole: bool = _is_hole(terrain, middle)
		if used >= PLANKS:
			break
		var y: float = terrain.y_at(middle)
		var turn: float = atan(terrain.slope_at(middle))
		var shift: Vector2 = Vector2.ZERO
		var behind: float = e.load_x - middle
		if behind > -7.0 and e.clock >= 0.0:
			var wild: float = float(posmod(hash(x), 100)) / 100.0
			if behind < 0.0:
				# The next ones shake before they go.
				turn += 0.05 * (1.0 + behind / 7.0) * sin(_clock * 40.0 + float(x) * 2.0)
			else:
				var t: float = behind / 19.0 + 0.16 * wild
				shift = Vector2(-2.0 * t, 0.5 * 26.0 * t * t)
				turn += t * (5.0 if wild > 0.5 else -4.0)
			if shift.y > 45.0:
				continue
		var place: Transform2D = Transform2D(turn, Vector2(middle, y) + shift)
		if x % POST_EVERY == 0 and stood < POSTS:
			posts.set_instance_transform_2d(stood, place)
			stood += 1
		if hole:
			continue
		planks.set_instance_transform_2d(used, place)
		used += 1
	planks.visible_instance_count = used
	posts.visible_instance_count = stood


func _is_hole(terrain: Terrain, x: float) -> bool:
	for e: Element in terrain.elements:
		if e.x0 > x:
			return false
		if e.kind == Element.Kind.RAVINE and x < e.x1:
			return true
	return false


# ---------------------------------------------------------------- tunnel

func _cave(run: RunSim, left: float, right: float) -> void:
	for e: Element in run.terrain.elements:
		if e.x0 > right + 20.0:
			break
		if e.kind == Element.Kind.TUNNEL and e != _tunnel and e.x1 > left and e.x1 + 4.0 < float(run.terrain.generated_to):
			_tunnel = e
			_build_roof(run.terrain, e)
			roof.visible = true
			_inner.visible = true
	if _tunnel != null and _tunnel.x1 < left - 40.0:
		roof.visible = false
		_inner.visible = false


## A strip from the ceiling up. Its far end slopes down to the open sand.
func _build_roof(terrain: Terrain, e: Element) -> void:
	var v: PackedVector2Array = PackedVector2Array()
	var uv: PackedVector2Array = PackedVector2Array()
	var c: PackedColorArray = PackedColorArray()
	var wall: PackedVector2Array = PackedVector2Array()
	var wall_uv: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	var count: int = int(e.x1 - e.x0)
	for i: int in count + 1:
		var x: float = e.x0 + minf(float(i), e.x1 - e.x0)
		var out: float = e.x1 - x
		var arch: float = 0.35 * absf(sin(x * 0.42))
		var low: float = terrain.y_at(x) - e.h - arch
		var tall: float = minf(60.0, 1.0 + out * 1.1 + 0.4 * sin(x * 0.7))
		v.append_array(PackedVector2Array([Vector2(x, low), Vector2(x, low), Vector2(x, low - tall), Vector2(x, low - tall)]))
		uv.append_array(PackedVector2Array([Vector2(x, 0), Vector2(x, 0), Vector2(x, tall), Vector2(x, tall)]))
		var tall_in: float = e.h + arch + 2.0
		wall.append_array(PackedVector2Array([Vector2(x, low - 0.5), Vector2(x, low - 0.5), Vector2(x, low + tall_in), Vector2(x, low + tall_in)]))
		wall_uv.append_array(PackedVector2Array([Vector2(x, 0), Vector2(x, 0), Vector2(x, tall_in), Vector2(x, tall_in)]))
		c.append_array(PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)]))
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
	var mesh: ArrayMesh = roof.mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	(roof.material as ShaderMaterial).set_shader_parameter("from", e.x0)
	arrays[Mesh.ARRAY_VERTEX] = wall
	arrays[Mesh.ARRAY_TEX_UV] = wall_uv
	mesh = _inner.mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)


# ---------------------------------------------------- over the whole screen

func _cover(dt: float, run: RunSim, alpha: float, camera: CameraRig, screen: Vector2) -> void:
	var moment: MomentSim = run.moment
	var front: float = lerpf(moment.prev_front, moment.front, alpha) - camera.left()
	storm.visible = (moment.kind == MomentSim.STORM or moment.storm_left > 0.0) and front > -10.0
	if storm.visible:
		storm.scale = screen
		var m: ShaderMaterial = storm.material
		m.set_shader_parameter("edge", front)
		m.set_shader_parameter("wide", camera.width)
		m.set_shader_parameter("aspect", camera.aspect)
	var x: float = run.rider.x
	var inside: float = 0.0
	if _tunnel != null:
		inside = smoothstep(_tunnel.x0 - 14.0, _tunnel.x0 + 10.0, x) * (1.0 - smoothstep(_tunnel.x1 - 6.0, _tunnel.x1 + 5.0, x))
	var low: bool = inside > 0.0 or run.terrain.moment_at(x) == MomentSim.WELL or run.terrain.bridge_at(x) != null or run.terrain.bridge_at(camera.right()) != null
	deep = move_toward(deep, 1.0 if low else 0.0, dt * 2.0)
	dark.visible = inside > 0.004
	if dark.visible:
		dark.scale = screen
		var m: ShaderMaterial = dark.material
		var out: Vector2 = Vector2(_tunnel.x1, run.terrain.y_at(_tunnel.x1) - 2.4)
		m.set_shader_parameter("strength", inside)
		m.set_shader_parameter("aspect", camera.aspect)
		m.set_shader_parameter("her", camera.to_screen(Vector2(x, run.rider.y - 1.0), screen) / screen)
		m.set_shader_parameter("way_out", camera.to_screen(out, screen) / screen)
		m.set_shader_parameter("day", inside * smoothstep(110.0, 25.0, _tunnel.x1 - x))
