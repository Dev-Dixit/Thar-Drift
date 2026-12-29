class_name Sound
extends Node
## Plays the baked files in audio/files. Nothing is generated live and no bus
## effects are used, so it sounds the same on Android and on the web.

const FOLDER: String = "res://audio/files/"
## Name of the sound, number of variations, volume in dB, how much the pitch varies.
const EVENTS: Dictionary = {
	SimEvents.Type.JUMP: ["jump", 3, -9.0, 0.05],
	SimEvents.Type.LAUNCH: ["flip", 3, -20.0, 0.08],
	SimEvents.Type.LAND: ["land", 3, -7.0, 0.06],
	SimEvents.Type.LAND_CLEAN: ["clean", 3, -6.0, 0.03],
	SimEvents.Type.LAND_PERFECT: ["perfect", 3, -9.0, 0.0],
	SimEvents.Type.FLIP: ["flip", 3, -9.0, 0.06],
	SimEvents.Type.ROPE_ON: ["rope_on", 3, -10.0, 0.0],
	SimEvents.Type.ROPE_OFF: ["jump", 3, -17.0, 0.05],
	SimEvents.Type.WALL_ON: ["land", 3, -11.0, 0.06],
	SimEvents.Type.WALL_OFF: ["jump", 3, -13.0, 0.05],
	SimEvents.Type.AWNING: ["awning", 3, -7.0, 0.03],
	SimEvents.Type.WATER_ON: ["splash", 3, -9.0, 0.06],
	SimEvents.Type.WATER_OFF: ["splash", 3, -17.0, 0.06],
	SimEvents.Type.RAVINE: ["ravine", 1, -11.0, 0.04],
	SimEvents.Type.FLOWER: ["flower", 10, -13.0, 0.0],
	SimEvents.Type.POT: ["pot", 3, -8.0, 0.05],
	SimEvents.Type.ROCK_BREAK: ["rock", 3, -7.0, 0.05],
	SimEvents.Type.CRASH: ["crash", 3, -6.0, 0.03],
	SimEvents.Type.GLIDE_ON: ["glide_on", 1, -9.0, 0.03],
	SimEvents.Type.GLIDE_OFF: ["glide_off", 1, -14.0, 0.05],
	SimEvents.Type.BELL: ["guard_bell", 1, -9.0, 0.0],
	SimEvents.Type.CHASE_ON: ["drum_low", 3, -8.0, 0.0],
	SimEvents.Type.CHASE_OFF: ["safe", 1, -13.0, 0.0],
	SimEvents.Type.RIBBON: ["tap", 3, -20.0, 0.05],
	SimEvents.Type.BANK: ["bank", 1, -17.0, 0.0],
	SimEvents.Type.KITE_FULL: ["ready", 1, -13.0, 0.0],
	SimEvents.Type.RECOVER: ["glide_on", 1, -9.0, 0.0],
	SimEvents.Type.PUSH_OFF: ["jump", 3, -14.0, 0.04],
	SimEvents.Type.LAND_SLOPPY: ["thud", 3, -5.0, 0.05],
	SimEvents.Type.NEAR_MISS: ["whoosh", 3, -4.0, 0.05],
	SimEvents.Type.PUMP: ["glide_off", 1, -12.0, 0.08],
	SimEvents.Type.SPEND: ["tap", 3, -14.0, 0.05],
	SimEvents.Type.ROOF_ON: ["wood", 3, -13.0, 0.05],
	SimEvents.Type.BEAM: ["whoosh", 3, -17.0, 0.05],
	SimEvents.Type.CART: ["hay", 3, -5.0, 0.04],
	SimEvents.Type.CART_BREAK: ["wood", 3, -5.0, 0.05],
	SimEvents.Type.CRUMBLE_CRACK: ["crack", 3, -6.0, 0.05],
	SimEvents.Type.CRUMBLE: ["rubble", 1, -8.0, 0.04],
	SimEvents.Type.CUT: ["cut", 3, -5.0, 0.03],
	SimEvents.Type.SNAP: ["snap", 1, -5.0, 0.03],
	SimEvents.Type.HUNT: ["strike", 1, -10.0, 0.03],
	SimEvents.Type.DUEL_ON: ["horn", 1, -6.0, 0.0],
	SimEvents.Type.DUEL_STRIKE: ["strike", 1, -7.0, 0.02],
	SimEvents.Type.DUEL_CUT: ["cut", 3, -4.0, 0.03],
	SimEvents.Type.DUEL_WON: ["victory", 1, -6.0, 0.0],
	SimEvents.Type.DUEL_LOST: ["laugh", 1, -6.0, 0.0],
	SimEvents.Type.LASSO_SPIN: ["lasso_spin", 1, -8.0, 0.03],
	SimEvents.Type.LASSO_THROW: ["lasso_throw", 1, -7.0, 0.03],
	SimEvents.Type.LASSO_HIT: ["lasso_hit", 1, -5.0, 0.03],
	SimEvents.Type.LASSO_MISS: ["whoosh", 3, -9.0, 0.05],
	SimEvents.Type.SHORTCUT: ["guard_bell", 1, -9.0, 0.0],
	SimEvents.Type.SHORTCUT_PASSED: ["safe", 1, -13.0, 0.0],
	SimEvents.Type.SECOND_RIDER: ["drum_low", 3, -6.0, 0.0],
	SimEvents.Type.MOMENT_ON: ["gong", 1, -5.0, 0.0],
	SimEvents.Type.MOMENT_DONE: ["victory", 1, -9.0, 0.0],
	SimEvents.Type.CAMEL: ["camel", 8, -5.0, 0.0],
	SimEvents.Type.STORM_BACK: ["lasso_throw", 1, -7.0, 0.06],
	SimEvents.Type.PLANKS: ["wood", 3, -14.0, 0.12],
	SimEvents.Type.BONK: ["thud", 3, -4.0, 0.05],
	SimEvents.Type.CALL: ["call", 3, -13.0, 0.04],
	SimEvents.Type.BEAT: ["drum_low", 3, -3.0, 0.0],
	SimEvents.Type.AIR_JUMP: ["jump", 3, -5.0, 0.05],
	SimEvents.Type.PLACE: ["gong", 1, -5.0, 0.0],
}
const OTHERS: Dictionary = {"tap": 3, "goal": 1, "thunder": 1, "kaipoche": 3, "thud": 3, "cheer": 1,
	"pat": 3, "knock": 3, "tick": 3, "spray": 3, "lick": 3, "goat": 3, "dog": 3, "wings": 3, "plop": 1, "bonk": 1, "twang": 1,
	"squeak": 1, "drop": 1, "camel_grunt": 1, "temple": 1, "guard": 3}
