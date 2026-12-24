class_name SliderBar
extends Control
## A large, thumb-friendly slider.

signal changed(value: float)

var value: float = 0.5
var low: float = 0.0
var high: float = 1.0
var _dragging: bool = false


func _init(from: float, to: float, now: float, wide: float = 320.0, tall: float = 64.0) -> void:
	low = from
	high = to
	value = now
	custom_minimum_size = Vector2(wide, tall)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_quietly(now: float) -> void:
	value = now
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		if _dragging:
			_pick((event as InputEventMouseButton).position.x)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_pick((event as InputEventMouseMotion).position.x)
		accept_event()


func _pick(x: float) -> void:
	value = lerpf(low, high, clampf((x - 16.0) / (size.x - 32.0), 0.0, 1.0))
	queue_redraw()
	changed.emit(value)


func _draw() -> void:
	var y: float = size.y * 0.5
	var x: float = lerpf(16.0, size.x - 16.0, clampf(inverse_lerp(low, high, value), 0.0, 1.0))
	draw_line(Vector2(16, y), Vector2(size.x - 16.0, y), Color(1, 0.95, 0.87, 0.22), 7.0, true)
	draw_line(Vector2(16, y), Vector2(x, y), Style.MARIGOLD, 7.0, true)
	draw_circle(Vector2(x, y), 15.0, Style.CREAM, true, -1.0, true)
