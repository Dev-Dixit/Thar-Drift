class_name RidersScreen
extends MenuScreen
## Four riders, unlocked by goal levels.

var _cards: Array[Dictionary] = []
var _riders: Array = []
var _stand_in: RiderSim


func _init(riders: Array, tuning: Tuning) -> void:
	super("Riders", false)
	_riders = riders
	# A rider that stands still, only used to pose the figures.
	var events: SimEvents = SimEvents.new()
	var stats: RunStats = RunStats.new()
	_stand_in = RiderSim.new(tuning, Terrain.new(1, tuning), events, Tricks.new(tuning, events, stats), stats)
	_stand_in.state = RiderSim.State.GROUND
	_stand_in.speed = 9.0
	_stand_in.vx = 6.0
	var row: HBoxContainer = Style.row(14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(row)
	for entry: Dictionary in riders:
		row.add_child(_make_card(entry))


func _make_card(entry: Dictionary) -> Control:
	var card: PanelContainer = Style.panel(Style.PANEL, 28.0, 14.0)
	var list: VBoxContainer = Style.column(5)
	list.custom_minimum_size.x = 176
	card.add_child(list)
	var stage: Control = Control.new()
	stage.custom_minimum_size = Vector2(176, 170)
	var circle: MeshInstance2D = Icons.make("ring", 210.0, Color("#FFD9A0"))
	circle.position = Vector2(88, 86)
	stage.add_child(circle)
	var figure: RiderView = RiderView.new()
	figure.wear(entry)
	var holder: Node2D = Node2D.new()
	holder.position = Vector2(84, 152)
	holder.scale = Vector2(56, 56)
	holder.add_child(figure)
	stage.add_child(holder)
	list.add_child(stage)
	var name: Label = Style.label(entry["name"], 32, Style.CREAM, true)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(name)
	var about: Label = Style.label(entry["about"], 19, Style.SOFT)
	about.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.custom_minimum_size = Vector2(176, 96)
	list.add_child(about)
	for trait_name: String in ["speed", "flip", "jump"]:
		var line: HBoxContainer = Style.row(8)
		var word: Label = Style.label({"speed": "Speed", "flip": "Flips", "jump": "Jump"}[trait_name], 19, Style.SOFT)
		word.custom_minimum_size.x = 54
		line.add_child(word)
		var bar: GoalBar = GoalBar.new(9.0)
		bar.show_part((float(entry[trait_name]) - 0.75) / 0.48)
		line.add_child(bar)
		list.add_child(line)
	var choose: Button = tap(Style.button("Ride", true, 24), "rider", entry["id"])
	choose.custom_minimum_size = Vector2(176, 64)
	list.add_child(choose)
	_cards.append({"button": choose, "figure": figure, "stage": stage})
	return card


func refresh(profile: Profile) -> void:
	super(profile)
	for i: int in _riders.size():
		var entry: Dictionary = _riders[i]
		var button: Button = _cards[i]["button"]
		var open_now: bool = profile.level >= int(entry["level"])
		var mine: bool = profile.rider == entry["id"]
		button.disabled = mine or not open_now
		button.text = "Riding" if mine else "Ride" if open_now else "Level %d" % int(entry["level"])
		(_cards[i]["stage"] as Control).modulate = Color.WHITE if open_now else Color(1, 1, 1, 0.45)


func tick(dt: float) -> void:
	super(dt)
	if visible:
		for card: Dictionary in _cards:
			(card["figure"] as RiderView).update(dt, _stand_in, Vector2.ZERO, 0.0, false)
