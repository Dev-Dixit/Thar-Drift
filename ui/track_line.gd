class_name TrackLine
extends Control
## The first part of a track seen from the side, with a flag at the best try.

const METRES: float = 1600.0
const POINTS: int = 160
const LANDS: PackedColorArray = [Color("#D98B52"), Color("#B9674A"), Color("#7FA36B")]

var _heights: PackedFloat32Array = PackedFloat32Array()
var _lands: PackedInt32Array = PackedInt32Array()
var _best: float = 0.0


func _init() -> void:
	custom_minimum_size = Vector2(0, 190)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func measure(seed_value: int, tuning: Tuning) -> void:
	var terrain: Terrain = Terrain.new(seed_value, tuning)
	_heights.clear()
	_lands.clear()
	for i: int in POINTS + 1:
		var x: float = METRES * float(i) / float(POINTS)
		terrain.ensure(x + 60.0, x)
		# Without the long way down only the dunes are left.
		_heights.append(terrain.y_at(x) - x * Terrain.JOIN_SLOPE)
		_lands.append(terrain.region_at(x))
	queue_redraw()


func show_best(best: float) -> void:
	_best = best
	queue_redraw()


func _draw() -> void:
	if _heights.is_empty():
		return
	draw_style_box(Style.box(Color("#F3C99A"), 18.0), Rect2(Vector2.ZERO, size))
	var low: float = -1.0e9
	var high: float = 1.0e9
	for y: float in _heights:
		low = maxf(low, y)
		high = minf(high, y)
	var flag: Vector2 = Vector2.ZERO
	var line: PackedVector2Array = PackedVector2Array()
	for i: int in _heights.size():
		line.append(Vector2(14.0 + (size.x - 28.0) * float(i) / float(POINTS), lerpf(58.0, size.y - 44.0, (_heights[i] - high) / maxf(low - high, 1.0))))
		if float(i) / float(POINTS) <= _best / METRES:
			flag = line[i]
	for i: int in POINTS:
		var tone: Color = LANDS[_lands[i]]
		draw_colored_polygon(PackedVector2Array([line[i], line[i + 1] + Vector2(0.6, 0), Vector2(line[i + 1].x + 0.6, size.y - 14.0), Vector2(line[i].x, size.y - 14.0)]), tone)
	draw_polyline(line, Color("#6B3A30"), 3.0, true)
	if _best > 0.0:
		draw_line(flag, flag - Vector2(0, 46), Color("#6B3A30"), 3.0, true)
		draw_colored_polygon(PackedVector2Array([flag - Vector2(0, 46), flag + Vector2(26, -37), flag - Vector2(0, 27)]), Color("#D8433F"))