## What every rider can say without a word.
const PEOPLE: PackedStringArray = ["mira", "kabir", "tara", "dadi"]
const SAYS: Dictionary = {"hup": 2, "whoa": 2, "oof": 2, "laugh": 1, "spit": 1, "sneeze": 1}
## What happens in a fall: sound, dB and how much the pitch varies. She has her
## own voice for the ones that start with a colon.
const CUES: Dictionary = {
	"thud": ["thud", -7.0, 0.08], "pat": ["pat", -8.0, 0.08], "oof": [":oof", -6.0, 0.03], "spit": [":spit", -4.0, 0.0],
	"laugh": [":laugh", -5.0, 0.0], "plop": ["plop", -4.0, 0.04], "bonk": ["bonk", -4.0, 0.04], "twang": ["twang", -7.0, 0.05],
	"pot": ["pot", -7.0, 0.04], "knock": ["knock", -5.0, 0.03], "whoosh": ["whoosh", -9.0, 0.05], "hay": ["hay", -4.0, 0.04],
	"beam": ["wood", -8.0, 0.04], "squeak": ["squeak", 0.0, 0.0], "whoa": [":whoa", -4.0, 0.0], "drop": ["drop", -3.0, 0.0],
	"grunt": ["camel_grunt", -4.0, 0.03], "lick": ["lick", -3.0, 0.06], "sneeze": [":sneeze", -4.0, 0.0], "guard": ["guard", -5.0, 0.03],
}
const NOTICED: Dictionary = {
	"goats": ["goat", -9.0, 0.07], "dog": ["dog", -8.0, 0.04], "hens": ["wings", -8.0, 0.10], "heron": ["wings", -8.0, 0.03],
	"peacock": ["flip", -15.0, 0.10], "washing": ["awning", -14.0, 0.05], "children": ["cheer", -17.0, 0.10], "tea": ["knock", -17.0, 0.02],
}
const LOOPS: PackedStringArray = ["wind", "storm", "sand_low", "sand_mid", "sand_fine", "sand_slow", "sand_carve", "rope", "stone", "water", "rain", "gallop", "crickets", "murmur", "crest"]
## These are played by two players in turn, each time from another place, so
## nothing comes round again. Between them they fade for this many seconds.
const NEVER_AGAIN: PackedStringArray = ["sand_low", "sand_mid", "sand_fine", "sand_slow", "sand_carve", "rope", "stone", "water", "wind"]
const FADE: float = 1.3
const DRONES: PackedStringArray = ["drone_day", "drone_night"]
const QUIET: float = 0.002
const POOL: int = 22
## Landings with more force than this get a heavy thud as well.
const HARD: float = 11.0

