class_name Game
extends Node
## Ties everything together: runs the simulation at its own pace, draws it,
## listens for touches and moves between screens.

enum Mode { LOADING, TITLE, RUN, PAUSED, RESULTS }

const MODE_NAMES: PackedStringArray = ["loading", "title", "run", "pause", "results"]
const LOADING_TIME: float = 1.2
const RESULT_DELAY: float = 0.45
const EASE_OUT_TIME: float = 1.7

var mode: Mode = Mode.LOADING
var tuning: Tuning
var profile: Profile
var goals: Goals
var run: RunSim
var view: WorldView
var ui: Ui = Ui.new()
var sound: Sound
var menu: String = ""
var riders: Array = []
var kites: Array = []
## Time our own code took for the last frame, in milliseconds.
var script_ms: float = 0.0
## Tests set this to choose the world, 0 means random.
var next_seed: int = 0
var save_path: String = Profile.DEFAULT_PATH
var auto_pause: bool = true
var started_at: int = 0

var _steps_owed: float = 0.0
var _touches: Dictionary = {}
var _pressed: bool = false
var _released: bool = false
var _held: bool = false
var _key_held: bool = false
var _loading_time: float = 0.0
var _load_step: int = 0
var _after_fade: Callable = Callable()
var _over_time: float = 0.0
var _title_goal: float = 1.0
var _corner_taps: int = 0
var _corner_time: float = 0.0
var _publish: bool = false
var _publish_wait: float = 0.0
var _seed_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _held_time: int = -1
var _held_weather: int = -1
var _held_region: int = -1
var _run_number: int = 0


func _ready() -> void:
	get_tree().auto_accept_quit = true
	get_tree().quit_on_go_back = false
	_seed_rng.randomize()
	add_child(ui)
	ui.action.connect(_on_action)
	ui.show_loading()
	if OS.has_feature("web"):
		var query: String = str(JavaScriptBridge.eval("window.location.search", true))
		_publish = query.contains("test=1")
		if query.contains("debug=1"):
			_corner_taps = -1


func _exit_tree() -> void:
	Style.release()
	Icons.release()
	DuneLayer.release()


# --------------------------------------------------------------- loading

## One piece of work per frame, so the kite rises with real progress.
func _load_next() -> void:
	match _load_step:
		0:
			tuning = Tuning.load_default()
			profile = Profile.load_from(save_path)
			goals = Goals.new()
			riders = Content.read("res://content/riders.json")["riders"]
			kites = Content.read("res://content/kites.json")["kites"]
			profile.rider = _entry(riders, profile.rider)["id"]
			profile.kite = _entry(kites, profile.kite)["id"]
			sound = Sound.new()
			add_child(sound)
		1:
			view = WorldView.new(tuning)
			add_child(view)
			move_child(view, 0)
		2:
			ui.build(goals, riders, kites, tuning)
		3:
			_apply_settings()
			_new_run(true)
			view.warm_up()
			for id: String in ui.menus:
				ui.open_menu(id, profile)
		4, 5, 6:
			# These frames are drawn behind the loading picture on purpose.
			view.update(1.0 / 60.0, 1.0)
		7:
			ui.close_menus()
			view.show_run(run, 1.0)
	_load_step += 1
	ui.loading.progress = minf(float(_load_step) / 8.0, 1.0)


func _loading(dt: float) -> void:
	_loading_time += dt
	if _load_step < 8:
		_load_next()
		return
	view.update(dt, 1.0)
	if _loading_time >= LOADING_TIME and ui.loading.has_arrived():
		ui.loading.close()
		mode = Mode.TITLE
		ui.title.open()
		started_at = Time.get_ticks_msec()
		if _corner_taps == -1:
			_corner_taps = 0
			ui.debug.visible = true


# ------------------------------------------------------------------ runs

static func local_day_time() -> float:
	var now: Dictionary = Time.get_time_dict_from_system()
	return Ambience.from_clock(float(now["hour"]) + float(now["minute"]) / 60.0)


func _entry(list: Array, id: String) -> Dictionary:
	for entry: Dictionary in list:
		if entry["id"] == id:
			return entry
	return list[0]


