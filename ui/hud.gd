class_name Hud
extends Screen
## Distance, marigolds and the current combo. Small, quiet, near the edges.

var _distance: Label = Style.label("0 m", 32, Style.CREAM, true)
var _flowers: Label = Style.label("0", 26)
var _flower_row: HBoxContainer = Style.row(7)
var _combo: PanelContainer = Style.panel(Style.PILL, 26.0, 0.0)
var _combo_text: Label = Style.label("", 24)
var _combo_count: Label = Style.label("", 28, Style.MARIGOLD)
var _pause: Button
var _bar: HBoxContainer = Style.row(14)
var _stats: PanelContainer = Style.panel(Style.PILL, 28.0, 0.0)
var _combo_alpha: float = 0.0
var _last: Vector3i = Vector3i(-1, -1, -1)
var _last_trick: int = -2
var _space: Control = Control.new()


func _init() -> void:
	super()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	body.add_child(_bar)
	var inside: HBoxContainer = Style.row(20)
	_distance.custom_minimum_size.x = 104
	inside.add_child(_distance)
	_flower_row.add_child(Style.icon_box("flower", 27.0))
	_flower_row.add_child(_flowers)
	inside.add_child(_flower_row)
	_stats.add_child(MenuScreen._pad(inside, 22, 7))
	_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_pause = tap(Style.icon_button("pause", "Pause"), "pause")
	var combo: HBoxContainer = Style.row(12)
	combo.add_child(_combo_count)
	combo.add_child(_combo_text)
	_combo.add_child(MenuScreen._pad(combo, 22, 5))
	_combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_combo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_combo.offset_top = 32
	_combo.modulate.a = 0.0
	add_child(_combo)
	arrange(false)


func arrange(left_handed: bool) -> void:
	for child: Node in _bar.get_children():
		_bar.remove_child(child)
	_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in ([_pause, _space, _stats] if left_handed else [_stats, _space, _pause]) as Array[Control]:
		_bar.add_child(part)


func set_safe(left: float, top: float, right: float, bottom: float) -> void:
	super(left, top, right, bottom)
	_combo.offset_top = top + 8.0


## Only touches a label when its number has changed.
func show_run(dt: float, run: RunSim) -> void:
	var now: Vector3i = Vector3i(int(run.stats.distance), run.stats.flowers, run.tricks.ribbons)
	if now.x != _last.x:
		_distance.text = Style.number(now.x) + " m"
	if now.y != _last.y:
		_flowers.text = Style.number(now.y)
	if now.z != _last.z and now.z > 0:
		_combo_count.text = "×%d" % mini(now.z, Tricks.MAX_RIBBONS)
	_last = now
	if run.tricks.last_trick != _last_trick and run.tricks.last_trick >= 0:
		_last_trick = run.tricks.last_trick
		_combo_text.text = Tricks.describe(1 << _last_trick)
	var goal: float = 1.0 if now.z > 0 and not run.calm else 0.0
	_combo_alpha = move_toward(_combo_alpha, goal, dt * 5.0)
	_combo.modulate.a = _combo_alpha
	_combo.visible = _combo_alpha > 0.0