## Set from the settings screen, 0 to 1.
var music_volume: float = 0.7
var effects_volume: float = 0.8
var music: MusicPlayer
var resting: bool = false
## Browsers only allow sound after the first touch.
var awake: bool = true
## Whose voice we hear.
var who: String = "mira"
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _loops: Dictionary = {}
var _levels: Dictionary = {}
var _last: Dictionary = {}
var _row: int = 0
var _row_time: float = 0.0
var _master: int = 0
var _sand: SandMix = SandMix.new()
var _second: Dictionary = {}
var _to_start: Array[AudioStreamPlayer] = []
var _left: Dictionary = {}
var _tick_wait: float = 1.0
var _bell_wait: float = 7.0
var _last_slope: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	awake = not OS.has_feature("web")
	for type: int in EVENTS:
		_load(EVENTS[type][0], EVENTS[type][1])
	for name: String in OTHERS:
		_load(name, OTHERS[name])
	for person: String in PEOPLE:
		for word: String in SAYS:
			_load(person + "_" + word, SAYS[word])
	for i: int in POOL:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		_pool.append(p)
		add_child(p)
	for name: String in LOOPS + DRONES:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		var stream: AudioStreamOggVorbis = load(FOLDER + name + ".ogg")
		stream.loop = true
		p.stream = stream
		_loops[name] = p
		_levels[name] = 0.0
		_to_start.append(p)
		add_child(p)
		if NEVER_AGAIN.has(name):
			var other: AudioStreamPlayer = AudioStreamPlayer.new()
			other.stream = stream
			_second[name] = other
			_left[name] = _rng.randf_range(3.0, 7.0)
			_to_start.append(other)
			add_child(other)
	music = MusicPlayer.new()
	add_child(music)


## Lets go of everything that is still sounding when the game closes.
func _exit_tree() -> void:
	for p: Node in get_children() + music.get_children():
		if p is AudioStreamPlayer:
			(p as AudioStreamPlayer).stop()
			(p as AudioStreamPlayer).stream = null


func _load(name: String, count: int) -> void:
	if _streams.has(name):
		return
	var list: Array[AudioStream] = []
	for i: int in count:
		# Packed, not .ogg: those need ten times as long to start.
		list.append(load(FOLDER + (name if count == 1 else "%s_%d" % [name, i]) + ".res"))
	_streams[name] = list


## A curve that follows how loud things feel.
static func gain(setting: float) -> float:
	return setting * setting


