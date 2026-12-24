class_name TouchCheck
extends Check
## Base for tests that play the real game with real touch events.

var game: Game
var problems: PackedStringArray = PackedStringArray()


func open_game(path: String, fresh: bool = true) -> void:
	if game != null:
		game.queue_free()
		await process_frame
		await process_frame
	if fresh and FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = path
	game.auto_pause = false
	root.add_child(game)


func close_game() -> void:
	game.queue_free()
	for i: int in 3:
		await process_frame


func expect(ok: bool, what: String) -> bool:
	if not ok:
		problems.append(what)
	return ok


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


## Waits until the condition holds. Returns the seconds it took, or -1.
func until(condition: Callable, limit: float) -> float:
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < int(limit * 1000.0):
		if condition.call():
			return float(Time.get_ticks_msec() - from) / 1000.0
		await process_frame
	return -1.0


## Sends a finger down or up in window pixels, through the normal input path.
func finger(at: Vector2, down: bool) -> void:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.index = 0
	event.position = root.get_screen_transform() * at
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(at: Vector2) -> void:
	finger(at, true)
	await process_frame
	await process_frame
	finger(at, false)
	await process_frame
	await process_frame


func tap_on(control: Control) -> void:
	await tap(control.get_global_rect().get_center())


## Every button below a node.
static func buttons_in(node: Node) -> Array[Button]:
	var found: Array[Button] = []
	if node is Button:
		found.append(node as Button)
	for child: Node in node.get_children():
		found.append_array(buttons_in(child))
	return found


static func button_named(node: Node, words: String) -> Button:
	for b: Button in buttons_in(node):
		if (b.text == words or b.name == words) and b.is_visible_in_tree():
			return b
	return null
