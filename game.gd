class_name Game
extends Node
## Ties everything together: runs the simulation at its own pace, draws it,
## listens for touches and moves between screens.

enum Mode { LOADING, TITLE, RUN, PAUSED, RESULTS }

const MODE_NAMES: PackedStringArray = ["loading", "title", "run", "pause", "results"]
const LOADING_TIME: float = 1.2
## Results wait at least this long, and for the end of the fall or a tap.
const RESULT_DELAY: float = 0.25
const EASE_OUT_TIME: float = 1.7
## Only how time is shown changes, the simulation runs the same steps.
const FREEZE_TIME: float = 0.05
const SLOW_TIME: float = 0.3
const SLOW_PACE: float = 0.35
const KITE_CUT: Color = Color("#FFE45C")
const LOST: Color = Color("#FF9A84")
const STRING_HINT: String = "Flip through the string"
const PRIZE_FLOWERS: int = 200
const MOMENT_WORDS: PackedStringArray = [
	"Rooftop run! Stay off the street", "Storm wall! Tricks push it back", "Kite festival! Every cut lifts you up",
	"Camel caravan! Tap on every back", "The bridge is falling! Do not stop", "Stepwell plunge! Hold on",
]
const MOMENT_ENDS: PackedStringArray = ["Across the old town!", "You outran the storm!", "What a festival!", "Good ride, caravan!", "Safe on the other side!", "Back into the light!"]
const MOMENT_CLEAN: PackedStringArray = ["Never touched the street!", "Not one rock broken!", "Two cuts in one jump!", "You played the whole tune!", "Not one sloppy step!", "A perfect plunge!"]

var mode: Mode = Mode.LOADING
var tuning: Tuning
var profile: Profile
var goals: Goals
var journey: Journey
var daily: Daily
## True while the ride is one of the three daily tries.
var is_daily: bool = false
var run: RunSim
var view: WorldView
var ui: Ui = Ui.new()
var sound: Sound
var menu: String = ""
var riders: Array = []
var kites: Array = []
## Time our own code took for the last frame, in milliseconds.
## Tests set this to choose the world, 0 means random.
var next_seed: int = 0
## The first pieces of the ground, also for tests. Empty means an opening.
var next_plan: PackedStringArray = PackedStringArray()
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
## Slow things in a ride take turns with this.
var _ticks: int = 0
var _unsaved: bool = false
var _skip_fall: bool = false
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
var _freeze: float = 0.0
var _warned_lasso: bool = false
var _had_ribbons: bool = false
var _slow: float = 0.0
## The place whose postcard is shown when the ride is over.
var _new_place: int = -1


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
	Postcard.release()
	DuneLayer.release()


# --------------------------------------------------------------- loading

## One piece of work per frame, so the kite rises with real progress.
func _load_next() -> void:
	match _load_step:
		0:
			tuning = Tuning.load_default()
			profile = Profile.load_from(save_path)
			goals = Goals.new()
			journey = Journey.new()
			daily = Daily.new()
			_check_day()
			riders = Content.read("res://content/riders.json")["riders"]
			kites = Content.read("res://content/kites.json")["kites"]
			profile.rider = _entry(riders, profile.rider)["id"]
			profile.kite = _entry(kites, profile.kite)["id"]
			sound = Sound.new()
			add_child(sound)
		1:
			view = WorldView.new(tuning, kites[-1], riders[0])
			add_child(view)
			move_child(view, 0)
			view.fall.cue.connect(sound.cue)
			view.life.heard.connect(sound.noticed)
		2:
			ui.build(goals, riders, kites, tuning, journey)
			ui.story.ended.connect(_on_story_end)
			# Every picture is drawn once while the loading picture hides it.
			ui.story.play(0, "", true)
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
			ui.story.close()
			view.show_run(run, 1.0)
	_load_step += 1
	ui.loading.progress = minf(float(_load_step) / 8.0, 1.0)


