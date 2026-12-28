class_name Roadside
extends Node2D
## Things standing just behind the track: trees, pavilions, gates, stairs,
## lanterns. Chosen by region, never used by the simulation.

const SLOT: float = 23.0
const POOL: int = 7
const KINDS: Array[Array] = [
	["shrub0", "", "khejri0", "shrub1", "", "lantern0", "", "shrub2", "khejri1"],
	["shrub0", "gateway0", "lantern1", "pavilion", "", "gateway1", "shrub1", "lantern2"],
	["steps0", "khejri2", "lantern0", "lantern1", "steps1", "khejri3", "pavilion", "lantern2", "shrub2"],
]

var _nodes: Array[MeshInstance2D] = []
var _slots: PackedInt32Array = PackedInt32Array()
var _kinds: PackedStringArray = PackedStringArray()
var _library: Dictionary = {}
var _soft: ShaderMaterial = ShaderMaterial.new()


func _init() -> void:
	_soft.shader = load("res://render/shaders/soft.gdshader")
	_soft.set_shader_parameter("haze", 0.30)
	for v: int in 4:
		_library["khejri%d" % v] = Props.khejri(v)
		_library["shrub%d" % v] = Props.shrub(v)
	for v: int in 3:
		_library["lantern%d" % v] = Props.lantern(v)
	for v: int in 2:
		_library["gateway%d" % v] = Props.gateway(v)
		_library["steps%d" % v] = Props.steps_block(v)
	_library["pavilion"] = Props.pavilion()
	for i: int in POOL:
		var node: MeshInstance2D = MeshInstance2D.new()
		node.material = _soft
		_nodes.append(node)
		_slots.append(-999999)
		_kinds.append("")
		add_child(node)


func forget() -> void:
	_slots.fill(-999999)


func update(terrain: Terrain, left: float) -> void:
	var first: int = floori((left - 9.0) / SLOT)
	for n: int in range(first, first + POOL):
		var i: int = posmod(n, POOL)
		if _slots[i] == n or float(n + 1) * SLOT + 8.0 > float(terrain.generated_to):
			continue
		_slots[i] = n
		_fill(terrain, _nodes[i], n)
		return


## Everything that stands here throws a shadow, and every lamp lights the sand.
func cast(shadows: Shadows, lamp: float) -> void:
	for i: int in POOL:
		var node: MeshInstance2D = _nodes[i]
		if not node.visible or _slots[i] == -999999:
			continue
		var x: float = node.position.x
		match _kinds[i].left(4):
			"khej":
				shadows.standing(x, 0.7, 5.6, Shadows.Look.TREE)
			"shru":
				shadows.standing(x, 1.1, 0.9, Shadows.Look.BLOB, 0.8)
			"gate":
				shadows.standing(x, 7.0, 4.0, Shadows.Look.ARCH)
			"pavi":
				shadows.standing(x, 4.4, 4.5, Shadows.Look.ARCH, 0.9)
			"lant":
				shadows.standing(x, 0.25, 2.6, Shadows.Look.WALL, 0.7)
				shadows.pool(x + 0.75, 6.0, Color(1.0, 0.66, 0.30, 0.55 * lamp))


## How brightly a lamp shines on someone at x, 0 to 1.
func lamp_at(x: float) -> float:
	var most: float = 0.0
	for i: int in POOL:
		if _nodes[i].visible and _kinds[i].begins_with("lantern"):
			most = maxf(most, 1.0 - absf(_nodes[i].position.x + 0.75 - x) / 4.5)
	return most


## True when everything around x has been placed.
func knows(x: float) -> bool:
	for n: int in range(floori(x / SLOT) - 1, floori(x / SLOT) + 2):
		if _slots[posmod(n, POOL)] != n:
			return false
	return true


## True when something stands within wide of x.
func stands_at(x: float, wide: float) -> bool:
	for i: int in POOL:
		if _nodes[i].visible and _slots[i] != -999999 and absf(_nodes[i].position.x - x) < wide + (0.3 if _kinds[i].begins_with("shrub") else 1.4 if _kinds[i].begins_with("lantern") else 5.0):
			return true
	return false


func _fill(terrain: Terrain, node: MeshInstance2D, n: int) -> void:
	var roll: int = hash([terrain.seed_value, n, "side"])
	var x: float = (float(n) + 0.15 + 0.7 * float(posmod(roll >> 10, 100)) / 100.0) * SLOT
	var kinds: Array = KINDS[terrain.region_at(x)]
	var kind: String = kinds[posmod(roll, kinds.size())]
	var wide: float = 6.5 if kind.begins_with("gate") or kind.begins_with("steps") or kind == "pavilion" else 1.6
	node.visible = kind != "" and _is_free(terrain, x, wide) and absf(x) > 9.0
	if not node.visible:
		return
	node.mesh = _library[kind]
	_kinds[posmod(n, POOL)] = kind
	var y: float = maxf(terrain.y_at(x - wide * 0.7), terrain.y_at(x + wide * 0.7)) if wide > 2.0 else terrain.y_at(x)
	node.position = Vector2(x, y + 0.15)
	if kind.begins_with("steps"):
		node.position.y += 1.5
	node.scale = Vector2(1.0 if roll & 1 == 0 or kind.begins_with("lantern") else -1.0, 1.0)


func _is_free(terrain: Terrain, x: float, wide: float) -> bool:
	for e: Element in terrain.elements:
		if e.kind == Element.Kind.FLOWERS or e.kind == Element.Kind.WATER or e.kind == Element.Kind.DUEL or e.kind == Element.Kind.CAMEL:
			continue
		if e.kind == Element.Kind.MOMENT:
			# These places bring their own things, only the storm crosses open sand.
			if e.variant != MomentSim.STORM and x > e.x0 - wide - 2.0 and x < e.x1 + wide + 2.0:
				return false
			continue
		var space: float = wide + (13.0 if e.kind == Element.Kind.RAVINE else 1.5)
		if x > e.x0 - space and x < e.x1 + wide + 1.5:
			return false
	return true
