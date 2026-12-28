class_name MusicPlayer
extends Node
## Places single recorded notes in time by a few simple rules, so the music
## never repeats exactly. Bars have 16 steps. A small tune is made up, comes
## back changed, and ends on a home note. Layers join with speed and combos,
## drums enter in a chase, every big moment has its own written theme, and in
## slow motion everything drops to one note.

const FOLDER: String = "res://audio/files/"
const STEPS: int = 16
## Where notes may fall inside a bar, from sparse to lively.
const RHYTHMS: Array = [[0, 8], [0, 6, 8], [0, 6, 12], [0, 4, 6, 10], [0, 3, 6, 8, 12], [0, 3, 6, 8, 11, 14], [0, 2, 4, 6, 8, 11, 12, 14]]
## Bass notes for four bars: D E F# A B are 0 to 4.
const ROOTS: Array = [[0, 0, 4, 3], [0, 2, 4, 3], [0, 4, 2, 3], [0, 3, 4, 0]]
const HOMES: PackedInt32Array = [3, 5, 8, 10]
const POOL: int = 14
## One theme for each big moment, two bars long. Notes are steps on the scale
## from 0 to c, a dot is a rest; an x is a drum.
const THEMES: Array = [
	# Rooftops: light feet, always on the move.
	{"step": 0.205, "lead": "pluck", "tune": "5.78.a.87.5.3.5.8.a7.853.57.8a..", "flute": "................................", "low": "x.....x...x.....", "high": "....x..x....x.x.", "bass": [0, 3]},
	# Storm: two dark notes that never let go.
	{"step": 0.200, "lead": "pluck", "tune": "0.0.3.0.0.2.0.0.0.0.3.0.5.3.2.0.", "flute": "0...............2...............", "low": "x.xx..x.x.xx..x.", "high": "......x.......xx", "bass": [0, 0]},
	# Festival: a reed pipe and a big drum.
	{"step": 0.215, "lead": "reed", "tune": "3.45..5.7.54..3.2.34..4.5.32..0.", "flute": "................................", "low": "x..x..x.x..x..x.", "high": "..x..x..x.x..xx.", "bass": [0, 4]},
	# Caravan: a slow walk that leaves room for the bells she plays.
	{"step": 0.250, "lead": "low", "tune": "0...3...0...4...0...3...2...3...", "flute": "................................", "low": "x.......x.......", "high": "....x..x....x...", "bass": [0, 3]},
	# Bridge: a rising run that starts over and over.
	{"step": 0.190, "lead": "pluck", "tune": "0.2.3.5.0.2.3.7.0.2.3.5.8.7.5.3.", "flute": "................................", "low": "x...x...x...x.x.", "high": "..x...x...x...xx", "bass": [0, 4]},
	# Stepwell: long steps down, with a flute that echoes.
	{"step": 0.260, "lead": "pluck", "tune": "c...a...8...7...5...3...2...0...", "flute": "....7...............3...........", "low": "x...............", "high": "................", "bass": [0, 3]},
]

var energy: float = 0.0
## Kabir hears, and plays, one strong beat in every four steps.
var drummer: bool = false
var beat_age: float = 0.0
var beat_length: float = 1.1
## Set by the game while time runs slowly.
var slowed: bool = false
## 0 to 1, how far everything has dropped for slow motion.
var hush: float = 0.0
var theme: int = -1
var notes_played: int = 0
var layers_heard: int = 0
var _streams: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _next: int = 0
var _clock: float = 0.0
var _step: int = -1
var _bar: int = -1
var _tune: Array[Vector2i] = []
var _tune_age: int = 0
var _roots: Array = ROOTS[0]
var _flute_rest: int = 2
var _volume: float = 0.0
var _chased: float = 0.0
var _was_slow: bool = false
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	for entry: Array in [["pluck", 13, "ogg"], ["low", 5, "ogg"], ["flute", 8, "ogg"], ["phrase", 2, "ogg"], ["reed", 8, "ogg"], ["drum_low", 3, "ogg"], ["drum_high", 3, "wav"]]:
		var list: Array[AudioStream] = []
		for i: int in int(entry[1]):
			list.append(load("%s%s_%d.%s" % [FOLDER, entry[0], i, entry[2]]))
		_streams[entry[0]] = list
	for i: int in POOL:
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		_pool.append(p)
		add_child(p)


