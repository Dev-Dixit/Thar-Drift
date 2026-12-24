class_name MenuScreen
extends Screen
## Shared frame of goals, riders, workshop and settings: a header with a back
## button, the name of the screen and the marigold purse.

var content: MarginContainer = MarginContainer.new()
var _purse: Label = null


func _init(title: String, show_purse: bool) -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP
	var all: VBoxContainer = Style.column(18)
	all.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(all)
	var head: HBoxContainer = Style.row(20)
	all.add_child(head)
	head.add_child(tap(Style.icon_button("back", "Back"), "back"))
	head.add_child(Style.label(title, 42, Style.CREAM, true))
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(space)
	if show_purse:
		var pill: PanelContainer = Style.panel(Style.PILL, 30.0, 0.0)
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var row: HBoxContainer = Style.row(8)
		pill.add_child(_pad(row, 20, 8))
		row.add_child(Style.icon_box("flower", 30.0))
		_purse = Style.label("0", 28)
		row.add_child(_purse)
		head.add_child(pill)
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	all.add_child(content)


static func _pad(inner: Control, x: int, y: int) -> MarginContainer:
	var m: MarginContainer = MarginContainer.new()
	m.add_theme_constant_override("margin_left", x)
	m.add_theme_constant_override("margin_right", x)
	m.add_theme_constant_override("margin_top", y)
	m.add_theme_constant_override("margin_bottom", y)
	m.add_child(inner)
	return m


func refresh(profile: Profile) -> void:
	if _purse != null:
		_purse.text = Style.number(profile.flowers)