## Makes a fresh world. At the title Mira sits, otherwise she is on her way.
func _new_run(at_title: bool, calm: bool = false) -> void:
	var seed_value: int = next_seed if next_seed != 0 else _seed_rng.randi_range(1, 999999)
	var start: float = local_day_time()
	if _run_number > 0 and run != null and not at_title:
		start = run.ambience.day_time
	_run_number += 1
	run = RunSim.new(seed_value, tuning, start, _held_region)
	run.set_calm(calm)
	run.set_rider(_entry(riders, profile.rider))
	run.rider.glide_factor = 1.0 + float(profile.glide_level) / 6.0
	run.rider.flower_factor = 1.0 + 0.45 * float(profile.pull_level)
	run.second_chances = 1 if profile.second_chance else 0
	_hold_sky()
	if not at_title:
		run.rider.place(3.0, 13.0)
	view.rider_view.wear(_entry(riders, profile.rider))
	view.kite_view.wear(_entry(kites, profile.kite))
	_title_goal = 1.0 if at_title else 0.0
	_steps_owed = 0.0
	_over_time = 0.0
	_let_go()
	view.show_run(run, _title_goal)
	view.update(0.0, 1.0)


func _hold_sky() -> void:
	if _held_time >= 0:
		run.ambience.day_time = Ambience.TIME_POINTS[_held_time]
	run.ambience.hold_time = _held_time >= 0
	if _held_weather >= 0:
		run.ambience.set_weather(_held_weather as Ambience.Weather, true)
	run.ambience.hold_weather = _held_weather >= 0


func start_run(calm: bool = false) -> void:
	if mode != Mode.TITLE or menu != "":
		return
	run.set_calm(calm)
	run.rider.push_off()
	_title_goal = 0.0
	mode = Mode.RUN
	_let_go()
	ui.title.close()
	ui.hud.open()


func ride_again() -> void:
	var calm: bool = run.calm
	_through_fade(func() -> void:
		ui.results.close()
		ui.pause.close()
		_new_run(false, calm)
		mode = Mode.RUN
		ui.hud.open())


func go_home() -> void:
	_through_fade(func() -> void:
		ui.results.close()
		ui.pause.close()
		ui.hud.close()
		ui.hint("", Vector2.ZERO)
		_new_run(true)
		mode = Mode.TITLE
		ui.title.open())


## Runs the change while the picture is covered by the colour of the horizon.
func _through_fade(change: Callable) -> void:
	if _after_fade.is_valid():
		return
	ui.fade_color(view.palette.colors[Palette.HORIZON])
	ui.fade_to(1.0)
	_after_fade = change


func _finish_run() -> void:
	mode = Mode.RESULTS
	ui.hud.close()
	ui.hint("", Vector2.ZERO)
	ui.clear_toasts()
	var stats: RunStats = run.stats
	goals.check(profile, stats)
	var list: Array = []
	var current: Array = goals.for_level(profile.level)
	for i: int in current.size():
		list.append([current[i]["text"], profile.goals_done.has(Goals.id_of(profile.level, i))])
	goals.bank(profile, stats)
	var best: bool = stats.distance > profile.best_distance and profile.runs > 0
	profile.runs += 1
	profile.best_distance = maxf(profile.best_distance, stats.distance)
	profile.best_score = maxi(profile.best_score, stats.score)
	profile.flowers += stats.flowers
	var reward: int = goals.level_up(profile)
	profile.save()
	ui.results.fill(run, profile, best, list, reward)
	ui.results.open()


# ------------------------------------------------------------ the frame

func _process(delta: float) -> void:
	var from: int = Time.get_ticks_usec()
	tick(minf(delta, 0.1))
	script_ms = float(Time.get_ticks_usec() - from) / 1000.0


func tick(dt: float) -> void:
	if mode == Mode.LOADING:
		_loading(dt)
		ui.tick(dt)
		_tell_page(dt)
		return
	if _after_fade.is_valid() and ui.is_dark():
		var change: Callable = _after_fade
		_after_fade = Callable()
		change.call()
		ui.fade_to(0.0)
	if mode == Mode.PAUSED:
		if ui.pause.count_down(dt):
			mode = Mode.RUN
			ui.pause.close()
			_let_go()
		sound.update(dt, run, false, true)
	else:
		if auto_pause and mode == Mode.RUN and _is_upright():
			pause_run()
		_simulate(dt)
		view.held = _held
		view.update(dt, clampf(_steps_owed / RunSim.DT, 0.0, 1.0))
		_after_step(dt)
		sound.react(run.events, run.rider.state == RiderSim.State.CRASH)
		if view.has_thunder():
			sound.play("thunder", -9.0, 0.1)
		sound.update(dt, run, mode == Mode.RUN, menu != "")
		run.events.clear()
	view.camera.title = move_toward(view.camera.title, _title_goal, dt / EASE_OUT_TIME)
	if ui.title.is_open:
		ui.title.paint(view.palette.colors[Palette.TOP], view.palette.colors[Palette.HORIZON])
	_corner_time = maxf(_corner_time - dt, 0.0)
	ui.tick(dt)
	ui.debug.tick(dt, script_ms, run)
	_tell_page(dt)


