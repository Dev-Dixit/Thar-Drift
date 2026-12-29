class_name DuneLayer
extends Node2D
## One strip of distant dunes with a few silhouettes standing on it. The shape
## is computed on the graphics chip; shape_height() is the same formula.

## Enough for the widest view of a storm on a very wide screen.
const COLUMNS: int = 290
const SPACING: float = 0.28
## The nearest layer goes down to the edge of the picture, the others end where
## the next one certainly covers them. Painting them five times over each other
## was a third of the work of the graphics chip.
const DEPTH: float = 16.0
const CREST: float = 0.66
const POOL: int = 4

var follow: float = 0.1
var base: float = 0.6
var tilt: float = 0.0
var _size: float = 1.0
var _wave: float = 20.0
var _phase: float = 0.0
var _slot: float = 30.0
var _prop_scale: float = 1.0
var _kinds: Array[PackedStringArray] = []
var _strip: MeshInstance2D = MeshInstance2D.new()
var _material: ShaderMaterial = ShaderMaterial.new()
var _prop_material: ShaderMaterial = ShaderMaterial.new()
var _props: Array[MeshInstance2D] = []
var _prop_slots: PackedInt32Array = PackedInt32Array()

static var _library: Dictionary = {}
static var _strip_mesh: ArrayMesh = null


func _init(config: Dictionary) -> void:
	follow = config["follow"]
	base = config["base"]
	tilt = config["tilt"]
	_size = config["size"]
	_wave = config["wave"]
	_phase = config["phase"]
	_slot = config["slot"]
	_prop_scale = config["props"]
	for region: int in 3:
		_kinds.append(PackedStringArray(config["kinds"][region]))
	if _strip_mesh == null:
		_strip_mesh = _make_strip()
		_fill_library()
	_material.shader = load("res://render/shaders/dunes.gdshader")
	for pair: Array in [["spacing", SPACING], ["size", _size], ["wave", _wave], ["phase", _phase], ["depth", minf(DEPTH, config.get("depth", DEPTH))]]:
		_material.set_shader_parameter(pair[0], pair[1])
	_prop_material.shader = load("res://render/shaders/soft.gdshader")
	_prop_material.set_shader_parameter("flat_tint", 1.0)
	_prop_material.set_shader_parameter("sun", 0.45)
	_strip.mesh = _strip_mesh
	_strip.material = _material
	for i: int in POOL:
		var prop: MeshInstance2D = MeshInstance2D.new()
		prop.material = _prop_material
		prop.scale = Vector2(_prop_scale, _prop_scale)
		_props.append(prop)
		_prop_slots.append(-999999)
		add_child(prop)
	add_child(_strip)


func _ready() -> void:
	Shape.never_cull(_strip)


static func release() -> void:
	_library.clear()
	_strip_mesh = null


static func _fill_library() -> void:
	for v: int in 3:
		_library["fort%d" % v] = Props.far_fort(v)
		_library["tree%d" % v] = Props.far_tree(v)
		_library["kites%d" % v] = Props.far_kites(v)
	_library["pavilion"] = Props.far_pavilion()
	_library["caravan"] = Props.caravan()


static func _make_strip() -> ArrayMesh:
	var v: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	for i: int in COLUMNS:
		for row: int in 3:
			v.append(Vector2(i, float(row) - 1.0))
		if i > 0:
			var b: int = i * 3 - 3
			for q: int in 2:
				index.append_array(PackedInt32Array([b + q, b + q + 3, b + q + 4, b + q, b + q + 4, b + q + 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _hill(t: float) -> float:
	var p: float = t - floorf(t)
	var q: float = p / CREST if p < CREST else (1.0 - p) / (1.0 - CREST)
	return q * q * (1.7 - 0.7 * q)


func shape_height(x: float) -> float:
	var k: float = x / _wave
	var big: float = _hill(k + 0.22 * sin(k * 1.7 + _phase) + _phase) * (0.72 + 0.28 * sin(k * 0.9 + _phase * 2.3))
	return _size * (big * 0.8 + 0.30 * sin(k * 1.15 + _phase * 5.0) + 0.16 * sin(k * 2.7 + _phase))


## Nothing is drawn below hidden, a height on the screen.
## Places the layer for this frame. unit is pixels per layer metre.
func place(screen: Vector2, unit: float, scroll: float, drop: float, region: int, seed_value: int, drift: float, hidden: float) -> void:
	var wide: float = screen.x / unit
	var axis: Vector2 = Vector2.from_angle(tilt)
	rotation = tilt
	scale = Vector2(unit, unit)
	position = Vector2(screen.x * 0.5, screen.y * base + drop) - axis * (scroll + wide * 0.5) * unit
	_material.set_shader_parameter("start", floorf((scroll - 1.5) / SPACING) * SPACING)
	# Leaning, the strip is lower at one end.
	_material.set_shader_parameter("hidden", (hidden - position.y + absf(sin(tilt)) * screen.x) / (unit * cos(tilt)) if hidden < 1.0e5 else 1.0e6)
	var first: int = floori((scroll - 16.0) / _slot)
	for n: int in range(first, first + POOL):
		var i: int = posmod(n, POOL)
		if _prop_slots[i] != n:
			_prop_slots[i] = n
			_fill_slot(_props[i], n, region, seed_value)
		if _props[i].has_meta("walks"):
			_props[i].position.x = float(_props[i].get_meta("walks")) + fposmod(drift, 400.0) * 0.25
			_props[i].position.y = -shape_height(_props[i].position.x + 3.0) + 0.25


## The next layer hides everything below its crest. Call it after both are placed.
func covered_by(next: DuneLayer) -> void:
	var way: Transform2D = next.transform.affine_inverse() * transform
	_material.set_shader_parameter("next", Vector3(next._size, next._wave, next._phase))
	_material.set_shader_parameter("to_next", Vector4(way.x.x, way.x.y, way.y.x, way.y.y))
	_material.set_shader_parameter("next_at", way.origin)


func _fill_slot(prop: MeshInstance2D, n: int, region: int, seed_value: int) -> void:
	var roll: int = hash([seed_value, n, _phase])
	var kinds: PackedStringArray = _kinds[region]
	var kind: String = kinds[posmod(roll, kinds.size())]
	prop.remove_meta("walks")
	prop.visible = kind != ""
	if kind == "":
		return
	var variant: int = posmod(roll >> 8, 3)
	prop.mesh = _library[kind if _library.has(kind) else kind + str(variant)]
	var x: float = (float(n) + 0.25 + 0.5 * float(posmod(roll >> 12, 100)) / 100.0) * _slot
	prop.position = Vector2(x, -shape_height(x) + 0.35 * _prop_scale)
	if kind == "fort":
		prop.position.y = -minf(shape_height(x - 3.0), shape_height(x + 3.0)) + 0.5 * _prop_scale
	if kind == "caravan":
		prop.set_meta("walks", x)


func forget() -> void:
	_prop_slots.fill(-999999)


func paint(color: Color, shade: Color, mist: Color, prop: Color) -> void:
	_material.set_shader_parameter("color", color)
	_material.set_shader_parameter("shade_color", shade)
	_material.set_shader_parameter("mist", mist)
	_prop_material.set_shader_parameter("tint", Vector4(prop.r, prop.g, prop.b, 1.0))
