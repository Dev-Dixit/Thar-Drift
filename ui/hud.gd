class_name Hud
extends Screen
## Distance, marigolds and the current combo. Small, quiet, near the edges, and
## never in the top left, where she and her kite are.

var _distance: Label = Style.label("0 m", 32, Style.CREAM, true)
var _flowers: Label = Style.label("0", 26)
var _flower_row: HBoxContainer = Style.row(7)
var _combo: PanelContainer = Style.panel(Style.PILL, 26.0, 0.0)
var _stake: Label = Style.label("", 28, Style.CREAM)
var _duel: PanelContainer = Style.panel(Style.PILL, 26.0, 0.0)
var _duel_marks: Array[Control] = []
var _duel_bar: GoalBar = GoalBar.new(12.0)
var _duel_alpha: float = 0.0
var _duel_cuts: int = -1
var _stake_shown: float = 0.0
var _stake_last: int = -1
## The guard's face at the edge of the screen while he rides out of sight.
var _guard: PanelContainer = Style.panel(Style.PILL, 26.0, 0.0)
var _guard_face: MeshInstance2D
var _guard_text: Label = Style.label("", 24)
var _guard_alpha: float = 0.0
var _guard_shown: String = ""
var _guard_clock: float = 0.0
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
	combo.add_child(_stake)
	_combo.add_child(MenuScreen._pad(combo, 22, 5))
	_combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_combo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_combo.offset_top = 32
	_combo.modulate.a = 0.0
	add_child(_combo)
	var duel: HBoxContainer = Style.row(10)
	duel.add_child(Style.label("Duel", 24, Style.MARIGOLD, true))
	for i: int in DuelSim.NEEDED:
		var mark: Control = Style.icon_box("ring", 24.0, Style.SOFT)
		_duel_marks.append(mark)
		duel.add_child(mark)
	_duel_bar.custom_minimum_size.x = 170
	_duel_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	duel.add_child(_duel_bar)
	_duel.add_child(MenuScreen._pad(duel, 22, 5))
	_duel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_duel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_duel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_duel.modulate.a = 0.0
	_duel.visible = false
	add_child(_duel)
	var face: Control = Style.icon_box("guard", 44.0, Color.WHITE)
	_guard_face = face.get_child(0)
	var guard: HBoxContainer = Style.row(10)
	guard.add_child(face)
	guard.add_child(_guard_text)
	_guard.add_child(MenuScreen._pad(guard, 14, 5))
	_guard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_guard.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_guard.modulate.a = 0.0
	_guard.visible = false
	add_child(_guard)
	arrange(false)


func arrange(left_handed: bool) -> void:
	for child: Node in _bar.get_children():
		_bar.remove_child(child)
	_space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in ([_pause, _space, _stats] if left_handed else [_space, _stats, _pause]) as Array[Control]:
		_bar.add_child(part)


func set_safe(left: float, top: float, right: float, bottom: float) -> void:
	super(left, top, right, bottom)
	_combo.offset_top = top + 8.0
	_duel.offset_top = top + 70.0
	_guard.offset_left = left + 8.0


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
	_show_stake(dt, run)
	_show_duel(dt, run)


## The points she would bank now. They count up fast, and are gone in a fall.
func _show_stake(dt: float, run: RunSim) -> void:
	var goal: float = float(run.tricks.at_stake())
	_stake_shown = move_toward(_stake_shown, goal, maxf(absf(goal - _stake_shown) * 9.0, 60.0) * dt)
	var shown: int = roundi(_stake_shown / 10.0) * 10 if absf(goal - _stake_shown) > 1.0 else int(goal)
	if shown != _stake_last:
		_stake_last = shown
		_stake.text = Style.number(shown) if shown > 0 else ""
		_stake.visible = shown > 0


## How far behind the guard is, while he cannot be seen.
func show_guard(dt: float, chaser: ChaserSim, rider_x: float, left: float) -> void:
	var gap: float = 1.0e9
	var hidden: int = 0
	if chaser.state == ChaserSim.State.CHASE and not chaser.ahead:
		for x: float in [chaser.x, chaser.second_x] as Array[float]:
			if x < left - 0.6 and rider_x - x < ChaserSim.LOSE_GAP + 4.0:
				gap = minf(gap, rider_x - x)
				hidden += 1
	_guard_alpha = move_toward(_guard_alpha, 1.0 if hidden > 0 else 0.0, dt * 6.0)
	_guard.modulate.a = _guard_alpha
	_guard.visible = _guard_alpha > 0.0
	if hidden == 0:
		return
	_guard_clock += dt * (22.0 if chaser.lasso >= 0.0 else 9.0)
	_guard_face.rotation = 0.14 * sin(_guard_clock)
	var words: String = "%d m" % int(gap) if hidden == 1 else "×2  %d m" % int(gap)
	if words != _guard_shown:
		_guard_shown = words
		_guard_text.text = words
		_guard.reset_size()


func _show_duel(dt: float, run: RunSim) -> void:
	var on: bool = run.duel.is_active()
	_duel_alpha = move_toward(_duel_alpha, 1.0 if on else 0.0, dt * 4.0)
	_duel.modulate.a = _duel_alpha
	_duel.visible = _duel_alpha > 0.0
	if not on:
		return
	if absf(_duel_bar.part - run.duel.left / DuelSim.LIMIT) > 0.006:
		_duel_bar.show_part(run.duel.left / DuelSim.LIMIT)
	if run.duel.cuts != _duel_cuts:
		_duel_cuts = run.duel.cuts
		for i: int in _duel_marks.size():
			var mark: MeshInstance2D = _duel_marks[i].get_child(0)
			mark.mesh = Icons.get_mesh("check" if i < _duel_cuts else "ring")
			mark.modulate = Style.MARIGOLD if i < _duel_cuts else Style.SOFT