func play(name: String, db: float, vary: float = 0.0, index: int = -1) -> void:
	if effects_volume <= 0.0 or resting or not awake:
		return
	var list: Array[AudioStream] = _streams[name]
	var i: int = index
	if i < 0:
		# Never the same variation twice in a row.
		i = _rng.randi_range(0, list.size() - 1)
		if list.size() > 1 and i == int(_last.get(name, -1)):
			i = (i + 1) % list.size()
		_last[name] = i
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = list[i]
	p.volume_db = db + linear_to_db(gain(effects_volume))
	p.pitch_scale = 1.0 + _rng.randf_range(-vary, vary)
	p.play()


## Something happened to her in a fall.
func cue(what: String) -> void:
	var entry: Array = CUES[what]
	var name: String = entry[0]
	if name.begins_with(":"):
		say(name.substr(1), entry[1])
	else:
		play(name, entry[1], entry[2])


func say(word: String, db: float) -> void:
	play(who + "_" + word, db, 0.04)


## An animal or a person beside the track saw her.
func noticed(what: String, _at: Vector2) -> void:
	if NOTICED.has(what):
		play(NOTICED[what][0], NOTICED[what][1], NOTICED[what][2])


## Everything the simulation reported in this frame.
func react(events: SimEvents, fell: bool) -> void:
	for i: int in events.count:
		var type: int = events.types[i]
		var entry: Array = EVENTS[type]
		var db: float = entry[2]
		var index: int = -1
		match type:
			SimEvents.Type.FLOWER:
				# Marigolds in a row climb the scale.
				_row = _row + 1 if _row_time > 0.0 else 0
				_row_time = 0.9
				index = _row if _row < 10 else 7 + _row % 3
			SimEvents.Type.JUMP, SimEvents.Type.AIR_JUMP:
				if _rng.randf() < 0.45:
					say("hup", -13.0)
			SimEvents.Type.NEAR_MISS, SimEvents.Type.LAND_SLOPPY, SimEvents.Type.RECOVER:
				say("whoa", -9.0)
			SimEvents.Type.LAND:
				db += clampf((events.values[i] - 9.0) * 0.6, -9.0, 2.0)
				if events.values[i] > HARD:
					play("thud", -9.0, 0.05)
					say("oof", -15.0)
			SimEvents.Type.LAND_PERFECT:
				play("clean", -9.0, 0.03)
			SimEvents.Type.CUT, SimEvents.Type.DUEL_CUT:
				say("laugh", -11.0)
				play("kaipoche", -5.0, 0.03)
				if type == SimEvents.Type.CUT and events.values[i] > 1.5:
					play("cheer", -6.0, 0.04)
			SimEvents.Type.MOMENT_DONE, SimEvents.Type.PLACE:
				play("cheer", -9.0, 0.03)
			SimEvents.Type.CAMEL:
				# Every back in a row rings the next note of the tune.
				index = (int(events.values[i]) - 1) % MomentSim.TUNE
			SimEvents.Type.CALL:
				index = int(events.values[i])
			SimEvents.Type.HUNT:
				play("call", -10.0, 0.04, Element.Mood.HUNTER)
			SimEvents.Type.DUEL_STRIKE:
				play("call", -8.0, 0.05, _master)
			SimEvents.Type.CHASE_OFF:
				if fell:
					continue
			SimEvents.Type.CRASH:
				# Running on air, a scarf held tight and a storm bring their own sounds.
				if int(events.values[i]) in [RiderSim.Fall.RAVINE, RiderSim.Fall.CAUGHT, RiderSim.Fall.STORM]:
					continue
		if type in [SimEvents.Type.LAND, SimEvents.Type.LAND_CLEAN, SimEvents.Type.LAND_PERFECT, SimEvents.Type.LAND_SLOPPY]:
			_sand.press(events.values[i])
			play("spray", -13.0 + clampf(events.values[i] * 0.4, 0.0, 6.0), 0.12)
		play(entry[0], db, entry[3], index)


