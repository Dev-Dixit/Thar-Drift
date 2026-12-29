extends TouchCheck
## Touches every button on every screen and checks that something happened.

const PATH: String = "user://test_menus.json"

var _pressed_ids: Dictionary = {}
var _names: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# Nobody looks at these pictures: tools/shots.sh draws every menu. Without
	# drawing, the speed test beside this one has the processors for itself.
	RenderingServer.render_loop_enabled = false
	await open_game(PATH)
	await until(func() -> bool: return game.mode == Game.Mode.TITLE, 20.0)
	await wait(0.8)
	for b: Button in TouchCheck.buttons_in(game.ui):
		var id: int = b.get_instance_id()
		_names[id] = b.text if b.text != "" else String(b.name)
		b.pressed.connect(func() -> void: _pressed_ids[id] = true)
	game.profile.flowers = 99999
	game.profile.level = 13
	game.profile.place = 7
	for id: String in ["journey", "daily", "goals", "riders", "workshop", "settings"]:
		await _open(id)
		await _try_all(id)
		await _touch(TouchCheck.button_named(game.ui.menus[id] as Node, "Back"), id + " back")
		await wait(0.35)
		expect(game.menu == "" and not (game.ui.menus[id] as Control).visible and game.ui.title.visible, id + " does not close")
		# The back button of the phone closes it too.
		await _open(id)
		game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		await wait(0.35)
		expect(game.menu == "", id + " ignores the back button of the phone")
	_sliders_move()
	await _debug()
	await _daily()
	await _rides()
	var missed: PackedStringArray = PackedStringArray()
	for id: int in _names:
		if not _pressed_ids.has(id):
			missed.append(_names[id])
	expect(missed.is_empty(), "never pressed: " + ", ".join(missed))
	await close_game()
	report("menus", problems.is_empty(), "%d of %d buttons pressed and working%s" % [_names.size() - missed.size(), _names.size(), "" if problems.is_empty() else ", " + "; ".join(problems)])
	done()


func _open(id: String) -> void:
	await _touch(TouchCheck.button_named(game.ui.title, id.capitalize()), "title " + id)
	await wait(0.35)
	expect(game.menu == id and (game.ui.menus[id] as Control).visible, id + " does not open")


## Everything a button could change.
func _state() -> int:
	var words: PackedStringArray = PackedStringArray()
	_collect(game.ui, words)
	return hash([words, game.mode, game.menu, game.profile.to_dict(), game.run.seed_value, game.run.calm, game._held_region, game._held_time, game._held_weather, game.ui.debug.visible, game.ui.pause.is_counting(), game._after_fade.is_valid()])


func _collect(node: Node, words: PackedStringArray) -> void:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return
	if node is Label:
		words.append((node as Label).text)
	elif node is Button:
		words.append((node as Button).text)
	for child: Node in node.get_children():
		_collect(child, words)


func _touch(button: Button, what: String) -> void:
	if not expect(button != null, what + " is missing"):
		return
	var box: Rect2 = button.get_global_rect()
	var pixels: Vector2 = root.get_screen_transform().get_scale()
	expect(box.size.x * pixels.x >= 48.0 and box.size.y * pixels.y >= 48.0, "%s is only %s px" % [what, box.size * pixels])
	var before: int = _state()
	await tap_on(button)
	expect(_state() != before, what + " does nothing")


## Presses every enabled button of a menu except back, more than once if a
## press makes new ones appear.
func _try_all(id: String) -> void:
	var menu: Node = game.ui.menus[id]
	var tried: Dictionary = {}
	var again: bool = true
	while again:
		again = false
		for b: Button in TouchCheck.buttons_in(menu):
			if b.name == "Back" or b.disabled or not b.is_visible_in_tree() or tried.has(b):
				continue
			# These two have their own checks.
			if b.text == "Yes, reset" or b.text == "Ride today's track":
				continue
			tried[b] = true
			again = true
			await _touch(b, id + " " + (b.text if b.text != "" else String(b.name)))
	if id == "riders" or id == "workshop":
		# Mira and the first kite were in use at the start, so go back to them.
		for b: Button in TouchCheck.buttons_in(menu):
			if b.text in ["Ride", "Fly"]:
				await _touch(b, id + " " + b.text)
				break
	if id == "settings":
		await _touch(TouchCheck.button_named(menu, "Reset progress"), "reset")
		await _touch(TouchCheck.button_named(menu, "Yes, reset"), "confirm reset")
		expect(game.profile.flowers == 0 and game.profile.level == 1, "reset keeps progress")


