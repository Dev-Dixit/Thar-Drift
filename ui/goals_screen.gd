class_name GoalsScreen
extends MenuScreen
## Twenty levels, three goals each. Arrows leaf through the levels.

var _level: int = 1
var _profile: Profile
var _goals: Goals
var _title: Label = Style.label("", 40, Style.CREAM, true)
var _note: Label = Style.label("", 23, Style.SOFT)
var _rows: Array[Dictionary] = []
var _previous: Button = Style.icon_button("back", "Previous level")
var _next: Button = Style.icon_button("play", "Next level")


func _init(goals: Goals) -> void:
	super("Goals", true)
	_goals = goals
	var row: HBoxContainer = Style.row(22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	_previous.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_previous.pressed.connect(func() -> void: _turn(-1))
	_next.pressed.connect(func() -> void: _turn(1))
	row.add_child(_previous)
	var panel: PanelContainer = Style.panel()
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var list: VBoxContainer = Style.column(14)
	list.custom_minimum_size = Vector2(620, 0)
	panel.add_child(list)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(_title)
	list.add_child(_note)
	for i: int in 3:
		var card: PanelContainer = Style.panel(Color(1, 0.95, 0.87, 0.07), 20.0, 16.0)
		var line: HBoxContainer = Style.row(16)
		card.add_child(line)
		var marks: Control = Control.new()
		marks.custom_minimum_size = Vector2(38, 38)
		marks.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(marks)
		var done: Control = Style.icon_box("check", 34.0, Style.MARIGOLD)
		var waiting: Control = Style.icon_box("ring", 34.0, Style.CREAM)
		marks.add_child(done)
		marks.add_child(waiting)
		var words: VBoxContainer = Style.column(5)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var text: Label = Style.label("", 25)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(text)
		var bar: GoalBar = GoalBar.new(9.0)
		words.add_child(bar)
		line.add_child(words)
		var amount: Label = Style.label("", 21, Style.SOFT)
		amount.custom_minimum_size.x = 118
		amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		line.add_child(amount)
		list.add_child(card)
		_rows.append({"text": text, "bar": bar, "amount": amount, "done": done, "waiting": waiting})
	row.add_child(panel)
	row.add_child(_next)


func _turn(by: int) -> void:
	_level = clampi(_level + by, 1, Goals.LEVELS)
	_show()


func refresh(profile: Profile) -> void:
	super(profile)
	_profile = profile
	_level = mini(profile.level, Goals.LEVELS)
	_show()


func _show() -> void:
	_title.text = "Level %d" % _level
	_previous.disabled = _level <= 1
	_next.disabled = _level >= Goals.LEVELS
	var past: bool = _level < _profile.level
	var ahead: bool = _level > _profile.level
	_note.text = "Complete" if past else "Opens after level %d" % (_level - 1) if ahead else "Finish all three for %d marigolds" % (40 + _level * 15)
	var list: Array = _goals.for_level(_level)
	for i: int in 3:
		var goal: Dictionary = list[i]
		var row: Dictionary = _rows[i]
		var done: bool = past or (not ahead and _profile.goals_done.has(Goals.id_of(_level, i)))
		var have: float = Goals.progress(goal, null, _profile.totals) if not ahead else 0.0
		(row["text"] as Label).text = goal["text"]
		(row["text"] as Label).modulate.a = 0.75 if ahead else 1.0
		(row["done"] as Control).visible = done
		(row["waiting"] as Control).visible = not done
		var target: float = Goals.target(goal)
		(row["bar"] as GoalBar).show_part(1.0 if done else have / target)
		var counted: bool = goal.get("total", false)
		(row["amount"] as Label).text = "Done" if done else "%s / %s" % [Style.number(int(have)), Style.number(int(target))] if counted else ""
