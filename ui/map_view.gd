class_name MapView
extends Control
## The hand-drawn map with its eight places. Reached places can be touched.

signal chosen(place: int)

const SPOT: float = 84.0

var _journey: Journey
var _sheet: Node2D = Node2D.new()
var _spots: PackedVector2Array = PackedVector2Array()
var _paper: MeshInstance2D = MeshInstance2D.new()
var _trails: Array[MeshInstance2D] = []
var _signs: Array[MeshInstance2D] = []
var _names: Array[Label] = []
var _buttons: Array[Button] = []
var _ring: MeshInstance2D = MeshInstance2D.new()
var _pin: MeshInstance2D = MeshInstance2D.new()
var _kite: MeshInstance2D = MeshInstance2D.new()
var _kite_at: Vector2 = Vector2.ZERO
var _clock: float = 0.0


func _init(journey: Journey, golden: Dictionary) -> void:
	_journey = journey
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sheet)
	for entry: Dictionary in journey.places:
		var spot: Array = entry["spot"]
		_spots.append(Vector2(float(spot[0]) * 10.0, float(spot[1]) * 6.0))
	var ink: ShaderMaterial = Icons.soft_material()
	for node: MeshInstance2D in [_paper, _ring, _pin, _kite]:
		node.material = ink
	_paper.mesh = Cards.paper(_spots)
	_sheet.add_child(_paper)
	for i: int in _spots.size() - 1:
		var trail: MeshInstance2D = MeshInstance2D.new()
		trail.material = ink
		trail.mesh = Cards.trail(_spots[i], _spots[i + 1], 0.16 if i % 2 == 0 else -0.12, Color.WHITE)
		_trails.append(trail)
		_sheet.add_child(trail)
	var ring: Shape = Shape.new()
	ring.ellipse(Vector2.ZERO, 0.86, 0.70, Color("#F0A81E", 0.42), Color.TRANSPARENT, 0.0, 40)
	_ring.mesh = ring.build()
	_sheet.add_child(_ring)
	for i: int in _spots.size():
		var mark: MeshInstance2D = MeshInstance2D.new()
		mark.material = ink
		mark.mesh = Cards.sign_of(i)
		mark.position = _spots[i]
		mark.scale = Vector2(1.05, 1.05)
		_signs.append(mark)
		_sheet.add_child(mark)
	var pin: Shape = Shape.new()
	Cards.mira(pin, Vector2.ZERO, 0.52, Vector2(0.14, -0.16))
	_pin.mesh = pin.build()
	_sheet.add_child(_pin)
	_kite.mesh = Cards.golden(golden)
	_kite.scale = Vector2(0.30, 0.30)
	_sheet.add_child(_kite)
	for i: int in _spots.size():
		var words: Label = Style.label(journey.title(i), 21, Color("#5A3328"), true)
		words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		words.size = Vector2(170, 28)
		# A trail never runs through a name.
		words.add_theme_color_override("font_outline_color", Color("#EED7A6"))
		words.add_theme_constant_override("outline_size", 10)
		_names.append(words)
		add_child(words)
		var button: Button = Button.new()
		button.name = journey.title(i)
		button.flat = true
		button.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.size = Vector2(SPOT, SPOT)
		button.pressed.connect(func() -> void: chosen.emit(i))
		_buttons.append(button)
		add_child(button)
	resized.connect(_fit)


func _fit() -> void:
	_sheet.scale = Vector2(size.x / 10.0, size.y / 6.0)
	# Signs keep their shape when the sheet is stretched.
	var unit: float = minf(size.x / 10.0, size.y / 6.0)
	var even: Vector2 = Vector2(unit, unit) / _sheet.scale
	for mark: MeshInstance2D in _signs:
		mark.scale = even * (0.92 if mark == _signs[1] else 1.12)
	_ring.scale = even
	_pin.scale = even
	_kite.scale = even * 0.32
	for i: int in _spots.size():
		var at: Vector2 = _spots[i] * _sheet.scale
		_buttons[i].position = at - Vector2(SPOT, SPOT) * 0.5
		_names[i].position = Vector2(clampf(at.x - 85.0, 0.0, maxf(size.x - 170.0, 0.0)), at.y + unit * 0.38)


func show_state(reached: int, shown: int, start: int) -> void:
	for i: int in _spots.size():
		var here: bool = i <= reached
		_buttons[i].disabled = not here or i == shown
		_signs[i].modulate = Color.WHITE if here else Color(0.80, 0.62, 0.45, 0.50)
		_names[i].modulate.a = 1.0 if here else 0.65
	for i: int in _trails.size():
		_trails[i].modulate = Color("#A8432F") if i < reached else Color("#B98E62", 0.65)
	_ring.position = _spots[shown] + Vector2(0, -0.05)
	_pin.position = _spots[start] + Vector2(0.64, 0.12)
	# The kite waits near the next place. At the end it is hers.
	_kite_at = _spots[mini(reached + 1, _spots.size() - 1)] + Vector2(0.62, -0.62)


func tick(dt: float) -> void:
	_clock += dt
	_kite.position = _kite_at + Vector2(0.05 * sin(_clock * 1.3), 0.07 * sin(_clock * 2.1))
	_kite.rotation = 0.3 + 0.12 * sin(_clock * 1.7)
