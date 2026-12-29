class_name GroundView
extends Node2D
## Meshes for the ground she rides on, 64 m at a time, from a fixed pool.

const SIZE: int = 64
const POOL: int = 5
const DEEP: float = 60.0
const GAP_DEPTH: float = 15.0
## Under a bridge there is no sand in the picture at all.
const GORGE_DEPTH: float = 140.0
const TRACKS: int = 6

var _chunks: Array[MeshInstance2D] = []
var _which: PackedInt32Array = PackedInt32Array()
var _material: ShaderMaterial = ShaderMaterial.new()
var _index: PackedInt32Array = PackedInt32Array()
var _v: PackedVector2Array = PackedVector2Array()
var _uv: PackedVector2Array = PackedVector2Array()
var _c: PackedColorArray = PackedColorArray()
var _arrays: Array = []
var _tracks: PackedVector4Array = PackedVector4Array()
var _track: int = 0
var _dents: PackedVector4Array = PackedVector4Array()
var _dent: int = 0
var _tracking: bool = false


func _init() -> void:
	_material.shader = load("res://render/shaders/ground.gdshader")
	_v.resize(SIZE * 6)
	_uv.resize(SIZE * 6)
	_c.resize(SIZE * 6)
	for i: int in SIZE:
		var b: int = i * 6
		for side: int in 2:
			_c[b + side * 3] = Color(1, 1, 1, 0)
			_c[b + side * 3 + 1] = Color.WHITE
			_c[b + side * 3 + 2] = Color.WHITE
		for q: int in 2:
			_index.append_array(PackedInt32Array([b + q, b + q + 3, b + q + 4, b + q, b + q + 4, b + q + 1]))
	_arrays.resize(Mesh.ARRAY_MAX)
	_tracks.resize(TRACKS)
	_dents.resize(3)
	for i: int in POOL:
		var chunk: MeshInstance2D = MeshInstance2D.new()
		chunk.mesh = ArrayMesh.new()
		chunk.material = _material
		_chunks.append(chunk)
		_which.append(-999999)
		add_child(chunk)
	forget()


func forget() -> void:
	_which.fill(-999999)
	_tracks.fill(Vector4(-1.0e6, -1.0e6, 0, 0))
	_dents.fill(Vector4(-1.0e6, 0, 1, 0))
	_tracking = false
	for chunk: MeshInstance2D in _chunks:
		chunk.visible = false


## Builds at most one missing chunk per frame, or all of them when loading.
func update(terrain: Terrain, left: float, right: float, all: bool) -> void:
	for n: int in range(floori((left - 4.0) / SIZE), floori((right + 30.0) / SIZE) + 1):
		var i: int = posmod(n, POOL)
		if _which[i] == n or (n + 1) * SIZE >= terrain.generated_to:
			continue
		_build(terrain, n, _chunks[i])
		_which[i] = n
		if not all:
			return


func _build(terrain: Terrain, n: int, chunk: MeshInstance2D) -> void:
	var start: int = n * SIZE
	var base: float = terrain.grid_y(start)
	for i: int in SIZE:
		var gap: bool = terrain.ravine_at(float(start + i) + 0.5) != null
		var extra: float = GAP_DEPTH if gap else 0.0
		if terrain.bridge_at(float(start + i) + 0.5) != null:
			extra = GORGE_DEPTH
		for side: int in 2:
			var x: int = start + i + side
			var y: float = terrain.grid_y(x) - base + extra
			var slope: float = terrain.grid_slope(x)
			var k: int = i * 6 + side * 3
			_v[k] = Vector2(i + side, y)
			_v[k + 1] = _v[k]
			_v[k + 2] = Vector2(i + side, y + DEEP)
			_uv[k] = Vector2(slope, extra)
			_uv[k + 1] = Vector2(slope, extra)
			_uv[k + 2] = Vector2(slope, extra + DEEP)
	_arrays[Mesh.ARRAY_VERTEX] = _v
	_arrays[Mesh.ARRAY_TEX_UV] = _uv
	_arrays[Mesh.ARRAY_COLOR] = _c
	_arrays[Mesh.ARRAY_INDEX] = _index
	var mesh: ArrayMesh = chunk.mesh
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)
	chunk.position = Vector2(start, base)
	chunk.visible = true


## The groove left by the board.
func track(x: float, on_sand: bool) -> void:
	if on_sand:
		if not _tracking:
			_track = (_track + 1) % TRACKS
			_tracks[_track].x = x - 0.6
		_tracks[_track].y = x
	_tracking = on_sand


## A bowl in the sand where she came down.
func dent(x: float, hard: float) -> void:
	_dent = (_dent + 1) % 3
	_dents[_dent] = Vector4(x, clampf(hard * 0.014, 0.05, 0.22), clampf(0.5 + hard * 0.04, 0.6, 1.1), 0.0)


func push_tracks(origin: Vector2, tilt: float, unit: float) -> void:
	_material.set_shader_parameter("tracks", _tracks)
	_material.set_shader_parameter("dents", _dents)
	_material.set_shader_parameter("unit", unit)
	_material.set_shader_parameter("origin", origin)
	_material.set_shader_parameter("along", Vector2.from_angle(-tilt))


func paint(color: Color, light: Color, deep: Color) -> void:
	_material.set_shader_parameter("color", color)
	_material.set_shader_parameter("light_color", light)
	_material.set_shader_parameter("deep_color", deep)
