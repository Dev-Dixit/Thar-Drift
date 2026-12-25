class_name JourneyScreen
extends MenuScreen
## The way to the golden kite: a map, the postcards, and where to begin.

var _journey: Journey
var _profile: Profile
var _map: MapView
var _card: Postcard
var _shown: int = 0
var _title: Label = Style.label("", 36, Style.CREAM, true)
var _note: Label = Style.label("", 22, Style.SOFT)
var _side: VBoxContainer = Style.column(10)
var _go: Button


func _init(journey: Journey, golden: Dictionary) -> void:
	super("Journey", false)
	_journey = journey
	var row: HBoxContainer = Style.row(22)
	content.add_child(row)
	_map = MapView.new(journey, golden)
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.chosen.connect(_choose)
	row.add_child(_map)
	_side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_side)
	_card = Postcard.new(golden)
	_side.add_child(_card)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_side.add_child(_title)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_side.add_child(_note)
	_go = Style.button("Start here", true, 28)
	_go.pressed.connect(func() -> void: action.emit("start_place", _shown))
	_side.add_child(_go)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _card != null:
		var wide: float = 460.0 if size.x > 1360.0 else 300.0
		_side.custom_minimum_size.x = wide
		_card.custom_minimum_size = Vector2(wide, wide / 1.62)


func _choose(place: int) -> void:
	_shown = place
	_card.show_place(place)
	_fill()


func refresh(profile: Profile) -> void:
	super(profile)
	if _profile == null or not is_open:
		_shown = profile.start_place
		_card.show_place(_shown)
	_profile = profile
	_fill()


func _fill() -> void:
	_map.show_state(_profile.place, _shown, _profile.start_place)
	_title.text = _journey.title(_shown)
	var begins: bool = _profile.start_place == _shown
	_go.text = "Rides start here" if begins else "Start here"
	_go.disabled = begins
	var next: int = _profile.place + 1
	if next < _journey.count():
		_note.text = "Next: %s, %s m further" % [_journey.title(next), Style.number(int(_journey.leg(next - 1)))]
	else:
		_note.text = "The golden kite is home again"


func tick(dt: float) -> void:
	super(dt)
	if visible:
		_map.tick(dt)
		_card.tick(dt)