func _sliders_move() -> void:
	var menu: SettingsScreen = game.ui.menus["settings"]
	for name: String in ["music", "effects"]:
		var bar: SliderBar = menu.get("_" + name)
		var before: float = game.profile.get(name)
		bar._pick(bar.size.x * 0.3)
		expect(game.profile.get(name) != before, name + " slider does nothing")


## Five taps in the corner, then every button on the panel.
func _debug() -> void:
	for i: int in 5:
		await tap(Vector2(40, 40))
	if not expect(game.ui.debug.visible, "five taps do not open the debug panel"):
		return
	await wait(0.4)
	if game.mode != Game.Mode.TITLE:
		game.go_home()
		await wait(1.0)
	var close: Button = null
	for b: Button in TouchCheck.buttons_in(game.ui.debug):
		if b.text == "Close":
			close = b
		elif b.text in ["Copy values", "Ride seed", "Live"]:
			continue
		else:
			await _touch(b, "debug " + b.text)
			await wait(0.55)
	for b: Button in TouchCheck.buttons_in(game.ui.debug):
		if b.text in ["Copy values", "Ride seed", "Live"]:
			await _touch(b, "debug " + b.text)
			await wait(0.55)
	_words_fit()
	await _layer_switches()
	await _list_sliders()
	await _touch(close, "debug close")
	expect(not game.ui.debug.visible, "the debug panel does not close")


## Every switch takes its layer out of the picture and brings it back.
func _layer_switches() -> void:
	expect(DebugPanel.LAYERS.size() == WorldView.Extra.size(), "a layer has no switch")
	# Each was tapped once above, so all are off now.
	for on: bool in [false, true]:
		var i: int = 0
		for b: Button in TouchCheck.buttons_in(game.ui.debug):
			if not b.toggle_mode:
				continue
			if on:
				await _touch(b, "debug " + b.text)
				await wait(0.2)
			var which: WorldView.Extra = i as WorldView.Extra
			expect(game.view.shows(which) == on and b.text.ends_with("on" if on else "off"), "the switch %s does not work" % b.text)
			i += 1
		await wait(0.2)
		var view: WorldView = game.view
		expect(view._shadows.visible == on and view._layers[0].visible == on and view._dust.visible == on and view._foreground.visible == on, "a layer stays when it is switched off, or away when on")
		expect(on or view._weather.beams == 0.0, "sunbeams stay")


## Every state of a panel button leaves room for its words.
func _words_fit() -> void:
	for b: Button in TouchCheck.buttons_in(game.ui.debug):
		var words: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
		for state: String in ["normal", "hover", "pressed"]:
			var room: float = b.size.x - b.get_theme_stylebox(state).get_minimum_size().x
			expect(room >= words - 0.5, "debug %s is cut off when %s" % [b.text, state])


## On a panel slider, up and down scrolls, sideways and a tap set the value.
func _list_sliders() -> void:
	var bar: SliderBar = game.ui.debug._sliders["speed_min"]
	var list: ScrollContainer = game.ui.debug.find_children("*", "ScrollContainer", true, false)[0]
	list.scroll_vertical = 0
	await process_frame
	var old: float = bar.value
	var at: Vector2 = bar.get_global_rect().position + Vector2(bar.size.x * 0.2, bar.size.y * 0.5)
	await _swipe(at, Vector2(0, -150))
	expect(bar.value == old, "scrolling moves a debug slider")
	expect(list.scroll_vertical > 0, "a swipe on a debug slider does not scroll")
	await wait(0.6)
	list.scroll_vertical = 0
	await process_frame
	await _swipe(at, Vector2(150, 0))
	expect(bar.value != old, "a debug slider does not slide")
	expect(list.scroll_vertical == 0, "sliding a debug slider scrolls")
	var slid: float = bar.value
	await tap(at)
	expect(bar.value != slid, "a tap on a debug slider does nothing")
	bar.set_quietly(old)
	bar.changed.emit(old)


