class_name ResultsScreen
extends Screen
## Shown beside Mira where she fell, while the world keeps moving.

const LINES: Dictionary = {
	RiderSim.Fall.LANDING: "Sand is soft, luckily",
	RiderSim.Fall.ROCK: "The rock did not move",
	RiderSim.Fall.POT: "Someone will miss that pot",
	RiderSim.Fall.RAVINE: "Mind the gap",
	RiderSim.Fall.CAUGHT: "The guard wants his nap back",
	RiderSim.Fall.BEAM: "Some gates are lower than they look",
	RiderSim.Fall.CART: "Hay is soft, the cart is not",
	RiderSim.Fall.STORM: "Swallowed by the storm. Tricks push it back",
}

var _distance: Label = Style.label("0 m", 72, Style.CREAM, true)
var _line: Label = Style.label("", 24, Style.SOFT)
var _nearly: Label = Style.label("", 23, Style.MARIGOLD)
var _again: Button
var _values: Dictionary = {}
var _goals: VBoxContainer = Style.column(4)
var _reward: Label = Style.label("", 24, Style.MARIGOLD)


func _init() -> void:
	super()
	var side: HBoxContainer = Style.row(0)
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(side)
	var space: Control = Control.new()
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(space)
	var panel: PanelContainer = Style.panel(Style.PANEL, 36.0, 28.0)
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	side.add_child(panel)
	var list: VBoxContainer = Style.column(9)
	list.custom_minimum_size.x = 480
	panel.add_child(list)
	list.add_child(_line)
	_distance.add_theme_constant_override("line_spacing", -10)
	list.add_child(_distance)
	_nearly.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(_nearly)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 0)
	list.add_child(grid)
	for name: String in ["Best", "Score", "Marigolds", "Best trick"]:
		var cell: VBoxContainer = Style.column(-7)
		cell.custom_minimum_size.x = 222
		cell.add_child(Style.label(name, 20, Style.SOFT))
		var value: Label = Style.label("0", 26)
		value.clip_text = true
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		value.custom_minimum_size.x = 222
		_values[name] = value
		cell.add_child(value)
		grid.add_child(cell)
	list.add_child(_goals)
	list.add_child(_reward)
	var buttons: HBoxContainer = Style.row(14)
	var again: Button = tap(Style.button("Ride again", true, 34), "again")
	again.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	again.custom_minimum_size.y = 84
	_again = again
	buttons.add_child(again)
	var home: Button = tap(Style.button("Home", false), "home")
	home.custom_minimum_size = Vector2(130, 84)
	buttons.add_child(home)
	list.add_child(buttons)


func fill(run: RunSim, profile: Profile, is_best: bool, goals: Array, reward: int, nearly: String, again: String) -> void:
	_nearly.text = nearly
	_again.text = again
	_line.text = LINES.get(run.rider.fall, "A good ride")
	_distance.text = Style.number(int(run.stats.distance)) + " m"
	(_values["Best"] as Label).text = "New best!" if is_best else Style.number(int(profile.best_distance)) + " m"
	(_values["Score"] as Label).text = Style.number(run.stats.score)
	(_values["Marigolds"] as Label).text = Style.number(run.stats.flowers)
	(_values["Best trick"] as Label).text = run.stats.best_chain_name if run.stats.best_chain_name != "" else "None yet"
	for child: Node in _goals.get_children():
		child.queue_free()
	for entry: Array in goals:
		var row: HBoxContainer = Style.row(10)
		var is_done: bool = entry[1]
		row.add_child(Style.icon_box("check" if is_done else "ring", 24.0, Style.MARIGOLD if is_done else Style.SOFT))
		var words: Label = Style.label(entry[0], 21, Style.CREAM if is_done else Style.SOFT)
		words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		_goals.add_child(row)
	_reward.visible = reward > 0
	_reward.text = "Level complete! +%d marigolds" % reward
