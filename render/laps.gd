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
	var rate: float = DisplayServer.screen_get_refresh_rate()
	_screen_ms = 1000.0 / (rate if rate > 20.0 else 60.0)


## Called first thing in a frame, so ms still holds the frame before. Whatever
## the scripts did not need went into drawing or into waiting for the screen.
static func frame(counts: bool) -> void:
	var now: int = Time.get_ticks_usec()
	var took: float = float(now - _last_frame) * 0.001
	var known: bool = _last_frame > 0 and counts
	_last_frame = now if counts else 0
	if not known:
		return
	frames += 1
	if took > _screen_ms * LATE:
		late += 1
	if took <= longest:
		return
	longest = took
	var most: int = 0
	var all: float = 0.0
	for k: int in PARTS:
		all += ms[k]
		if ms[k] > ms[most]:
			most = k
	slowest = "drawing" if took - all > ms[most] else NAMES[most]
	slowest_ms = maxf(took - all, ms[most])


static func words() -> String:
	return "Late: %d of %d frames\nLongest %.0f ms: %s %.0f ms" % [late, frames, longest, slowest, slowest_ms]