func _loading(dt: float) -> void:
	# The first frame's time passed before the picture could be seen.
	if _load_step > 0:
		_loading_time += dt
	if _load_step < 8:
		_load_next()
		return
	view.update(dt, 1.0)
	sound.start_next()
	if ui.letters.draw_next():
		return
	if _loading_time >= LOADING_TIME and ui.loading.has_arrived():
		ui.loading.close()
		mode = Mode.TITLE
		ui.title.open()
		if not profile.saw_story:
			ui.story.play(0, "", true)
			profile.saw_story = true
			profile.save()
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
	if is_daily:
		seed_value = Daily.seed_of(daily.day)
		start = Daily.hour_of(daily.day)
	var place: int = 0 if is_daily else profile.start_place
	run = RunSim.new(seed_value, tuning, start, -1 if is_daily else _held_region, PackedStringArray() if is_daily else next_plan, int(journey.places[place]["region"]))
	run.set_calm(calm)
	view.daily = daily if is_daily else null
	view.rider_view.wear(riders[0] if is_daily else _entry(riders, profile.rider))
	view.kite_view.wear(_entry(kites, profile.kite))
	ui.title.set_start(place, journey.title(place))
	if is_daily:
		# The same for everyone: Mira, and nothing from the workshop.
		run.stats.daily = 1
		daily.begin()
		_start_picture(at_title)
		return
	run.set_journey(journey, place, profile.place)
	run.set_rider(_entry(riders, profile.rider))
	run.rider.glide_factor = 1.0 + float(profile.glide_level) / 6.0
	run.rider.flower_factor = 1.0 + 0.45 * float(profile.pull_level)
	run.second_chances = 1 if profile.second_chance else 0
	_hold_sky()
	_start_picture(at_title)


func _start_picture(at_title: bool) -> void:
	Laps.forget()
	if not at_title:
		run.rider.place(3.0, 13.0)
	_title_goal = 1.0 if at_title else 0.0
	_steps_owed = 0.0
	_over_time = 0.0
	_skip_fall = false
	_freeze = 0.0
	_slow = 0.0
	ui.clear_shouts()
	_let_go()
	view.prize = _prize_kite()
	view.show_run(run, _title_goal)
	view.update(0.0, 1.0)


## The kite the master flies: the next one she has not won yet.
func _prize_kite() -> Dictionary:
	var last: Dictionary = kites[0]
	for entry: Dictionary in kites:
		if int(entry["price"]) == -1:
			last = entry
			if not profile.kites.has(entry["id"]):
				return entry
	return last


func _win_kite() -> void:
	var entry: Dictionary = view.prize
	if profile.kites.has(entry["id"]):
		profile.flowers += PRIZE_FLOWERS
		ui.toast("You beat him again! +%d marigolds" % PRIZE_FLOWERS)
	else:
		profile.kites.append(String(entry["id"]))
		ui.toast("You won his kite: %s" % entry["name"])
	_unsaved = true


## Writing the save takes up to a few frames on a phone, so what she wins or
## learns in a ride is written when the ride stops: end, pause or leaving the app.
func _keep() -> void:
	if _unsaved:
		_unsaved = false
		profile.save()


## A new day brings a new track and three new tries.
func _check_day() -> void:
	var today: String = Daily.today()
	daily.day = today
	if profile.daily_day != today:
		profile.daily_day = today
		profile.daily_tries = 0
		profile.daily_best = 0.0
	daily.load_ghost(_ghost_path())


func _ghost_path() -> String:
	return save_path.get_basename() + "_ghost.bin"


func start_daily() -> void:
	if profile.daily_tries >= Daily.TRIES or _after_fade.is_valid():
		return
	_through_fade(func() -> void:
		menu = ""
		ui.close_menus()
		ui.title.close()
		_begin_daily())


func _begin_daily() -> void:
	is_daily = true
	profile.daily_tries += 1
	profile.save()
	_new_run(false)
	mode = Mode.RUN
	ui.hud.open()
	ui.toast("Daily ride: try %d of %d" % [profile.daily_tries, Daily.TRIES])


## Also a try that is given up counts, if it was the best one.
func _bank_daily() -> void:
	if is_daily and run.stats.distance > profile.daily_best:
		profile.daily_best = run.stats.distance
		daily.keep()
		daily.save(_ghost_path())
		profile.save()


## A place she has never been to: its postcard, and rides may start there.
func _arrive(place: int) -> void:
	if place <= profile.place:
		ui.toast(journey.title(place) + "!", true)
		return
	profile.place = place
	ui.toast("You reached the %s!" % journey.title(place), true)
	if place == journey.count() - 1 and not profile.kites.has("golden"):
		profile.kites.append("golden")
		ui.toast("The golden kite is yours")
	_new_place = place
	_unsaved = true


func _on_story_end() -> void:
	if mode == Mode.RESULTS and not ui.results.is_open and not _after_fade.is_valid():
		ui.results.open()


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
	Laps.forget()
	_title_goal = 0.0
	mode = Mode.RUN
	_let_go()
	ui.story.close()
	ui.title.close()
	ui.hud.open()


