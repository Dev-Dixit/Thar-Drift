class_name Daily
extends RefCounted
## The daily ride: one track a day, made from the date alone, so it is the
## same for everyone and needs no network. Three tries, and the best one is
## written down so that it can ride along as a ghost.

const TRIES: int = 3
## A position every tenth of a second, for at most ten minutes.
const EVERY: int = 12
const SIZE: int = 4
const LIMIT: int = 6000

var day: String = ""
## x, y, angle and state, one after the other.
var record: PackedFloat32Array = PackedFloat32Array()
var length: int = 0
var ghost: PackedFloat32Array = PackedFloat32Array()
var _steps: int = 0


func _init() -> void:
	record.resize(LIMIT * SIZE)


static func today() -> String:
	return Time.get_date_string_from_system()


static func seed_of(date: String) -> int:
	return absi(hash("thar" + date)) % 999983 + 1


## The hour of the day over the track, also from the date.
static func hour_of(date: String) -> float:
	return float(absi(hash("sky" + date)) % 1000) / 1000.0


func begin() -> void:
	length = 0
	_steps = 0


## Called once per simulation step of a daily ride.
func write(rider: RiderSim) -> void:
	if _steps % EVERY == 0 and length < LIMIT and rider.state != RiderSim.State.CRASH:
		var at: int = length * SIZE
		record[at] = rider.x
		record[at + 1] = rider.y
		record[at + 2] = rider.angle
		record[at + 3] = float(rider.state)
		length += 1
	_steps += 1


func keep() -> void:
	ghost = record.slice(0, length * SIZE)


## False when the ghost has nowhere left to ride at this time.
func pose(time: float, out: PackedFloat32Array) -> bool:
	var at: float = time * 120.0 / float(EVERY)
	var i: int = floori(at)
	if (i + 2) * SIZE > ghost.size() or i < 0:
		return false
	var part: float = at - float(i)
	var a: int = i * SIZE
	out[0] = lerpf(ghost[a], ghost[a + SIZE], part)
	out[1] = lerpf(ghost[a + 1], ghost[a + SIZE + 1], part)
	out[2] = lerp_angle(ghost[a + 2], ghost[a + SIZE + 2], part)
	out[3] = ghost[a + 3]
	return true


func save(path: String) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_pascal_string(day)
	file.store_32(ghost.size())
	file.store_buffer(ghost.to_byte_array())
	file.close()
	return true


## Reads the ghost of this day. Anything else in the file is ignored.
func load_ghost(path: String) -> void:
	ghost = PackedFloat32Array()
	if not FileAccess.file_exists(path):
		return
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8 + day.length() or file.get_length() > 4 * SIZE * LIMIT + 64:
		return
	if file.get_32() != day.length() or file.get_buffer(day.length()).get_string_from_utf8() != day:
		return
	var amount: int = file.get_32()
	if amount % SIZE != 0 or amount * 4 != file.get_length() - file.get_position():
		return
	var values: PackedFloat32Array = file.get_buffer(amount * 4).to_float32_array()
	for value: float in values:
		if not is_finite(value):
			return
	ghost = values
