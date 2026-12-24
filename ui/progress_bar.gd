class_name GoalBar
extends Control
## A thin rounded bar.

var part: float = 0.0
var color: Color = Style.MARIGOLD


func _init(tall: float = 10.0) -> void:
	custom_minimum_size = Vector2(80, tall)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_part(value: float, tone: Color = Style.MARIGOLD) -> void:
	part = clampf(value, 0.0, 1.0)
	color = tone
	queue_redraw()


func _draw() -> void:
	draw_style_box(Style.box(Color(1, 0.95, 0.87, 0.16), size.y * 0.5), Rect2(Vector2.ZERO, size))
	if part > 0.0:
		draw_style_box(Style.box(color, size.y * 0.5), Rect2(0, 0, maxf(size.x * part, size.y), size.y))
