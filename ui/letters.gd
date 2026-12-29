class_name Letters
extends Label
## Draws every letter in every size once behind the loading picture. The engine
## paints a letter the first time it is needed and then sends the whole page it
## stands on to the graphics chip again. In the middle of a ride that made late
## frames: "Perfect!  +320" sent up to 21 pages in one of them.

## With the pairs that fonts draw as one letter.
const SIGNS: String = "0123456789 +-×,.:!?%'/()&abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ fi fl ff ffi ffl tt ft"
## The sizes and the outline of the big words, see Ui.shout().
const SHOUTS: PackedInt32Array = [34, 40, 46, 52, 58]
const OUTLINE: int = 12

## Font, size and outline of everything that is still to be drawn.
var _todo: Array[Array] = []
var _known: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	# Above the picture: drawn, but never seen.
	position = Vector2(0.0, -4000.0)
	text = SIGNS


## Looks for every text below this node and remembers how it is written.
func collect(from: Node) -> void:
	for high: int in SHOUTS:
		_want(Style.display_font(), high, OUTLINE)
	_search(from)


func _search(node: Node) -> void:
	if node is Label or node is Button or node is LineEdit:
		var control: Control = node
		var outline: int = control.get_theme_constant("outline_size") if node is Label else 0
		_want(control.get_theme_font("font"), control.get_theme_font_size("font_size"), outline)
	for child: Node in node.get_children():
		if child != self:
			_search(child)


func _want(font: Font, high: int, outline: int) -> void:
	var key: String = "%d %d %d" % [font.get_instance_id(), high, outline]
	if not _known.has(key):
		_known[key] = true
		_todo.append([font, high, outline])


## The next size, one for each picture. True while there is more to do.
func draw_next() -> bool:
	visible = not _todo.is_empty()
	if not visible:
		return false
	var next: Array = _todo.pop_back()
	add_theme_font_override("font", next[0] as Font)
	add_theme_font_size_override("font_size", next[1] as int)
	add_theme_constant_override("outline_size", next[2] as int)
	add_theme_color_override("font_outline_color", Color(Style.INK, 0.9))
	return true

