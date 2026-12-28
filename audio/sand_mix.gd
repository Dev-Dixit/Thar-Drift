class_name SandMix
extends RefCounted
## How loud each layer of sliding is. The layers change with speed, slope, turn
## and landing, so fast sand is another sound and not the same one played faster.

enum Layer { LOW, MID, FINE, SLOW, CARVE }

const NAMES: PackedStringArray = ["sand_low", "sand_mid", "sand_fine", "sand_slow", "sand_carve"]
## Loudness of each layer at a speed of 0, 6, 12, 20 and 32 m/s.
const SPEEDS: PackedFloat32Array = [0.0, 6.0, 12.0, 20.0, 32.0]
## One flat table: packed arrays inside a constant array always read as 0.
const LEVELS: PackedFloat32Array = [
	0.00, 0.10, 0.22, 0.38, 0.52,
	0.00, 0.10, 0.34, 0.46, 0.50,
	0.00, 0.05, 0.16, 0.44, 0.88,
	0.00, 0.62, 0.34, 0.08, 0.00,
	0.00, 0.00, 0.00, 0.00, 0.00,
]

var level: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0])
var pitch: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0])
var _press: float = 0.0
var _edge: float = 0.0


## A landing presses the board into the sand for a moment.
func press(force: float) -> void:
	_press = clampf(force / 14.0, 0.0, 1.0)


## slope is positive downhill, turn is how much the ground bends, both about 0 to 1.
func update(dt: float, speed: float, slope: float, turn: float) -> void:
	_press = maxf(_press - dt * 2.6, 0.0)
	_edge = lerpf(_edge, clampf(turn * 1.6, 0.0, 1.0), 1.0 - exp(-9.0 * dt))
	var k: int = 1
	while k < SPEEDS.size() - 1 and speed > SPEEDS[k]:
		k += 1
	var part: float = clampf((speed - SPEEDS[k - 1]) / (SPEEDS[k] - SPEEDS[k - 1]), 0.0, 1.0)
	for i: int in NAMES.size():
		level[i] = lerpf(LEVELS[i * SPEEDS.size() + k - 1], LEVELS[i * SPEEDS.size() + k], part)
	var fast: float = clampf(speed / 32.0, 0.0, 1.0)
	level[Layer.LOW] *= 1.0 + 0.7 * _press + 0.25 * _edge
	# Uphill she ploughs, downhill the fine sand runs with her.
	level[Layer.MID] *= 1.0 + 0.5 * clampf(-slope, 0.0, 1.0) + 0.5 * _press
	level[Layer.FINE] *= 1.0 + 0.35 * clampf(slope, 0.0, 1.0) + 0.6 * _press
	level[Layer.CARVE] = (_edge * _edge * 0.75 + _press * 0.35) * smoothstep(4.0, 16.0, speed)
	pitch[Layer.LOW] = 0.94 + 0.12 * fast
	pitch[Layer.MID] = 0.95 + 0.09 * fast + 0.03 * _edge
	pitch[Layer.FINE] = 0.97 + 0.05 * fast
	pitch[Layer.CARVE] = 0.90 + 0.20 * _edge