func _swipe(from: Vector2, way: Vector2) -> void:
	finger(from, true)
	await process_frame
	var last: Vector2 = from
	for i: int in range(1, 11):
		var to: Vector2 = from + way * float(i) / 10.0
		var event: InputEventScreenDrag = InputEventScreenDrag.new()
		event.index = 0
		event.position = root.get_screen_transform() * to
		event.relative = root.get_screen_transform().basis_xform(to - last)
		last = to
		Input.parse_input_event(event)
		Input.flush_buffered_events()
		await process_frame
	finger(last, false)
	await process_frame
	await process_frame


## Three tries from the menu and from the results, and then no more today.
func _daily() -> void:
	game.go_home()
	await until(func() -> bool: return game.mode == Game.Mode.TITLE, 3.0)
	await wait(0.6)
	await _open("daily")
	await _touch(TouchCheck.button_named(game.ui.menus["daily"] as Node, "Ride today's track"), "daily ride")
	await until(func() -> bool: return game.mode == Game.Mode.RUN, 3.0)
	var ground: float = game.run.terrain.y_at(200.0)
	for i: int in 3:
		expect(game.is_daily and game.profile.daily_tries == i + 1, "try %d is not a daily ride" % (i + 1))
		expect(game.run.terrain.y_at(200.0) == ground, "try %d has another track" % (i + 1))
		await wait(1.3)
		game.run.rider.crash(RiderSim.Fall.ROCK)
		await until(func() -> bool: return game.mode == Game.Mode.RESULTS, 5.0)
		await wait(0.4)
		var words: String = "Try %d of 3" % (i + 2) if i < 2 else "Ride again"
		await _touch(TouchCheck.button_named(game.ui.results, words), "results " + words)
		await wait(0.8)
	expect(not game.is_daily and game.mode == Game.Mode.RUN, "a fourth try is possible")
	expect(game.profile.daily_best > 0.0 and game.daily.ghost.size() > 40, "the best try is not kept")
	game.go_home()
	await until(func() -> bool: return game.mode == Game.Mode.TITLE, 3.0)
	await wait(0.6)
	await _open("daily")
	expect(TouchCheck.button_named(game.ui.menus["daily"] as Node, "Back tomorrow") != null, "tries are left")
	await _touch(TouchCheck.button_named(game.ui.menus["daily"] as Node, "Back"), "daily back")
	await wait(0.35)


## Calm ride, pause, restart, home, results, ride again, home.
func _rides() -> void:
	game.go_home()
	await until(func() -> bool: return game.mode == Game.Mode.TITLE, 3.0)
	await wait(0.6)
	await _touch(TouchCheck.button_named(game.ui.title, "Calm mode"), "calm")
	expect(game.mode == Game.Mode.RUN and game.run.calm, "calm mode does not start")
	await wait(1.4)
	for words: String in ["Resume", "Restart", "Home"]:
		if game.mode == Game.Mode.TITLE:
			break
		await _touch(TouchCheck.button_named(game.ui.hud, "Pause"), "pause")
		await wait(0.3)
		await _touch(TouchCheck.button_named(game.ui.pause, words), words)
		await wait(2.4 if words == "Resume" else 1.0)
	expect(game.mode == Game.Mode.TITLE, "home does not lead to the title")
	for words: String in ["Ride again", "Home"]:
		if game.mode == Game.Mode.TITLE:
			await tap(Vector2(700, 300))
		await until(func() -> bool: return game.mode == Game.Mode.RUN and game.run.rider.is_grounded(), 4.0)
		game.run.rider.crash(RiderSim.Fall.ROCK)
		await until(func() -> bool: return game.mode == Game.Mode.RESULTS, 5.0)
		await wait(0.4)
		await _touch(TouchCheck.button_named(game.ui.results, words), "results " + words)
		await wait(0.8)
		expect(game.mode == (Game.Mode.RUN if words == "Ride again" else Game.Mode.TITLE), "results %s leads nowhere" % words)