func rest(on: bool) -> void:
	for p: AudioStreamPlayer in _pool:
		p.stream_paused = on


func update(dt: float, run: RunSim, riding: bool, night: float, volume: float) -> void:
	var wanted: float = 0.10
	if riding:
		wanted = 0.16 + 0.44 * smoothstep(12.0, 32.0, run.rider.speed) + 0.40 * minf(float(run.tricks.ribbons) / 6.0, 1.0)
	wanted *= 1.0 - 0.45 * night
	energy = move_toward(energy, wanted, dt * (0.22 if wanted > energy else 0.07))
	if slowed and not _was_slow and riding:
		# One low note stands alone while time holds its breath.
		_fade_pool(0.05)
		_play("low", 0, -5.0)
	_was_slow = slowed
	hush = move_toward(hush, 1.0 if slowed else 0.0, dt * (12.0 if slowed else 3.0))
	if volume != _volume:
		_fade_pool(maxf(volume, 0.0001) / maxf(_volume, 0.0001))
		_volume = volume
	if slowed and riding:
		return
	var chased: bool = riding and (run.chaser.state == ChaserSim.State.CHASE or run.duel.is_active())
	_chased = move_toward(_chased, 1.0 if chased else 0.0, dt * (3.0 if chased else 0.6))
	_choose_theme(run.moment.kind if riding else -1)
	_clock -= dt
	beat_age += dt
	if _clock > 0.0:
		return
	# A step takes 0.30 s when calm and 0.25 s at full energy, slightly swung.
	var length: float = lerpf(lerpf(0.30, 0.25, energy), 0.215, _chased)
	if theme >= 0:
		length = THEMES[theme]["step"]
	_step = (_step + 1) % STEPS
	_clock = maxf(_clock + length * (1.08 if _step % 2 == 0 else 0.92), 0.02)
	if _step % 4 == 0:
		beat_age = 0.0
		beat_length = length * 4.0
		if drummer:
			_play("drum_low", 0, -7.0)
	if theme >= 0:
		_play_theme()
		return
	if _step == 0:
		_new_bar(night)
	_play_step(night)


## A big moment begins at once with its own theme, and ends on a home chord.
func _choose_theme(wanted: int) -> void:
	if wanted == theme:
		return
	theme = wanted
	_step = -1
	_clock = 0.0
	_bar = -1
	_fade_pool(0.25)
	if theme < 0:
		for i: int in 3:
			_play("pluck", HOMES[i], -9.0)
		_play("low", 0, -9.0)
		_tune.clear()
		_clock = 1.2


func _play_theme() -> void:
	if _step == 0:
		_bar += 1
	var part: Dictionary = THEMES[theme]
	var at: int = _step + 16 * (_bar % 2)
	var note: int = String(part["tune"]).unicode_at(at)
	if note != 46:
		var lead: String = part["lead"]
		_play(lead, _digit(note), (-15.0 if lead == "reed" else -10.0) + (0.0 if _step % 4 == 0 else -2.0))
		layers_heard |= 2
	note = String(part["flute"]).unicode_at(at)
	if note != 46:
		_play("flute", _digit(note), -13.0)
		layers_heard |= 4
	if _step == 0:
		_play("low", part["bass"][_bar % 2], -10.0)
		layers_heard |= 1
	if String(part["low"]).unicode_at(_step) != 46:
		_play("drum_low", _rng.randi_range(0, 2), -9.0 if _step == 0 else -12.0)
		layers_heard |= 8
	if String(part["high"]).unicode_at(_step) != 46:
		_play("drum_high", _rng.randi_range(0, 2), -14.0)


## "0" to "9", then "a" to "c".
static func _digit(code: int) -> int:
	return code - 48 if code < 58 else code - 87