## Loops follow what she is doing. Called once per frame.
func update(dt: float, run: RunSim, riding: bool, soft: bool) -> void:
	_row_time = maxf(_row_time - dt, 0.0)
	_master = run.duel.variant
	if resting or not awake:
		return
	start_next()
	var rider: RiderSim = run.rider
	var speed: float = clampf(rider.speed / 34.0, 0.0, 1.0) if riding else 0.0
	var high: float = clampf((run.terrain.y_at(rider.x) - rider.y) / 14.0, 0.0, 1.0)
	var on_sand: bool = rider.state == RiderSim.State.GROUND and not rider.on_water
	var night: float = 1.0 if run.ambience.is_night() else 0.0
	var quiet: float = 0.35 if soft else 1.0
	var a: Ambience = run.ambience
	_loop(dt, "wind", (0.10 + 0.34 * speed * speed + 0.30 * high + 0.18 * a.wind) * quiet, 0.90 + 0.16 * speed + 0.08 * high, 2.0)
	var roar: float = clampf(1.15 - (rider.x - run.moment.front) / 26.0, 0.25, 1.0) if run.moment.kind == MomentSim.STORM else 0.0
	_loop(dt, "storm", maxf(a.storm * 0.62, roar) * quiet, 0.95 + 0.15 * speed, 1.0)
	_loop(dt, "rain", a.rain * 0.60 * quiet, 1.0, 1.0)
	var slope: float = run.terrain.slope_at(rider.x)
	var bend: float = absf(run.terrain.slope_at(rider.x + 0.8) - run.terrain.slope_at(rider.x - 0.8))
	slide(dt, rider.speed if on_sand and riding else 0.0, slope, bend * 3.0, quiet)
	_around(dt, run, riding, slope, night, quiet)
	_loop(dt, "rope", 0.62 * quiet if rider.state == RiderSim.State.ROPE and rider.ride.kind == Element.Kind.ROPE else 0.0, 0.93 + 0.14 * speed, 7.0)
	_loop(dt, "stone", 0.66 * quiet if rider.state == RiderSim.State.WALL or (rider.state == RiderSim.State.ROPE and rider.ride.kind == Element.Kind.ROOF) else 0.0, 0.93 + 0.14 * speed, 7.0)
	_loop(dt, "water", 0.66 * quiet if rider.state == RiderSim.State.GROUND and rider.on_water else 0.0, 0.95 + 0.12 * speed, 7.0)
	var near: float = clampf(1.0 - (rider.x - run.chaser.x) / 34.0, 0.0, 1.0) if run.chaser.state == ChaserSim.State.CHASE else 0.0
	_loop(dt, "gallop", 0.75 * near * quiet, 1.0 + 0.012 * run.chaser.speed, 3.0)
	music.drummer = riding and rider.ability == RiderSim.Ability.BEAT
	music.update(dt, run, riding, night, gain(music_volume) * (0.45 if soft else 1.0))
	var drone: float = gain(music_volume) * (0.45 if soft else 1.0) * 0.80 * (1.0 - 0.8 * music.hush)
	_loop(dt, "drone_day", drone * (1.0 - night), 1.0, 0.25 + 2.5 * music.hush, false)
	_loop(dt, "drone_night", drone * night, 1.0, 0.25, false)


## The five layers of the board on sand, and small things that happen in them.
func slide(dt: float, speed: float, slope: float, turn: float, quiet: float) -> void:
	_sand.update(dt, speed, slope, turn)
	for i: int in SandMix.NAMES.size():
		_loop(dt, SandMix.NAMES[i], _sand.level[i] * 0.72 * quiet, _sand.pitch[i], 5.0)
	if speed < 2.0:
		return
	_tick_wait -= dt * (0.4 + speed * 0.05)
	if _tick_wait < 0.0:
		# A pebble under the board, or a little sand that slides after her.
		_tick_wait = _rng.randf_range(0.25, 2.6)
		if _rng.randf() < 0.6:
			play("tick", _rng.randf_range(-27.0, -17.0), 0.25)
		else:
			play("spray", _rng.randf_range(-29.0, -20.0), 0.2)


