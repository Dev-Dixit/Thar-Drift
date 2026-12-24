class_name Ambience
extends RefCounted
## Time of day and weather. Both change slowly and never jump.

enum Weather { CLEAR, WIND, STORM, RAIN }

const DAY_SECONDS: float = 300.0
const TIME_NAMES: PackedStringArray = ["dawn", "day", "golden", "dusk", "night"]
const WEATHER_NAMES: PackedStringArray = ["clear", "wind", "storm", "rain"]
## Where each named time sits in the 0 to 1 day, 0 being midnight.
const TIME_POINTS: PackedFloat64Array = [0.25, 0.48, 0.70, 0.79, 0.95]

var day_time: float = 0.3
var weather: Weather = Weather.CLEAR
var wind: float = 0.0
var storm: float = 0.0
var rain: float = 0.0
## Debug and screenshots can hold the clock or the weather still.
var hold_time: bool = false
var hold_weather: bool = false
var _left: float = 0.0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(seed_in: int, start_time: float) -> void:
	_rng.seed = hash([seed_in, "weather"])
	day_time = fposmod(start_time, 1.0)
	_left = _rng.randf_range(16.0, 34.0)


## Index into TIME_NAMES of the closest named time.
static func time_index(t: float) -> int:
	if t < 0.19 or t >= 0.86:
		return 4
	if t < 0.33:
		return 0
	if t < 0.64:
		return 1
	return 2 if t < 0.755 else 3


## Maps a real clock hour to the game's day.
static func from_clock(hour: float) -> float:
	const HOURS: PackedFloat64Array = [0.0, 5.0, 6.5, 9.0, 15.5, 17.5, 18.8, 20.5, 24.0]
	const TIMES: PackedFloat64Array = [0.0, 0.19, 0.25, 0.36, 0.62, 0.70, 0.79, 0.88, 1.0]
	for i: int in HOURS.size() - 1:
		if hour <= HOURS[i + 1]:
			return lerpf(TIMES[i], TIMES[i + 1], (hour - HOURS[i]) / (HOURS[i + 1] - HOURS[i]))
	return 0.0


func is_night() -> bool:
	return time_index(day_time) == 4


func step(dt: float) -> void:
	if not hold_time:
		day_time = fposmod(day_time + dt / DAY_SECONDS, 1.0)
	if not hold_weather:
		_left -= dt
		if _left <= 0.0:
			_next_weather()
	var windy: float = 0.0
	match weather:
		Weather.WIND:
			windy = 0.6
		Weather.STORM:
			windy = 1.0
		Weather.RAIN:
			windy = 0.35
	wind = move_toward(wind, windy, dt / 5.0)
	storm = move_toward(storm, 1.0 if weather == Weather.STORM else 0.0, dt / 6.0)
	rain = move_toward(rain, 1.0 if weather == Weather.RAIN else 0.0, dt / 5.0)


func set_weather(next: Weather, instantly: bool) -> void:
	weather = next
	if instantly:
		for i: int in 8:
			var held: bool = hold_time
			var held_weather: bool = hold_weather
			hold_time = true
			hold_weather = true
			step(1.0)
			hold_time = held
			hold_weather = held_weather


func _next_weather() -> void:
	# Bad weather is always followed by a calmer spell.
	if weather == Weather.STORM or weather == Weather.RAIN:
		weather = Weather.WIND if _rng.randf() < 0.4 else Weather.CLEAR
		_left = _rng.randf_range(35.0, 60.0)
		return
	var roll: float = _rng.randf()
	if roll < 0.36:
		weather = Weather.WIND if weather == Weather.CLEAR else Weather.CLEAR
		_left = _rng.randf_range(24.0, 45.0)
	elif roll < 0.74:
		weather = Weather.STORM
		_left = _rng.randf_range(22.0, 36.0)
	else:
		weather = Weather.RAIN
		_left = _rng.randf_range(22.0, 34.0)
