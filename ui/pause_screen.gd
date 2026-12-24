class_name PauseScreen
extends Screen
## Resume, Restart, Home, then a gentle 3-2-1.

var _panel: PanelContainer = Style.panel(Style.PANEL, 36.0, 34.0)
var _count: Label = Style.label("3", 170, Style.CREAM, true)
var _left: float = 0.0


func _init() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var list: VBoxContainer = Style.column(16)
	list.custom_minimum_size.x = 330
	var head: Label = Style.label("A short rest", 44, Style.CREAM, true)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(head)
	list.add_child(tap(Style.button("Resume", true, 32), "resume"))
	list.add_child(tap(Style.button("Restart", false), "restart"))
	list.add_child(tap(Style.button("Home", false), "home"))
	_panel.add_child(list)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_panel)
	_count.set_anchors_preset(Control.PRESET_FULL_RECT)
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count.visible = false
	add_child(_count)


func open() -> void:
	super()
	_left = 0.0
	_panel.visible = true
	_count.visible = false


func start_count() -> void:
	_left = 1.95
	_panel.visible = false
	_count.visible = true


func is_counting() -> bool:
	return _left > 0.0


## Returns true at the moment the ride goes on.
func count_down(dt: float) -> bool:
	if _left <= 0.0:
		return false
	_left -= dt
	var step: float = _left / 0.65
	_count.text = str(clampi(ceili(step), 1, 3))
	_count.modulate.a = 0.35 + 0.65 * fposmod(step, 1.0)
	if _left <= 0.0:
		_count.visible = false
		return true
	return false
