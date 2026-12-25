class_name SliderBar
extends Control
## A large, thumb-friendly slider.

## How far a finger moves before its direction counts.
const DECIDE: float = 10.0

signal changed(value: float)

var value: float = 0.5
var low: float = 0.0
var high: float = 1.0
## In a scrolling list a finger may want to scroll, so wait for its direction.
var in_list: bool = false:
	set(on):
		in_list = on
		mouse_filter = Control.MOUSE_FILTER_PASS if on else Control.MOUSE_FILTER_STOP
var _dragging: bool = false
var _waiting: bool = false
var _from: Vector2 = Vector2.ZERO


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
	if in_list:
		_list_input(event)
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_dragging = (event as InputEventMouseButton).pressed
		if _dragging:
			_pick((event as InputEventMouseButton).position.x)
		accept_event()
	elif event is InputEventMouseMotion and _dragging:
		_pick((event as InputEventMouseMotion).position.x)
		accept_event()


## Sideways moves the value, up or down is left to the list, a tap picks.
func _list_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var button: InputEventMouseButton = event
		if button.pressed:
			_from = button.global_position
		elif _waiting:
			_pick(button.position.x)
		# Not accepted: the list has to see every press and release.
		_waiting = button.pressed
		_dragging = false
	elif event is InputEventMouseMotion and (_waiting or _dragging):
		var motion: InputEventMouseMotion = event
		if _waiting:
			var way: Vector2 = motion.global_position - _from
			if way.length() >= DECIDE:
				_waiting = false
				_dragging = absf(way.x) > absf(way.y)
		if _dragging:
			_pick(motion.position.x)
		if _waiting or _dragging:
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