func ride_again() -> void:
	_keep()
	var calm: bool = run.calm
	_through_fade(func() -> void:
		ui.results.close()
		ui.pause.close()
		_bank_daily()
		if is_daily and profile.daily_tries < Daily.TRIES and daily.day == profile.daily_day:
			_begin_daily()
			return
		is_daily = false
		_new_run(false, calm)
		mode = Mode.RUN
		ui.hud.open())


func go_home() -> void:
	_keep()
	_through_fade(func() -> void:
		ui.results.close()
		ui.pause.close()
		ui.hud.close()
		ui.hint("", Vector2.ZERO)
		_bank_daily()
		is_daily = false
		_check_day()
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
	_unsaved = false
	ui.hud.close()
	ui.hint("", Vector2.ZERO)
	ui.clear_toasts()
	var stats: RunStats = run.stats
	goals.check(profile, stats)
	var list: Array = []
	var current: Array = goals.for_level(profile.level)
	for i: int in current.size():
		list.append([current[i]["text"], profile.goals_done.has(Goals.id_of(current[i]))])
	goals.bank(profile, stats)
	var best: bool = stats.distance > profile.best_distance and profile.runs > 0
	var nearly: String = Nearly.line(run, profile, goals, journey, profile.daily_best if is_daily else profile.best_distance)
	_bank_daily()
	profile.runs += 1
	profile.best_distance = maxf(profile.best_distance, stats.distance)
	profile.best_score = maxi(profile.best_score, stats.score)
	profile.flowers += stats.flowers
	var reward: int = goals.level_up(profile)
	profile.save()
	var again: String = "Ride again"
	if is_daily and profile.daily_tries < Daily.TRIES:
		again = "Try %d of %d" % [profile.daily_tries + 1, Daily.TRIES]
	ui.results.fill(run, profile, best, list, reward, nearly, again)
	if _new_place > 0:
		ui.story.play(_new_place, journey.title(_new_place), false)
		_new_place = -1
	else:
		ui.results.open()


# ------------------------------------------------------------ the frame

func _process(delta: float) -> void:
	Laps.frame(mode == Mode.RUN)
	tick(minf(delta, 0.1))
	Laps.scripts_done()


func tick(dt: float) -> void:
	Laps.start()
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
		var shown: float = _pace(dt)
		_simulate(shown)
		Laps.lap(Laps.Part.SIM)
		view.held = _held
		view.update(shown, clampf(_steps_owed / RunSim.DT, 0.0, 1.0))
		_after_step(dt)
		Laps.lap(Laps.Part.NUMBERS)
		sound.who = riders[0]["id"] if is_daily else profile.rider
		sound.react(run.events, run.rider.state == RiderSim.State.CRASH)
		if view.has_thunder():
			sound.play("thunder", -9.0, 0.1)
		sound.music.slowed = _slow > 0.0 or _freeze > 0.0
		sound.update(dt, run, mode == Mode.RUN, menu != "")
		Laps.lap(Laps.Part.SOUND)
		run.events.clear()
	view.camera.title = move_toward(view.camera.title, _title_goal, dt / EASE_OUT_TIME)
	if ui.title.is_open:
		ui.title.paint(view.palette.colors[Palette.TOP], view.palette.colors[Palette.HORIZON])
	_corner_time = maxf(_corner_time - dt, 0.0)
	ui.tick(dt)
	ui.debug.tick(dt, run)
	Laps.lap(Laps.Part.SCREENS)
	_tell_page(dt)


## Freezes and slow motion for the best moments. Returns the time to show.
func _pace(dt: float) -> float:
	var left: float = dt
	var used: float = minf(_freeze, left)
	_freeze -= used
	left -= used
	used = minf(_slow, left)
	_slow -= used
	return left - used + used * SLOW_PACE


func _slow_down(freeze: float, slow: float) -> void:
	if not profile.reduced_motion and not run.calm:
		_freeze = maxf(_freeze, freeze)
		_slow = maxf(_slow, slow)


## A calm ride stays quiet: no big words there.
func _say(words: String, at: Vector2, color: Color = Style.CREAM, size: int = 40) -> void:
	if not run.calm:
		ui.shout(words, at, color, size, _beside(1.6, 0.0).x)


## Where words about Mira go on the screen.
func _beside(x: float, y: float) -> Vector2:
	var screen: Vector2 = view.get_viewport_rect().size
	return view.camera.to_screen(Vector2(run.rider.x, run.rider.y), screen) + Vector2(x, y) * (screen.x / view.camera.width)


## A phone held upright shows the "turn your phone" page instead of the game.
func _is_upright() -> bool:
	var window: Vector2i = DisplayServer.window_get_size()
	return window.y > window.x


func _simulate(dt: float) -> void:
	_steps_owed += dt
	while _steps_owed >= RunSim.DT:
		_steps_owed -= RunSim.DT
		if is_daily:
			daily.write(run.rider)
		run.step(_pressed, _released, _held)
		_pressed = false
		_released = false


func _after_step(dt: float) -> void:
	if mode != Mode.RUN:
		return
	ui.hud.show_run(dt, run)
	if run.rider.ability == RiderSim.Ability.BEAT and _slow <= 0.0:
		run.rider.hear_beat(sound.music.beat_age, sound.music.beat_length)
	ui.hud.show_guard(dt, run.chaser, run.rider.x, view.camera.left())
	_teach()
	var banked: int = 0
	var perfect: bool = false
	for i: int in run.events.count:
		if run.events.types[i] == SimEvents.Type.BANK:
			banked += int(run.events.values[i])
		perfect = perfect or run.events.types[i] == SimEvents.Type.LAND_PERFECT
	for i: int in run.events.count:
		match run.events.types[i]:
			SimEvents.Type.LAND_PERFECT:
				_slow_down(FREEZE_TIME, 0.0)
				_buzz(40, 0.6)
				_say("Perfect!  +" + Style.number(banked) if banked >= 100 else "Perfect!", _beside(5.8, -3.4), Style.MARIGOLD)
			SimEvents.Type.LAND_CLEAN, SimEvents.Type.LAND:
				_buzz(18 if run.events.values[i] < Sound.HARD else 45, 0.35 if run.events.values[i] < Sound.HARD else 0.7)
			SimEvents.Type.LAND_SLOPPY:
				_buzz(60, 0.6)
				_say("Sloppy! Ribbons lost" if _had_ribbons else "Sloppy!", _beside(5.8, -3.4), LOST)
			SimEvents.Type.BANK:
				if banked >= 100 and not perfect:
					_say("+" + Style.number(banked), _beside(5.8, -3.4))
			SimEvents.Type.NEAR_MISS:
				_slow_down(0.0, SLOW_TIME)
				_buzz(25, 0.5)
				_say("Close call!", _beside(5.4, -3.4), Style.MARIGOLD)
			SimEvents.Type.CUT:
				_slow_down(0.0, SLOW_TIME)
				_buzz(50, 0.7)
				var cuts: int = int(run.events.values[i])
				_say("Kai po che!" if cuts < 2 else "Kai po che!  %d in a row" % cuts, _beside(7.0, -4.2), KITE_CUT, 58)
			SimEvents.Type.MOMENT_ON:
				ui.toast(MOMENT_WORDS[int(run.events.values[i])], true)
			SimEvents.Type.MOMENT_DONE:
				_buzz(60, 0.7)
				_say("%s  +%d" % [(MOMENT_CLEAN if run.moment.clean else MOMENT_ENDS)[int(run.events.values[i])], run.moment.reward()], _beside(8.0, -5.0), Style.MARIGOLD, 46)
			SimEvents.Type.PLACE:
				_buzz(60, 0.7)
				_arrive(int(run.events.values[i]))
			SimEvents.Type.BEAT:
				_buzz(40, 0.7)
				_say("On the beat!", _beside(5.8, -4.4), Style.MARIGOLD, 46)
			SimEvents.Type.CAMEL:
				_buzz(20, 0.4)
				var row: int = int(run.events.values[i])
				if row == MomentSim.TUNE:
					_say("The whole tune!", _beside(6.4, -4.0), Style.MARIGOLD, 52)
				elif row > 1:
					_say("%d in a row" % row, _beside(5.0, -3.6), Style.CREAM, 34)
			SimEvents.Type.STORM_BACK:
				_say("Pushed it back!", _beside(9.5, -5.6), Style.CREAM, 34)
			SimEvents.Type.BONK:
				_buzz(60, 0.6)
				_say("Mind your head!", _beside(5.6, -3.6), LOST)
			SimEvents.Type.DUEL_CUT:
				_slow_down(0.0, SLOW_TIME)
				_buzz(50, 0.7)
				_say("Kai po che!  %d of %d" % [int(run.events.values[i]), DuelSim.NEEDED], _beside(7.0, -4.2), KITE_CUT, 58)
			SimEvents.Type.SNAP:
				_buzz(60, 0.6)
				_say("Cut! Ribbons lost", _beside(6.2, -3.6), LOST)
			SimEvents.Type.SPEND:
				_say("-%d ribbons" % int(run.events.values[i]), _beside(5.0, -3.2), LOST, 34)
			SimEvents.Type.LASSO_SPIN:
				_say("Jump the lasso!" if not _warned_lasso else "Lasso!", _beside(5.5, -4.0), LOST)
				_warned_lasso = true
			SimEvents.Type.LASSO_HIT:
				_buzz(60, 0.6)
			SimEvents.Type.LASSO_MISS:
				_say("Missed!", _beside(4.4, -3.4))
			SimEvents.Type.SHORTCUT:
				ui.toast("He took a short cut! Jump over him", true)
			SimEvents.Type.SECOND_RIDER:
				ui.toast("He brought a friend!", true)
			SimEvents.Type.DUEL_ON:
				ui.toast("Kite master! Cut his string 3 times", true)
			SimEvents.Type.DUEL_WON:
				_win_kite()
			SimEvents.Type.DUEL_LOST:
				ui.toast("Ha ha! Maybe next time", true)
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
	_ticks += 1
	if not run.calm and (run.over or _ticks % 6 == 0):
		for i: int in goals.check(profile, run.stats):
			sound.play("goal", -11.0)
			ui.toast("Goal: " + String(goals.for_level(profile.level)[i]["text"]))
	if run.over:
		_over_time += dt
		if _over_time >= RESULT_DELAY and (view.fall.is_done() or _skip_fall):
			_finish_run()
	_had_ribbons = run.tricks.ribbons > 0


## Three hints in the world, only until each has been done once.
func _teach() -> void:
	var words: String = ""
	var rider: RiderSim = run.rider
	if not profile.knows_jump:
		if run.stats.jumps > 0:
			profile.knows_jump = true
			_unsaved = true
		elif rider.state == RiderSim.State.GROUND and rider.x > 18.0:
			words = "Tap to jump"
	elif not profile.knows_flip:
		if run.stats.flips > 0:
			profile.knows_flip = true
			_unsaved = true
		elif rider.state == RiderSim.State.AIR and run.terrain.y_at(rider.x) - rider.y > 1.2:
			words = "Hold to flip"
	elif not profile.knows_string and not run.calm:
		words = _string_hint()
	if words == "":
		ui.hint("", Vector2.ZERO)
		return
	# The string stays free of words: its hint sits on the sand below her.
	ui.hint(words, _beside(3.2, 4.4 if words == STRING_HINT else -2.6))


## Shown while the very first rival is near, then never again.
func _string_hint() -> String:
	for e: Element in run.terrain.elements:
		if e.kind != Element.Kind.RIVAL or e.x0 > run.rider.x + 34.0:
			continue
		if e.used and e.x1 > run.rider.x - 20.0:
			profile.knows_string = true
			_unsaved = true
			return ""
		if not e.used:
			return STRING_HINT
	return ""


func _buzz(ms: int, strength: float) -> void:
	if profile.vibration and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, strength)


