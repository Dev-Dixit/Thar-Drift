class_name StoryScreen
extends Screen
## Shows one postcard for a few seconds: how the kite was lost, and later
## every new place. A tap ends it.

signal ended

var card: Postcard
var _name: Label = Style.label("", 44, Style.CREAM, true)
var _shade: ColorRect = ColorRect.new()
var _left: float = 0.0


func _init(golden: Dictionary) -> void:
	super()
	_shade.color = Color(Style.INK, 0.62)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shade)
	card = Postcard.new(golden)
	add_child(card)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name)
	resized.connect(_fit)


func _fit() -> void:
	var small: bool = not _shade.visible
	var tall: float = 312.0 if small else 470.0
	var wide: float = minf(tall * 1.62, size.x - (600.0 if small else 160.0))
	tall = wide / 1.62
	card.size = Vector2(wide, tall)
	card.position = Vector2((size.x - wide) * 0.5, 232.0 if small else 70.0)
	card.pivot_offset = card.size * 0.5
	card.rotation = -0.012
	_name.position = Vector2(0, card.position.y + tall + 18.0)
	_name.size = Vector2(size.x, 60)


## At the title the picture is small and leaves room for the name.
func play(place: int, words: String, small: bool) -> void:
	_shade.visible = not small
	_name.text = words
	_name.visible = words != ""
	card.show_place(place)
	_left = Postcard.TIME
	_fit()
	open()


func skip() -> void:
	if is_open:
		close()
		_left = 0.0
		ended.emit()


func tick(dt: float) -> void:
	super(dt)
	if visible:
		card.tick(dt)
	if is_open:
		_left -= dt
		if _left <= 0.0:
			skip()
