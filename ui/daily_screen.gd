class_name DailyScreen
extends MenuScreen
## One track a day for everyone, three tries.

var _tuning: Tuning
var _drawn: String = ""
var _track: TrackLine = TrackLine.new()
var _title: Label = Style.label("", 38, Style.CREAM, true)
var _best: Label = Style.label("", 26, Style.CREAM)
var _marks: Array[Control] = []
var _go: Button


func _init(tuning: Tuning) -> void:
	super("Daily ride", false)
	_tuning = tuning
	var panel: PanelContainer = Style.panel(Style.PANEL, 34.0, 28.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	content.add_child(panel)
	var list: VBoxContainer = Style.column(14)
	list.custom_minimum_size.x = 780
	panel.add_child(list)
	var head: HBoxContainer = Style.row(12)
	list.add_child(head)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(_title)
	for i: int in Daily.TRIES:
		var mark: Control = Style.icon_box("workshop", 34.0, Style.MARIGOLD)
		_marks.append(mark)
		head.add_child(mark)
	list.add_child(_track)
	list.add_child(Style.label("The same track for everyone today. Your best try rides along.", 23, Style.SOFT))
	var foot: HBoxContainer = Style.row(20)
	list.add_child(foot)
	_best.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_best)
	_go = tap(Style.button("", true, 30), "daily_ride")
	_go.custom_minimum_size = Vector2(290, 80)
	foot.add_child(_go)


func refresh(profile: Profile) -> void:
	super(profile)
	var day: String = profile.daily_day
	if day != _drawn:
		_drawn = day
		_track.measure(Daily.seed_of(day), _tuning)
	var parts: PackedStringArray = day.split("-")
	const MONTHS: PackedStringArray = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	_title.text = "%d %s" % [parts[2].to_int(), MONTHS[clampi(parts[1].to_int() - 1, 0, 11)]] if parts.size() == 3 else day
	var left: int = Daily.TRIES - profile.daily_tries
	for i: int in _marks.size():
		(_marks[i].get_child(0) as CanvasItem).modulate = Style.MARIGOLD if i < left else Color(Style.SOFT, 0.35)
	_best.text = "Best today: %s m" % Style.number(int(profile.daily_best)) if profile.daily_tries > 0 else "No try yet today"
	_track.show_best(profile.daily_best)
	_go.text = "Ride today's track" if left > 0 else "Back tomorrow"
	_go.disabled = left <= 0