# --------------------------------------------------------------- actions

func pause_run() -> void:
	if mode != Mode.RUN or run.over or _after_fade.is_valid():
		return
	mode = Mode.PAUSED
	_keep()
	ui.hint("", Vector2.ZERO)
	ui.hud.close()
	ui.pause.open()


func _on_action(what: String, value: Variant) -> void:
	if what != "music" and what != "effects":
		sound.play("tap", -9.0, 0.03)
	match what:
		"goals", "riders", "workshop", "settings", "journey", "daily":
			if mode == Mode.TITLE and menu == "":
				if what == "daily":
					_check_day()
				menu = what
				ui.story.close()
				ui.title.close()
				ui.open_menu(what, profile)
		"back":
			_close_menu()
		"calm":
			start_run(true)
		"daily_ride":
			start_daily()
		"start_place":
			profile.start_place = clampi(int(value), 0, profile.place)
			_changed()
			_new_run(true)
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
			_check_day()
			daily.ghost.clear()
			_new_run(true)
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
		if price < 0 or price > profile.flowers:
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
		"debug_layer":
			var which: WorldView.Extra = value
			view.show_extra(which, not view.shows(which))
			# The late frames count again from here, to compare with and without.
			Laps.forget()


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
	elif mode == Mode.RESULTS and ui.story.is_open:
		ui.story.skip()
	elif mode == Mode.RUN and run.over:
		# Nobody has to watch the whole joke.
		_skip_fall = true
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
	elif mode == Mode.RESULTS and ui.story.is_open:
		ui.story.skip()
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
			# Also while she lies in the sand, when there is nothing left to pause:
			# a phone may close an app that is out of sight without a word.
			_keep()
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
