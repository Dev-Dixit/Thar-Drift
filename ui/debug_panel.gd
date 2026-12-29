class_name DebugPanel
extends PanelContainer
## Live tuning on a real phone. Five taps in the top-left corner open it.

signal action(what: String, value: Variant)

const TIMES: PackedStringArray = ["Live", "Dawn", "Day", "Golden", "Dusk", "Night"]
const WEATHERS: PackedStringArray = ["Live", "Clear", "Wind", "Storm", "Rain"]
const REGIONS: PackedStringArray = ["Live", "Dunes", "Fort", "Gardens"]

var _tuning: Tuning
## In the order of WorldView.Extra.
const LAYERS: PackedStringArray = ["Sunbeams", "Dust", "Shadows", "Far dunes", "Foreground"]

var _info: Label = Style.label("", 18)
var _times: Label = Style.label("", 18)
var _seed: LineEdit = LineEdit.new()
var _wait: float = 0.0
var _copied: Button
var _sliders: Dictionary = {}


func _init(tuning: Tuning) -> void:
	_tuning = tuning
	visible = false
	add_theme_stylebox_override("panel", Style.box(Color(0.10, 0.07, 0.15, 0.93), 22.0, 14.0))
	set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	offset_left = -470
	offset_top = 12
	offset_right = -12
	offset_bottom = -12
	var all: VBoxContainer = Style.column(8)
	add_child(all)
	var head: HBoxContainer = Style.row(10)
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_info)
	var close: Button = Style.button("Close", true, 20)
	close.custom_minimum_size = Vector2(110, 54)
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.pressed.connect(func() -> void: visible = false)
	head.add_child(close)
	all.add_child(head)
	for text: Label in [_info, _times] as Array[Label]:
		text.add_theme_constant_override("line_spacing", -8)
	all.add_child(_times)
	all.add_child(_switches())
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	all.add_child(scroll)
	var list: VBoxContainer = Style.column(6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	var line: HBoxContainer = Style.row(10)
	line.add_child(Style.label("Seed", 20))
	_seed.text = "1"
	_seed.custom_minimum_size = Vector2(84, 52)
	_seed.add_theme_font_size_override("font_size", 20)
	line.add_child(_seed)
	var go: Button = Style.button("Ride seed", false, 20)
	go.custom_minimum_size = Vector2(112, 52)
	go.pressed.connect(func() -> void: action.emit("debug_seed", _seed.text.to_int()))
	line.add_child(go)
	_copied = Style.button("Copy values", true, 20)
	_copied.custom_minimum_size = Vector2(124, 52)
	_copied.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(_tuning.to_json())
		_copied.text = "Copied")
	line.add_child(_copied)
	for b: Button in [go, _copied] as Array[Button]:
		for state: String in ["normal", "hover", "pressed"]:
			var look: StyleBox = b.get_theme_stylebox(state)
			look.content_margin_left = 12.0
			look.content_margin_right = 12.0
	list.add_child(line)
	list.add_child(_choices("debug_region", REGIONS))
	list.add_child(_choices("debug_time", TIMES))
	list.add_child(_choices("debug_weather", WEATHERS))
	for key: String in tuning.ranges:
		list.add_child(_slider(key))


func _choices(what: String, names: PackedStringArray) -> Control:
	var flow: HFlowContainer = HFlowContainer.new()
	for i: int in names.size():
		var b: Button = Style.button(names[i], false, 18)
		b.custom_minimum_size = Vector2(60, 50)
		# The same padding in every state, or the words get cut off after a tap.
		for state: String in ["normal", "hover", "pressed"]:
			var tone: Color = Color(1, 0.95, 0.87, 0.27 if state == "pressed" else 0.13)
			b.add_theme_stylebox_override(state, Style.box(tone, 14.0, 10.0))
		b.pressed.connect(func() -> void: action.emit(what, i - 1))
		flow.add_child(b)
	return flow


## Leaves one expensive layer out of the picture, until it is tapped again.
func _switches() -> Control:
	var flow: HFlowContainer = HFlowContainer.new()
	for i: int in LAYERS.size():
		var b: Button = Style.button("", false, 18)
		b.custom_minimum_size = Vector2(68, 50)
		b.toggle_mode = true
		b.button_pressed = true
		_show_switch(b, i)
		b.toggled.connect(func(_on: bool) -> void:
			_show_switch(b, i)
			action.emit("debug_layer", i))
		flow.add_child(b)
	return flow


func _show_switch(b: Button, i: int) -> void:
	b.text = LAYERS[i] + (" on" if b.button_pressed else " off")
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var on: bool = b.button_pressed
		b.add_theme_stylebox_override(state, Style.box(Color(Style.MARIGOLD, 0.34) if on else Color(1, 0.95, 0.87, 0.07), 14.0, 10.0))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, Style.CREAM if b.button_pressed else Style.SOFT)


func _slider(key: String) -> Control:
	var entry: Dictionary = _tuning.ranges[key]
	var box: VBoxContainer = Style.column(-8)
	var name: Label = Style.label("", 18, Style.SOFT)
	box.add_child(name)
	var bar: SliderBar = SliderBar.new(entry["min"], entry["max"], float(_tuning.get(key)), 400.0, 46.0)
	bar.in_list = true
	var show_value: Callable = func(v: float) -> void: name.text = "%s  %s" % [key.replace("_", " "), str(snappedf(v, 0.001))]
	show_value.call(bar.value)
	bar.changed.connect(func(v: float) -> void:
		_tuning.set(key, v)
		_copied.text = "Copy values"
		show_value.call(v))
	_sliders[key] = bar
	box.add_child(bar)
	return box


## The chip is only timed while the panel is open: timing it costs a little.
func _open_or_close() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), is_visible_in_tree())


func _ready() -> void:
	visibility_changed.connect(_open_or_close)
	if not RenderingServer.frame_post_draw.is_connected(Laps.drawn):
		RenderingServer.frame_post_draw.connect(Laps.drawn)


func tick(dt: float, run: RunSim) -> void:
	if not visible:
		return
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = 0.25
	var chip: float = RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_info.text = "%d fps  %d draws  %d triangles\n%d m  %.1f m/s  seed %d" % [
		int(Performance.get_monitor(Performance.TIME_FPS)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
		int(run.rider.x), run.rider.speed, run.seed_value]
	_times.text = Laps.words() + ("\nGraphics chip: %.1f ms" % chip if chip > 0.0 else "\nGraphics chip: this phone does not tell")
