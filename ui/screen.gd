class_name Screen
extends Control
## Base of every screen: fades in and out, respects the safe area.

signal action(what: String, value: Variant)

const FADE_SPEED: float = 5.0

var is_open: bool = false
var body: MarginContainer = MarginContainer.new()


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(body)
	modulate.a = 0.0
	visible = false


func open() -> void:
	is_open = true
	visible = true
	_set_enabled(true)


func close() -> void:
	is_open = false
	_set_enabled(false)


## A screen that is fading out must not take any more taps.
func _set_enabled(on: bool) -> void:
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if on else Control.MOUSE_BEHAVIOR_DISABLED


func tick(dt: float) -> void:
	var goal: float = 1.0 if is_open else 0.0
	if modulate.a != goal:
		modulate.a = move_toward(modulate.a, goal, dt * FADE_SPEED)
		visible = modulate.a > 0.0


func set_safe(left: float, top: float, right: float, bottom: float) -> void:
	body.add_theme_constant_override("margin_left", int(left))
	body.add_theme_constant_override("margin_top", int(top))
	body.add_theme_constant_override("margin_right", int(right))
	body.add_theme_constant_override("margin_bottom", int(bottom))


func tap(button: Button, what: String, value: Variant = null) -> Button:
	button.pressed.connect(func() -> void: action.emit(what, value))
	return button