## A phone held upright shows the "turn your phone" page instead of the game.
func _is_upright() -> bool:
	var window: Vector2i = DisplayServer.window_get_size()
	return window.y > window.x


func _simulate(dt: float) -> void:
	_steps_owed += dt
	while _steps_owed >= RunSim.DT:
		_steps_owed -= RunSim.DT
		run.step(_pressed, _released, _held)
		_pressed = false
		_released = false


func _after_step(dt: float) -> void:
	if mode != Mode.RUN:
		return
	ui.hud.show_run(dt, run)
	_teach()
	for i: int in run.events.count:
		match run.events.types[i]:
			SimEvents.Type.LAND_CLEAN, SimEvents.Type.LAND_PERFECT, SimEvents.Type.LAND:
				_buzz(18 if run.events.values[i] < 9.0 else 30, 0.35)
			SimEvents.Type.CRASH:
				_buzz(90, 0.7)
			SimEvents.Type.BELL:
				ui.toast("The guard is awake!")
			SimEvents.Type.CHASE_OFF:
				if run.rider.state != RiderSim.State.CRASH:
					ui.toast("You lost him")
			SimEvents.Type.RECOVER:
				if not run.calm:
					ui.toast("Second chance!")
	if not run.calm:
		for i: int in goals.check(profile, run.stats):
			sound.play("goal", -11.0)
			ui.toast("Goal: " + String(goals.for_level(profile.level)[i]["text"]))
	if run.over:
		_over_time += dt
		if _over_time >= RESULT_DELAY:
			_finish_run()


## Two hints in the world, only until each has been done once.
func _teach() -> void:
	var words: String = ""
	var rider: RiderSim = run.rider
	if not profile.knows_jump:
		if run.stats.jumps > 0:
			profile.knows_jump = true
			profile.save()
		elif rider.state == RiderSim.State.GROUND and rider.x > 18.0:
			words = "Tap to jump"
	elif not profile.knows_flip:
		if run.stats.flips > 0:
			profile.knows_flip = true
			profile.save()
		elif rider.state == RiderSim.State.AIR and run.terrain.y_at(rider.x) - rider.y > 1.2:
			words = "Hold to flip"
	if words == "":
		ui.hint("", Vector2.ZERO)
		return
	var unit: float = view.get_viewport_rect().size.x / view.camera.width
	var at: Vector2 = Vector2(rider.x - view.camera.left() + 3.2, rider.y - view.camera.top() - 2.6) * unit
	ui.hint(words, at)


func _buzz(ms: int, strength: float) -> void:
	if profile.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, strength)


# --------------------------------------------------------------- actions

func pause_run() -> void:
	if mode != Mode.RUN or run.over or _after_fade.is_valid():
		return
	mode = Mode.PAUSED
	ui.hint("", Vector2.ZERO)
	ui.hud.close()
	ui.pause.open()


func _on_action(what: String, value: Variant) -> void:
	if what != "music" and what != "effects":
		sound.play("tap", -9.0, 0.03)
	match what:
		"goals", "riders", "workshop", "settings":
			if mode == Mode.TITLE and menu == "":
				menu = what
				ui.title.close()
				ui.open_menu(what, profile)
		"back":
			_close_menu()
		"calm":
			start_run(true)
		"pause":
			pause_run()
		"resume":
			if mode == Mode.PAUSED and not ui.pause.is_counting():
				ui.pause.start_count()
				ui.hud.open()
		"restart", "again":
			ride_again()
		"home":
			go_home()
		"rider":
			profile.rider = value
			view.rider_view.wear(_entry(riders, profile.rider))
			run.set_rider(_entry(riders, profile.rider))
			_changed()
		"buy":
			_buy(value)
		"kite":
			_choose_kite(value)
		"music", "effects":
			profile.set(what, value)
			_apply_settings()
		"setting":
			var pair: Array = value
			profile.set(pair[0], pair[1])
			_apply_settings()
			profile.save()
		"reset":
			profile.reset_progress()
			view.rider_view.wear(_entry(riders, profile.rider))
			view.kite_view.wear(_entry(kites, profile.kite))
			_changed()
		_:
			_debug_action(what, value)


