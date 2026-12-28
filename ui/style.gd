class_name Style
extends RefCounted
## Colours, fonts and small building blocks shared by all screens. Sizes are
## for a screen 720 units high; everything touchable is at least 64 units.

const INK: Color = Color("#241531")
const CREAM: Color = Color("#FFF4DF")
const SOFT: Color = Color("#D9CBDD")
const MARIGOLD: Color = Color("#F7A833")
const PANEL: Color = Color(0.165, 0.105, 0.235, 0.90)
const PILL: Color = Color(0.13, 0.08, 0.19, 0.82)
const LINE: Color = Color(1.0, 0.95, 0.87, 0.14)
const TOUCH: float = 72.0

static var _display: Font = null
static var _text: Font = null


static func display_font() -> Font:
	if _display == null:
		_display = load("res://ui/fonts/yatra-one.woff2")
	return _display


static func text_font() -> Font:
	if _text == null:
		_text = load("res://ui/fonts/mukta.woff2")
	return _text


## Drops shared resources so that nothing is left over when the game closes.
static func release() -> void:
	_display = null
	_text = null


static func box(color: Color, radius: float, padding: float = 0.0) -> StyleBoxFlat:
	var b: StyleBoxFlat = StyleBoxFlat.new()
	b.bg_color = color
	b.set_corner_radius_all(int(radius))
	b.corner_detail = 10
	b.anti_aliasing_size = 1.2
	b.set_content_margin_all(padding)
	if color.a > 0.5 and color.get_luminance() < 0.12:
		# Dark buttons keep a fine light edge, or the night sky swallows them.
		b.set_border_width_all(2)
		b.border_color = Color(CREAM, 0.26)
		b.border_blend = true
	return b


static func label(words: String, size: int, color: Color = CREAM, use_display: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = words
	l.add_theme_font_override("font", display_font() if use_display else text_font())
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A rounded button. The main one on a screen is marigold with dark text.
static func button(words: String, main: bool, size: int = 26) -> Button:
	var b: Button = Button.new()
	b.text = words
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(190, TOUCH)
	b.add_theme_font_override("font", display_font() if main else text_font())
	b.add_theme_font_size_override("font_size", size)
	var tone: Color = MARIGOLD if main else Color(1.0, 0.95, 0.87, 0.13)
	var ink: Color = INK if main else CREAM
	_dress(b, tone, ink, TOUCH * 0.5, 22.0)
	return b


static func _dress(b: Button, tone: Color, ink: Color, radius: float, padding: float) -> void:
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		var shade: Color = tone
		if state == "pressed":
			shade = tone.darkened(0.14) if tone.a > 0.9 else Color(tone, tone.a + 0.14)
		elif state == "disabled":
			shade = Color(1.0, 0.95, 0.87, 0.07)
		var look: StyleBoxFlat = box(shade, radius)
		look.content_margin_left = padding
		look.content_margin_right = padding
		b.add_theme_stylebox_override(state, look)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(state, ink)
	b.add_theme_color_override("font_disabled_color", SOFT)


## A round button with only an icon.
static func icon_button(icon: String, tip: String, size: float = TOUCH) -> Button:
	var b: Button = Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(size, size)
	b.name = tip
	_dress(b, PILL, CREAM, size * 0.5, 0.0)
	var mark: MeshInstance2D = Icons.make(icon, size * 0.42, CREAM)
	mark.position = Vector2(size, size) * 0.5
	b.add_child(mark)
	return b


static func panel(color: Color = PANEL, radius: float = 30.0, padding: float = 26.0) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(color, radius, padding))
	return p


static func row(gap: int) -> HBoxContainer:
	var r: HBoxContainer = HBoxContainer.new()
	r.add_theme_constant_override("separation", gap)
	return r


static func column(gap: int) -> VBoxContainer:
	var c: VBoxContainer = VBoxContainer.new()
	c.add_theme_constant_override("separation", gap)
	return c


## A fixed-size box that holds an icon inside containers.
static func icon_box(icon: String, size: float, color: Color = Color.WHITE) -> Control:
	var c: Control = Control.new()
	c.custom_minimum_size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mark: MeshInstance2D = Icons.make(icon, size, color)
	mark.position = Vector2(size, size) * 0.5
	c.add_child(mark)
	return c


## 1234567 becomes 1,234,567.
static func number(value: int) -> String:
	var digits: String = str(absi(value))
	var out: String = ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if value < 0 else "") + digits + out


static func luminance(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


## Contrast ratio as used by accessibility guidelines.
static func contrast(a: Color, b: Color) -> float:
	var x: float = luminance(a) + 0.05
	var y: float = luminance(b) + 0.05
	return maxf(x, y) / minf(x, y)
