class_name MusicPlayer
extends Node
## Places single recorded notes in time by a few simple rules, so the music
## never repeats exactly. Bars have 16 steps. A small tune is made up, comes
## back changed, and ends on a home note. Layers join with speed and combos.

const FOLDER: String = "res://audio/files/"
const STEPS: int = 16
## Where notes may fall inside a bar, from sparse to lively.
const RHYTHMS: Array = [[0, 8], [0, 6, 8], [0, 6, 12], [0, 4, 6, 10], [0, 3, 6, 8, 12], [0, 3, 6, 8, 11, 14], [0, 2, 4, 6, 8, 11, 12, 14]]
## Bass notes for four bars: D E F# A B are 0 to 4.
const ROOTS: Array = [[0, 0, 4, 3], [0, 2, 4, 3], [0, 4, 2, 3], [0, 3, 4, 0]]
const HOMES: PackedInt32Array = [3, 5, 8, 10]
const POOL: int = 12

var energy: float = 0.0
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
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	for entry: Array in [["pluck", 13, "ogg"], ["low", 5, "ogg"], ["flute", 8, "ogg"], ["phrase", 2, "ogg"], ["drum_low", 3, "wav"], ["drum_high", 3, "wav"]]:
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
	if volume != _volume:
		for p: AudioStreamPlayer in _pool:
			if p.playing:
				p.volume_db += linear_to_db(maxf(volume, 0.0001)) - linear_to_db(maxf(_volume, 0.0001))
		_volume = volume
	_clock -= dt
	if _clock > 0.0:
		return
	# A step takes 0.30 s when calm and 0.25 s at full energy, slightly swung.
	var length: float = lerpf(0.30, 0.25, energy)
	_step = (_step + 1) % STEPS
	_clock = maxf(_clock + length * (1.08 if _step % 2 == 0 else 0.92), 0.02)
	if _step == 0:
		_new_bar(night)
	_play_step(night)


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
	if _flute_rest <= 0 and _rng.randf() < chance:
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
	var drive: float = clampf((energy - 0.50) / 0.35, 0.0, 1.0)
	if drive > 0.0:
		var db: float = lerpf(-28.0, -14.0, drive)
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
