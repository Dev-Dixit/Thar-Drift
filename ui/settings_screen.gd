class_name SettingsScreen
extends MenuScreen
## Sound, vibration, motion, layout and a careful reset.

var _music: SliderBar = SliderBar.new(0.0, 1.0, 0.7)
var _effects: SliderBar = SliderBar.new(0.0, 1.0, 0.8)
var _switches: Dictionary = {}
var _reset: Button = Style.button("Reset progress", false)
var _confirm: HBoxContainer = Style.row(14)


func _init() -> void:
	super("Settings", false)
	var panel: PanelContainer = Style.panel()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(panel)
	var list: VBoxContainer = Style.column(8)
	list.custom_minimum_size.x = 640
	panel.add_child(list)
	list.add_child(_line("Music", _music))
	list.add_child(_line("Effects", _effects))
	_music.changed.connect(func(v: float) -> void: action.emit("music", v))
	_effects.changed.connect(func(v: float) -> void: action.emit("effects", v))
	for entry: Array in [["vibration", "Vibration"], ["reduced_motion", "Reduced motion"], ["left_handed", "Left-handed layout"]]:
		var id: String = entry[0]
		var button: Button = Style.button("On", false)
		button.toggle_mode = true
		button.custom_minimum_size = Vector2(130, 66)
		button.add_theme_stylebox_override("pressed", Style.box(Style.MARIGOLD, 33.0))
		button.add_theme_color_override("font_pressed_color", Style.INK)
		button.add_theme_color_override("font_hover_pressed_color", Style.INK)
		button.toggled.connect(func(on: bool) -> void:
			button.text = "On" if on else "Off"
			action.emit("setting", [id, on]))
		_switches[id] = button
		list.add_child(_line(entry[1], button))
	_reset.pressed.connect(func() -> void: _ask(true))
	var holder: HBoxContainer = Style.row(14)
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.custom_minimum_size.y = 72
	holder.add_child(_reset)
	_confirm.add_child(Style.label("Start again from the first dune?", 22))
	_confirm.add_child(_small(tap(Style.button("Yes, reset", true, 22), "reset")))
	var keep: Button = Style.button("Keep", false, 24)
	keep.pressed.connect(func() -> void: _ask(false))
	_confirm.add_child(_small(keep))
	holder.add_child(_confirm)
	list.add_child(holder)
	var version: Label = Style.label("Version " + str(ProjectSettings.get_setting("application/config/version")), 19, Style.SOFT)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(version)
	_ask(false)


static func _small(b: Button) -> Button:
	b.custom_minimum_size = Vector2(120, 68)
	return b


func _line(words: String, control: Control) -> Control:
	var row: HBoxContainer = Style.row(20)
	var name: Label = Style.label(words, 27)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	row.add_child(control)
	return row


func _ask(on: bool) -> void:
	_reset.visible = not on
	_confirm.visible = on


func refresh(profile: Profile) -> void:
	super(profile)
	_ask(false)
	_music.set_quietly(profile.music)
	_effects.set_quietly(profile.effects)
	for id: String in _switches:
		var button: Button = _switches[id]
		var on: bool = profile.get(id)
		button.set_pressed_no_signal(on)
		button.text = "On" if on else "Off"