## What can be heard from the place itself.
func _around(dt: float, run: RunSim, riding: bool, slope: float, night: float, quiet: float) -> void:
	var x: float = run.rider.x
	var town: float = run.terrain.region_weight(x, 1)
	if run.moment.kind == MomentSim.FESTIVAL and run.moment.is_active():
		town = 1.0
	var calm: float = 1.0 - clampf(run.ambience.storm + run.ambience.rain * 0.7, 0.0, 1.0)
	_loop(dt, "murmur", 0.34 * town * (1.0 - 0.5 * night) * quiet, 1.0, 0.4)
	_loop(dt, "crickets", 0.42 * night * calm * (1.0 - 0.4 * town) * quiet, 1.0, 0.4)
	# Wind sings over a crest just as she goes across it.
	var over: float = clampf((slope - _last_slope) / maxf(dt, 0.001) * 0.5, 0.0, 1.0) if riding else 0.0
	_last_slope = slope
	_loop(dt, "crest", over * 0.5 * quiet, 0.95 + 0.15 * over, 1.8)
	_bell_wait -= dt
	if _bell_wait < 0.0:
		_bell_wait = _rng.randf_range(16.0, 38.0)
		if town > 0.5 or run.terrain.region_weight(x, 2) > 0.5:
			play("temple", -15.0, 0.0)


## Every loop is started once and then only paused and continued. Looking for a
## place inside an .ogg file takes up to 18 ms, far too long during a ride.
## One per frame, behind the loading screen or, in a browser, on the title.
func start_next() -> void:
	if _to_start.is_empty() or not awake:
		return
	var p: AudioStreamPlayer = _to_start.pop_back()
	p.volume_db = -80.0
	p.play(_rng.randf_range(0.0, p.stream.get_length() - 0.1))
	p.stream_paused = true


func _hold(p: AudioStreamPlayer, on: bool) -> void:
	if p.stream_paused != on:
		p.stream_paused = on


## Moves the volume smoothly and holds loops nobody can hear.
func _loop(dt: float, name: String, wanted: float, pitch: float, quickness: float, is_effect: bool = true) -> void:
	var before: float = _levels[name]
	if before == 0.0 and wanted <= 0.0:
		return
	var now: float = move_toward(before, wanted, dt * quickness)
	_levels[name] = now
	var p: AudioStreamPlayer = _loops[name]
	var heard: float = now * (gain(effects_volume) if is_effect else 1.0)
	var next: AudioStreamPlayer = _second.get(name)
	if heard < QUIET or not _to_start.is_empty():
		_hold(p, true)
		if next != null:
			_hold(next, true)
		return
	_hold(p, false)
	p.pitch_scale = pitch
	if next == null:
		p.volume_db = linear_to_db(heard)
		return
	var left: float = float(_left[name]) - dt
	if left < FADE:
		# The other one goes on where it stopped at its last turn. The turns are
		# of random length, so the two never meet in the same way again.
		_hold(next, false)
		next.pitch_scale = pitch
		next.volume_db = linear_to_db(maxf(heard * sqrt(1.0 - clampf(left / FADE, 0.0, 1.0)), 0.00001))
	p.volume_db = linear_to_db(maxf(heard * sqrt(clampf(left / FADE, 0.0, 1.0)), 0.00001))
	if left <= 0.0:
		_hold(p, true)
		_loops[name] = next
		_second[name] = p
		left = _rng.randf_range(3.5, 9.0)
	_left[name] = left


## The app went to the background, or came back.
func rest(on: bool) -> void:
	resting = on
	for p: AudioStreamPlayer in _pool:
		p.stream_paused = on
	if on:
		# The next frame of the game continues the loops that are needed.
		for name: String in _loops:
			(_loops[name] as AudioStreamPlayer).stream_paused = true
		for name: String in _second:
			(_second[name] as AudioStreamPlayer).stream_paused = true
	music.rest(on)


func wake() -> void:
	awake = true
