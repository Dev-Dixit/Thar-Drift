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
const OTHERS: Dictionary = {"tap": 3, "goal": 1, "thunder": 1, "kaipoche": 3, "thud": 3, "cheer": 1}
const LOOPS: PackedStringArray = ["wind", "storm", "sand", "rope", "stone", "water", "rain", "gallop"]
const DRONES: PackedStringArray = ["drone_day", "drone_night"]
const QUIET: float = 0.002
const POOL: int = 18
## Landings with more force than this get a heavy thud as well.
const HARD: float = 11.0

## Set from the settings screen, 0 to 1.
var music_volume: float = 0.7
var effects_volume: float = 0.8
var music: MusicPlayer
var resting: bool = false
## Browsers only allow sound after the first touch.
var awake: bool = true
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _loops: Dictionary = {}
var _levels: Dictionary = {}
var _last: Dictionary = {}
var _row: int = 0
var _row_time: float = 0.0
var _master: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	awake = not OS.has_feature("web")
	for type: int in EVENTS:
		_load(EVENTS[type][0], EVENTS[type][1])
	for name: String in OTHERS:
		_load(name, OTHERS[name])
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
		add_child(p)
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
		list.append(load(FOLDER + (name if count == 1 else "%s_%d" % [name, i]) + ".wav"))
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
			SimEvents.Type.LAND:
				db += clampf((events.values[i] - 9.0) * 0.6, -9.0, 2.0)
				if events.values[i] > HARD:
					play("thud", -9.0, 0.05)
			SimEvents.Type.LAND_PERFECT:
				play("clean", -9.0, 0.03)
			SimEvents.Type.CUT, SimEvents.Type.DUEL_CUT:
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
		play(entry[0], db, entry[3], index)


## Loops follow what she is doing. Called once per frame.
func update(dt: float, run: RunSim, riding: bool, soft: bool) -> void:
	_row_time = maxf(_row_time - dt, 0.0)
	_master = run.duel.variant
	if resting or not awake:
		return
	var rider: RiderSim = run.rider
	var speed: float = clampf(rider.speed / 34.0, 0.0, 1.0) if riding else 0.0
	var high: float = clampf((run.terrain.y_at(rider.x) - rider.y) / 14.0, 0.0, 1.0)
	var on_sand: bool = rider.state == RiderSim.State.GROUND and not rider.on_water
	var night: float = 1.0 if run.ambience.is_night() else 0.0
	var quiet: float = 0.35 if soft else 1.0
	var a: Ambience = run.ambience
	_loop(dt, "wind", (0.16 + 0.50 * speed * speed + 0.30 * high + 0.18 * a.wind) * quiet, 0.82 + 0.34 * speed + 0.12 * high, 2.0)
	var roar: float = clampf(1.15 - (rider.x - run.moment.front) / 26.0, 0.25, 1.0) if run.moment.kind == MomentSim.STORM else 0.0
	_loop(dt, "storm", maxf(a.storm * 0.62, roar) * quiet, 0.95 + 0.15 * speed, 1.0)
	_loop(dt, "rain", a.rain * 0.60 * quiet, 1.0, 1.0)
	_loop(dt, "sand", (0.10 + 0.60 * speed) * quiet if on_sand and speed > 0.02 else 0.0, 0.74 + 0.52 * speed, 7.0)
	_loop(dt, "rope", 0.62 * quiet if rider.state == RiderSim.State.ROPE and rider.ride.kind == Element.Kind.ROPE else 0.0, 0.80 + 0.45 * speed, 7.0)
	_loop(dt, "stone", 0.66 * quiet if rider.state == RiderSim.State.WALL or (rider.state == RiderSim.State.ROPE and rider.ride.kind == Element.Kind.ROOF) else 0.0, 0.80 + 0.40 * speed, 7.0)
	_loop(dt, "water", 0.66 * quiet if rider.state == RiderSim.State.GROUND and rider.on_water else 0.0, 0.84 + 0.36 * speed, 7.0)
	var near: float = clampf(1.0 - (rider.x - run.chaser.x) / 34.0, 0.0, 1.0) if run.chaser.state == ChaserSim.State.CHASE else 0.0
	_loop(dt, "gallop", 0.75 * near * quiet, 1.0 + 0.012 * run.chaser.speed, 3.0)
	music.drummer = riding and rider.ability == RiderSim.Ability.BEAT
	music.update(dt, run, riding, night, gain(music_volume) * (0.45 if soft else 1.0))
	var drone: float = gain(music_volume) * (0.45 if soft else 1.0) * 0.80 * (1.0 - 0.8 * music.hush)
	_loop(dt, "drone_day", drone * (1.0 - night), 1.0, 0.25 + 2.5 * music.hush, false)
	_loop(dt, "drone_night", drone * night, 1.0, 0.25, false)


## Moves the volume smoothly and stops loops nobody can hear.
func _loop(dt: float, name: String, wanted: float, pitch: float, quickness: float, is_effect: bool = true) -> void:
	var p: AudioStreamPlayer = _loops[name]
	var now: float = move_toward(float(_levels[name]), wanted, dt * quickness)
	_levels[name] = now
	var heard: float = now * (gain(effects_volume) if is_effect else 1.0)
	if heard < QUIET:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(heard)
	p.pitch_scale = pitch
	if not p.playing:
		p.play(_rng.randf_range(0.0, 1.5) if is_effect else 0.0)


## The app went to the background, or came back.
func rest(on: bool) -> void:
	resting = on
	for p: AudioStreamPlayer in _pool:
		p.stream_paused = on
	for name: String in _loops:
		(_loops[name] as AudioStreamPlayer).stream_paused = on
	music.rest(on)


func wake() -> void:
	awake = true