func _changed() -> void:
	profile.save()
	if menu != "":
		(ui.menus[menu] as MenuScreen).refresh(profile)


func _close_menu() -> void:
	if menu == "":
		return
	menu = ""
	profile.save()
	ui.close_menus()
	ui.title.open()


func _buy(id: String) -> void:
	var price: int = WorkshopScreen.price_of(id, profile)
	if price < 0 or price > profile.flowers:
		return
	profile.flowers -= price
	match id:
		"glide":
			profile.glide_level += 1
		"pull":
			profile.pull_level += 1
		"chance":
			profile.second_chance = true
	_changed()


func _choose_kite(id: String) -> void:
	var entry: Dictionary = _entry(kites, id)
	var price: int = entry["price"]
	if not profile.kites.has(id):
		if price > profile.flowers:
			return
		profile.flowers -= price
		profile.kites.append(id)
	profile.kite = id
	view.kite_view.wear(entry)
	_changed()


func _apply_settings() -> void:
	view.reduced_motion = profile.reduced_motion
	view.camera.reduced_motion = profile.reduced_motion
	sound.music_volume = profile.music
	sound.effects_volume = profile.effects
	ui.arrange(profile.left_handed)


func _debug_action(what: String, value: Variant) -> void:
	match what:
		"debug_seed":
			next_seed = value
			ui.title.close()
			ride_again()
		"debug_region":
			_held_region = value
			ui.title.close()
			ride_again()
		"debug_time":
			_held_time = value
			_hold_sky()
		"debug_weather":
			_held_weather = value
			_hold_sky()


# ----------------------------------------------------------------- input

func _let_go() -> void:
	_touches.clear()
	_key_held = false
	_pressed = false
	_released = false
	_held = false


func _press() -> void:
	if mode == Mode.TITLE and menu == "" and not _after_fade.is_valid():
		start_run()
	elif mode == Mode.RUN:
		_pressed = true
	_held = mode == Mode.RUN


func _release() -> void:
	if _held and _touches.is_empty() and not _key_held:
		_held = false
		_released = true


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch):
		return
	var touch: InputEventScreenTouch = event
	if sound != null:
		sound.wake()
	if touch.pressed:
		# Five quick taps in the top-left corner open the debug panel.
		if touch.position.x < 110.0 and touch.position.y < 110.0:
			_corner_taps = _corner_taps + 1 if _corner_time > 0.0 else 1
			_corner_time = 1.0
			if _corner_taps >= 5 and mode != Mode.LOADING:
				_corner_taps = 0
				ui.debug.visible = not ui.debug.visible
	elif _touches.has(touch.index):
		_touches.erase(touch.index)
		_release()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_press()
		if _held:
			_touches[(event as InputEventScreenTouch).index] = true
	elif event is InputEventKey and not event.is_echo():
		sound.wake()
		var key: InputEventKey = event
		if key.keycode == KEY_SPACE or key.keycode == KEY_UP:
			if key.pressed:
				_press()
				_key_held = _held
			elif _key_held:
				_key_held = false
				_release()
		elif key.keycode == KEY_ESCAPE and key.pressed:
			go_back()


## Esc on desktop and the back button on Android.
func go_back() -> void:
	if mode == Mode.LOADING:
		return
	if ui.debug.visible:
		ui.debug.visible = false
	elif menu != "":
		_close_menu()
	elif mode == Mode.RUN:
		pause_run()
	elif mode == Mode.PAUSED:
		_on_action("resume", null)
	elif mode == Mode.RESULTS:
		go_home()
	elif OS.has_feature("mobile"):
		get_tree().quit()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			go_back()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			if sound != null:
				sound.rest(false)
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			if auto_pause:
				if sound != null:
					sound.rest(true)
				if mode == Mode.RUN:
					pause_run()
				elif mode == Mode.PAUSED:
					ui.hud.close()
					ui.pause.open()
		NOTIFICATION_WM_CLOSE_REQUEST:
			if profile != null:
				profile.save()


## In test mode the web page can read what the game is doing.
func _tell_page(dt: float) -> void:
	if not _publish:
		return
	_publish_wait -= dt
	if _publish_wait > 0.0:
		return
	_publish_wait = 0.1
	var metres: float = run.stats.distance if run != null else 0.0
	JavaScriptBridge.eval("window.tharDrift={screen:'%s',menu:'%s',distance:%.1f,ready:%s}" % [MODE_NAMES[mode], menu, metres, "true" if mode != Mode.LOADING else "false"], true)
