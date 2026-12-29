class_name Laps
extends RefCounted
## A stopwatch over one frame: every part of the game says when it is done.
## The tuning panel and tests/benchmark.gd read it. It allocates nothing.

enum Part { SIM, CAMERA, COLOURS, EVENTS, GROUND, THINGS, ROADSIDE, LIFE, CHASE, RIVALS, FRONT, MOMENTS, RIDER, KITE, SHADOWS, SPRAY, WEATHER, NUMBERS, SOUND, SCREENS }

const NAMES: PackedStringArray = ["ride", "camera", "colours", "events", "ground", "things", "roadside", "animals", "chase", "rivals", "foreground", "moments", "rider", "kite", "shadows", "spray", "weather", "numbers", "sound", "screens"]
const PARTS: int = 20
## A frame this much longer than the screen needs counts as late.
const LATE: float = 1.5

static var ms: PackedFloat32Array = _zeros()
static var _mark: int = 0

## What the phone really did since the ride began.
static var frames: int = 0
static var late: int = 0
static var longest: float = 0.0
static var slowest: String = ""
static var slowest_ms: float = 0.0
## A frame has three parts: our scripts, the engine that turns them into orders
## for the graphics chip, and waiting until that chip and the screen are ready.
## On Android the picture is handed over only after the engine is done, so the
## split is right there. On a desktop part of the waiting counts as engine.
enum Share { SCRIPTS, ENGINE, WAITING }
const SHARES: PackedStringArray = ["scripts", "engine", "waiting"]
static var shares: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
## The same of the longest frame, and what the late frames had too much of.
static var longest_shares: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
static var late_from: PackedInt32Array = PackedInt32Array([0, 0, 0])
static var _usual: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
static var _scripts_end: int = 0
static var _drawn: int = 0
static var _last_frame: int = 0
static var _screen_ms: float = 1000.0 / 60.0


static func _zeros() -> PackedFloat32Array:
	var all: PackedFloat32Array = PackedFloat32Array()
	all.resize(PARTS)
	return all


static func start() -> void:
	ms.fill(0.0)
	_mark = Time.get_ticks_usec()


static func lap(part: Part) -> void:
	var now: int = Time.get_ticks_usec()
	ms[part] += float(now - _mark) * 0.001
	_mark = now


## A new ride counts from zero.
static func forget() -> void:
	frames = 0
	late = 0
	longest = 0.0
	slowest = ""
	slowest_ms = 0.0
	_last_frame = 0
	late_from.fill(0)
	longest_shares.fill(0.0)
	_usual.fill(0.0)
	var rate: float = DisplayServer.screen_get_refresh_rate()
	_screen_ms = 1000.0 / (rate if rate > 20.0 else 60.0)


## The scripts of this frame are done, the engine takes over.
static func scripts_done() -> void:
	_scripts_end = Time.get_ticks_usec()


## The engine has given all its orders for this picture.
static func drawn() -> void:
	_drawn = Time.get_ticks_usec()


## Called first thing in a frame, so everything still describes the one before.
static func frame(counts: bool) -> void:
	var now: int = Time.get_ticks_usec()
	var began: int = _last_frame
	_last_frame = now if counts else 0
	if began == 0 or not counts:
		return
	count(began, _scripts_end, _drawn, now)


## One frame, from the four times it was seen at.
static func count(began: int, scripts_end: int, drawn_at: int, now: int) -> void:
	var took: float = float(now - began) * 0.001
	# Without a picture, as in a hidden window, all the rest was waiting.
	var engine_end: int = maxi(drawn_at, scripts_end)
	shares[Share.SCRIPTS] = float(scripts_end - began) * 0.001
	shares[Share.ENGINE] = float(engine_end - scripts_end) * 0.001
	shares[Share.WAITING] = float(now - engine_end) * 0.001
	frames += 1
	if took > _screen_ms * LATE:
		late += 1
		var most: int = 0
		for k: int in 3:
			if shares[k] - _usual[k] > shares[most] - _usual[most]:
				most = k
		# When every frame is late nothing is unusual: then the largest part counts.
		if shares[most] - _usual[most] < (took - _screen_ms) * 0.3:
			for k: int in 3:
				if shares[k] > shares[most]:
					most = k
		late_from[most] += 1
	for k: int in 3:
		_usual[k] = shares[k] if frames == 1 else lerpf(_usual[k], shares[k], 0.05 if took <= _screen_ms * LATE else 0.01)
	if took <= longest:
		return
	longest = took
	var part: int = 0
	for k: int in 3:
		longest_shares[k] = shares[k]
	for k: int in PARTS:
		if ms[k] > ms[part]:
			part = k
	slowest = NAMES[part]
	slowest_ms = ms[part]


static func words() -> String:
	return "Usual frame: scripts %.1f, engine %.1f, waiting %.1f ms\nLate: %d of %d.  Cause: scripts %d, engine %d, waiting %d\nLongest %.0f ms: scripts %.1f, engine %.1f, waiting %.1f\nSlowest script in it: %s %.1f ms" % [
		_usual[0], _usual[1], _usual[2], late, frames, late_from[0], late_from[1], late_from[2],
		longest, longest_shares[0], longest_shares[1], longest_shares[2], slowest if slowest != "" else "-", slowest_ms]
