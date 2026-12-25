class_name TitleScreen
extends Screen
## The name of the game over the living world, the menus on one side and the
## other ways to ride on the other.

var _name: Label = Style.label("Thar Drift", 104, Style.CREAM, true)
var _tap: Label = Style.label("Tap to ride", 30)
var _tap_pill: PanelContainer = Style.panel(Style.PILL, 30.0, 0.0)
var _icons: VBoxContainer = Style.column(14)
var _calm: Button = Style.icon_button("calm", "Calm mode")
var _calm_box: VBoxContainer = Style.column(14)
var _clock: float = 0.0
## Deepens the top of the sky a little when the title is light.
var _shade: TextureRect = TextureRect.new()
var _bar: HBoxContainer = Style.row(0)
var _space: Control = Control.new()


func _init() -> void:
	super()
	var g: Gradient = Gradient.new()
	g.set_color(0, Color(Style.INK, 0.50))
	g.set_color(1, Color(Style.INK, 0.0))
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	t.width = 8
	_shade.texture = t
	_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shade.stretch_mode = TextureRect.STRETCH_SCALE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.anchor_bottom = 0.52
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_name.offset_top = 62
	_name.offset_bottom = 200
	add_child(_name)
	_tap_pill.add_child(MenuScreen._pad(_tap, 30, 8))
	_tap_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tap_pill.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_tap_pill.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tap_pill.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_tap_pill.offset_bottom = -56
	add_child(_tap_pill)
	for entry: Array in [["goals", "Goals"], ["riders", "Riders"], ["workshop", "Workshop"], ["settings", "Settings"]]:
		_icons.add_child(tap(Style.icon_button(entry[0], entry[1]), entry[0]))
	_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for entry: Array in [["journey", "Journey", null], ["daily", "Daily ride", null], ["calm", "Calm ride", _calm]]:
		var button: Button = entry[2] if entry[2] != null else Style.icon_button(entry[0], String(entry[0]).capitalize())
		var line: HBoxContainer = Style.row(14)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(tap(button, entry[0]))
		var pill: PanelContainer = Style.panel(Style.PILL, 24.0, 0.0)
		pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(MenuScreen._pad(Style.label(entry[1], 24), 18, 5))
		line.add_child(pill)
		_calm_box.add_child(line)
	_calm_box.alignment = BoxContainer.ALIGNMENT_END
	_calm_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(_bar)
	arrange(false)


func arrange(left_handed: bool) -> void:
	for child: Node in _bar.get_children():
		_bar.remove_child(child)
	_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in ([_icons, _space, _calm_box] if left_handed else [_calm_box, _space, _icons]) as Array[Control]:
		_bar.add_child(part)


func set_start(place: int, title: String) -> void:
	_tap.text = "Tap to ride" if place == 0 else "Tap to ride from the " + title


## Uses whichever of the two text colours reads better on this sky.
func paint(top: Color, horizon: Color) -> void:
	var sky: Color = top.lerp(horizon, 0.16)
	var use_cream: bool = Style.contrast(Style.CREAM, sky.lerp(Style.INK, 0.3)) > Style.contrast(Style.INK, sky)
	_shade.visible = use_cream
	_name.add_theme_color_override("font_color", Style.CREAM if use_cream else Style.INK)


func tick(dt: float) -> void:
	super(dt)
	if visible:
		_clock += dt
		_tap_pill.modulate.a = 0.86 + 0.14 * sin(_clock * 2.4)
