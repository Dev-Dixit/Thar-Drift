class_name Tuning
extends RefCounted
## Every feel number in the game. Values come from content/tuning.json; the
## debug panel edits them live. Members are typed so the simulation stays fast.

const PATH: String = "res://content/tuning.json"

var gravity: float = 26.0
var speed_min: float = 12.0
var speed_cruise: float = 19.0
var speed_max: float = 36.0
var jump_velocity: float = 12.5
var jump_up_blend: float = 0.7
var flip_speed: float = 430.0
var flip_ramp: float = 0.1
var settle_speed: float = 150.0
var settle_gain: float = 5.0
var clean_angle: float = 35.0
var perfect_angle: float = 8.0
var crash_angle: float = 35.0
var sloppy_speed: float = 0.72
var pump_gain: float = 4.5
var pump_loss: float = 0.1
var slope_pull: float = 0.92
var ground_stick: float = 1.0
var jump_buffer: float = 0.12
var coyote_time: float = 0.09
var quick_tap: float = 0.16
var boost_clean: float = 2.2
var boost_perfect: float = 4.0
var boost_time: float = 1.3
var boost_ribbon: float = 0.5
var boost_push: float = 7.0
var ribbon_fade: float = 0.75
var glide_time: float = 6.0
var glide_up: float = 24.0
var glide_down: float = 15.0
var charge_flower: float = 0.022
var charge_trick: float = 0.12
var awning_bounce: float = 17.0
var rope_sag: float = 0.7
var water_push: float = 3.2
var flower_radius: float = 1.35
var cart_bounce: float = 14.0
var cart_speed: float = 5.0
var crumble_time: float = 0.7
var string_reach: float = 1.05
var mira_reach: float = 0.7
var beat_window: float = 0.13
var beat_boost: float = 5.0
var air_jump: float = 10.5
var near_gap: float = 0.8
var festival_lift: float = 11.5
var camel_hop: float = 13.5
var camel_speed: float = 6.0
var storm_speed: float = 28.0
var storm_shove: float = 6.0
var bridge_speed: float = 24.0
var chaser_speed: float = 20.6
var cam_width_rest: float = 25.0
var cam_width_min: float = 38.0
var cam_width_max: float = 64.0
var cam_rider_x: float = 0.23
var cam_smooth: float = 0.38

var ranges: Dictionary = {}


static func load_default() -> Tuning:
	var t: Tuning = Tuning.new()
	t.ranges = Content.read(PATH)
	for key: String in t.ranges:
		var entry: Dictionary = t.ranges[key]
		t.set(key, float(entry["value"]))
	return t


## The live values in the same shape as tuning.json, for "copy values".
func to_json() -> String:
	var out: Dictionary = {}
	for key: String in ranges:
		var entry: Dictionary = (ranges[key] as Dictionary).duplicate()
		entry["value"] = snappedf(float(get(key)), 0.001)
		out[key] = entry
	return JSON.stringify(out, "  ")