func _fade_pool(by: float) -> void:
	for p: AudioStreamPlayer in _pool:
		if p.playing:
			p.volume_db += linear_to_db(by)


func _new_bar(night: float) -> void:
	_bar += 1
	if _bar % 4 == 0:
		_roots = ROOTS[_rng.randi_range(0, ROOTS.size() - 1)]
	var liveliness: int = clampi(int(energy * 6.0 + _rng.randf_range(-0.6, 0.9)), 0, RHYTHMS.size() - 1)
	if _tune.is_empty() or _tune_age >= 3 or _rng.randf() < 0.35:
		_make_tune(liveliness, night)
		_tune_age = 0
	else:
		# The same tune once more, moved a little and with a new ending.
		_tune_age += 1
		var move: int = [0, 0, 1, -1, 2][_rng.randi_range(0, 4)]
		for i: int in _tune.size():
			_tune[i].y = clampi(_tune[i].y + move, 0, 12)
		_tune[-1].y = _nearest_home(_tune[-1].y)
	_flute_rest -= 1
	var chance: float = clampf((energy - 0.22) * 1.5, 0.0, 0.75) * (1.0 - 0.55 * night)
	# Chance decides when the flute joins, but it never stays away for long.
	if _flute_rest <= 0 and (_rng.randf() < chance or (chance > 0.0 and _flute_rest <= -5)):
		if _rng.randf() < 0.3 and night == 0.0:
			_play("phrase", _rng.randi_range(0, 1), -13.0)
			_flute_rest = 3
		else:
			_play("flute", [0, 2, 3, 4, 5, 7][_rng.randi_range(0, 5)], -14.0)
			_flute_rest = _rng.randi_range(1, 3)
		layers_heard |= 4


## A walk along the scale, mostly in small steps, that ends at home.
func _make_tune(liveliness: int, night: float) -> void:
	_tune.clear()
	var at: int = _rng.randi_range(4, 8) - int(night * 3.0)
	for when: int in RHYTHMS[liveliness]:
		_tune.append(Vector2i(when, clampi(at, 0, 12)))
		at += [-2, -1, -1, 1, 1, 2, 3][_rng.randi_range(0, 6)]
		if at > 11:
			at -= 3
		elif at < 1:
			at += 3
	_tune[-1].y = _nearest_home(_tune[-1].y)


static func _nearest_home(at: int) -> int:
	var best: int = HOMES[0]
	for home: int in HOMES:
		if absi(home - at) < absi(best - at):
			best = home
	return best


func _play_step(night: float) -> void:
	var root: int = _roots[_bar % 4]
	if _step == 0 or (_step == 8 and energy > 0.30 and _rng.randf() < 0.7):
		_play("low", root if _step == 0 else (root + 3) % 5, -12.0 if _step == 0 else -16.0)
		layers_heard |= 1
	for note: Vector2i in _tune:
		if note.x == _step and _rng.randf() > 0.35 * night:
			var accent: float = 0.0 if _step % 8 == 0 else -2.5
			_play("pluck", note.y, -13.0 + accent + _rng.randf_range(-1.5, 1.0))
			layers_heard |= 2
	var drive: float = maxf(clampf((energy - 0.50) / 0.35, 0.0, 1.0), _chased)
	if drive > 0.0:
		var db: float = lerpf(-28.0, -14.0, drive) + 4.0 * _chased
		if _step == 0 or _step == 6 or (_step == 10 and drive > 0.5):
			_play("drum_low", _rng.randi_range(0, 2), db)
			layers_heard |= 8
		elif _step == 4 or _step == 12 or (_step == 14 and drive > 0.6) or (_step == 3 and drive > 0.8):
			_play("drum_high", _rng.randi_range(0, 2), db - (1.0 if _step % 4 == 0 else 6.0))


func _play(name: String, index: int, db: float) -> void:
	notes_played += 1
	if _volume <= 0.0001:
		return
	var p: AudioStreamPlayer = _pool[_next]
	_next = (_next + 1) % POOL
	p.stream = (_streams[name] as Array[AudioStream])[index]
	p.volume_db = db + linear_to_db(_volume)
	p.play()
