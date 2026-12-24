class_name Terrain
extends RefCounted
## Endless ground. Slope is described by smooth keyframes and height is its
## integral, so the surface never has a visible corner. y grows downwards and
## x to the right, both in metres, the same way Godot draws.

const RING: int = 2048
const MASK: int = RING - 1
const START_X: int = -192
const JOIN_SLOPE: float = 0.15
const SAFE_DISTANCE: float = 250.0
const HAZARD_GAP: float = 36.0
const FULL_DIFFICULTY: float = 6000.0
const REGION_BLEND: float = 160.0
const KEEP_BEHIND: float = 160.0
const PIECES_PATH: String = "res://content/pieces.json"

static var _piece_cache: Array = []

var seed_value: int = 0
var elements: Array[Element] = []
## Set by the debug panel to stay in one region, otherwise -1.
var only_region: int = -1
var generated_to: int = START_X
var _tuning: Tuning
var _y: PackedFloat64Array = PackedFloat64Array()
var _s: PackedFloat64Array = PackedFloat64Array()
var _speeds: PackedFloat64Array = PackedFloat64Array()
var _rng_shape: RandomNumberGenerator = RandomNumberGenerator.new()
var _rng_items: RandomNumberGenerator = RandomNumberGenerator.new()
var _rng_region: RandomNumberGenerator = RandomNumberGenerator.new()
var _next_id: int = 1
var _hazard_end: float = -1000.0
var _last_piece: String = ""
var _last_post: float = -10000.0
var _est_speed: float = 17.0
var _region_starts: PackedFloat64Array = PackedFloat64Array([-10000.0])
var _region_kinds: PackedInt32Array = PackedInt32Array([0])
var _region_end: float = 0.0


func _init(seed_in: int, tuning: Tuning, only: int = -1) -> void:
	only_region = only
	seed_value = seed_in
	_tuning = tuning
	_y.resize(RING)
	_s.resize(RING)
	_speeds.resize(RING)
	_speeds.fill(17.0)
	_rng_shape.seed = hash([seed_in, "shape"])
	_rng_items.seed = hash([seed_in, "items"])
	_rng_region.seed = hash([seed_in, "region"])
	_region_end = _rng_region.randf_range(560.0, 760.0)
	if _piece_cache.is_empty():
		_piece_cache = Content.read(PIECES_PATH)["pieces"]
	if only_region >= 0:
		_region_kinds[0] = only_region
		_region_end = 1.0e12
	_y[START_X & MASK] = 0.0
	_s[START_X & MASK] = 0.06
	_opening()


# ---------------------------------------------------------------- queries

func y_at(x: float) -> float:
	var i: int = floori(x)
	var t: float = x - float(i)
	var a: int = i & MASK
	var b: int = (i + 1) & MASK
	var ya: float = _y[a]
	var yb: float = _y[b]
	var sa: float = _s[a]
	var sb: float = _s[b]
	var d: float = yb - ya
	return ya + t * (sa + t * (3.0 * d - 2.0 * sa - sb + t * (sa + sb - 2.0 * d)))


func slope_at(x: float) -> float:
	var i: int = floori(x)
	var a: float = _s[i & MASK]
	return a + (_s[(i + 1) & MASK] - a) * (x - float(i))


func grid_y(i: int) -> float:
	return _y[i & MASK]


func grid_slope(i: int) -> float:
	return _s[i & MASK]


## 0 at the start, 1 from 6,000 m on.
static func difficulty(x: float) -> float:
	return clampf(x / FULL_DIFFICULTY, 0.0, 1.0)


func region_at(x: float) -> int:
	for i: int in range(_region_starts.size() - 1, -1, -1):
		if x >= _region_starts[i]:
			return _region_kinds[i]
	return 0


## How much of a region is present at x, 0 to 1, crossing smoothly.
func region_weight(x: float, region: int) -> float:
	var total: float = 0.0
	for i: int in _region_starts.size():
		if _region_kinds[i] != region:
			continue
		var start: float = _region_starts[i]
		var end: float = _region_starts[i + 1] if i + 1 < _region_starts.size() else 1.0e9
		var w: float = smoothstep(start - REGION_BLEND * 0.5, start + REGION_BLEND * 0.5, x)
		w *= 1.0 - smoothstep(end - REGION_BLEND * 0.5, end + REGION_BLEND * 0.5, x)
		total += w
	return minf(total, 1.0)


## The ravine that contains x, or null.
func ravine_at(x: float) -> Element:
	for e: Element in elements:
		if e.x0 > x:
			break
		if e.kind == Element.Kind.RAVINE and x < e.x1:
			return e
	return null


# ------------------------------------------------------------- generation

## Makes sure the ground exists up to x and drops what is far behind.
func ensure(x: float, behind: float) -> void:
	while float(generated_to) < x:
		_add_piece()
	while not elements.is_empty() and elements[0].x1 < behind - KEEP_BEHIND:
		elements.remove_at(0)
	while _region_starts.size() > 2 and _region_starts[1] < behind - KEEP_BEHIND * 2.0:
		_region_starts.remove_at(0)
		_region_kinds.remove_at(0)


## The crest Mira sits on at the title, then a gentle run-in.
func _opening() -> void:
	_lay_keys(PackedVector2Array([
		Vector2(0, 0.06), Vector2(120, 0.10), Vector2(172, -0.17), Vector2(192, 0.03),
		Vector2(214, 0.33), Vector2(250, 0.16), Vector2(278, 0.03), Vector2(312, 0.22), Vector2(342, JOIN_SLOPE),
	]), 342)
	_add_flowers_ground(62.0, 7)


func _add_piece() -> void:
	var start: float = float(generated_to)
	if start > _region_end:
		var current: int = _region_kinds[_region_kinds.size() - 1]
		var next: int = 0
		if _region_kinds.size() == 1 and current == 0:
			next = 1 + _rng_region.randi_range(0, 1)
		else:
			next = (current + 1 + _rng_region.randi_range(0, 1)) % 3
			# In the first tour of a run every region gets its turn.
			if start < 2200.0:
				next = 3 - current if current != 0 else 1
		_region_starts.append(start)
		_region_kinds.append(next)
		_region_end = start + _rng_region.randf_range(560.0, 760.0) * (1.0 if start < 2000.0 else 1.35)
	var region: int = _region_kinds[_region_kinds.size() - 1]
	var piece: Dictionary = _choose_piece(start, region)
	_last_piece = piece["name"]
	var stretch: float = _rng_shape.randf_range(0.94, 1.18)
	var length: int = roundi(float(piece["length"]) * stretch)
	stretch = float(length) / float(piece["length"])
	var swell: float = _rng_shape.randf_range(0.86, 1.0 + 0.14 * difficulty(start))
	# Steer the long-term fall back to 15 percent.
	var ideal: float = (start - float(START_X)) * JOIN_SLOPE
	var bias: float = clampf((ideal - _y[generated_to & MASK]) / 500.0, -0.05, 0.05)
	var keys: PackedVector2Array = PackedVector2Array()
	var raw: Array = piece["keys"]
	for i: int in raw.size():
		var pair: Array = raw[i]
		var s: float = pair[1]
		if i > 0 and i < raw.size() - 1:
			s = JOIN_SLOPE + (s - JOIN_SLOPE) * swell + bias
		keys.append(Vector2(float(pair[0]) * stretch, s))
	_lay_keys(keys, length)
	for item: Dictionary in piece["items"]:
		_add_item(item, start, stretch)
	elements.sort_custom(_by_start)


static func _by_start(a: Element, b: Element) -> bool:
	return a.x0 < b.x0 or (a.x0 == b.x0 and a.id < b.id)


func _choose_piece(start: float, region: int) -> Dictionary:
	var total: float = 0.0
	for pass_index: int in 2:
		var pick: float = _rng_shape.randf() * total
		for piece: Dictionary in _piece_cache:
			var weight: float = _piece_weight(piece, start, region)
			if pass_index == 0:
				total += weight
			else:
				pick -= weight
				if weight > 0.0 and pick <= 0.0:
					return piece
	return _piece_cache[0]


func _piece_weight(piece: Dictionary, start: float, region: int) -> float:
	var regions: Array = piece["regions"]
	if start < float(piece["min"]) or not regions.has(float(region)):
		return 0.0
	if piece["name"] == _last_piece:
		return 0.0
	if piece["name"] == "guard_post":
		return 0.0 if start - _last_post < 1100.0 else float(piece["weight"])
	return piece["weight"]


## Integrates the slope keys into the height grid, one sample per metre.
func _lay_keys(keys: PackedVector2Array, length: int) -> void:
	var k: int = 0
	var base: int = generated_to
	var y: float = _y[base & MASK]
	var s0: float = _s[base & MASK]
	for m: int in length:
		var mid: float = 0.0
		var s1: float = 0.0
		for half: int in 2:
			var p: float = float(m) + 0.5 * float(half + 1)
			while k < keys.size() - 2 and p > keys[k + 1].x:
				k += 1
			var a: Vector2 = keys[k]
			var b: Vector2 = keys[k + 1]
			var t: float = clampf((p - a.x) / (b.x - a.x), 0.0, 1.0)
			var s: float = a.y + (b.y - a.y) * t * t * (3.0 - 2.0 * t)
			if half == 0:
				mid = s
			else:
				s1 = s
		y += (s0 + 4.0 * mid + s1) / 6.0
		s0 = s1
		var index: int = (base + m + 1) & MASK
		_y[index] = y
		_s[index] = s1
		# A rough guess of the riding speed here, used to place flower arcs.
		var pull: float = _tuning.gravity * _tuning.slope_pull * s1 / sqrt(1.0 + s1 * s1)
		_est_speed = clampf(_est_speed + (pull - _drag() * _est_speed * _est_speed) / _est_speed, 13.0, 34.0)
		_speeds[index] = _est_speed
	generated_to = base + length


func _drag() -> float:
	var s: float = JOIN_SLOPE / sqrt(1.0 + JOIN_SLOPE * JOIN_SLOPE)
	return _tuning.gravity * _tuning.slope_pull * s / (_tuning.speed_cruise * _tuning.speed_cruise)


func _new_element(kind: Element.Kind, x0: float, x1: float) -> Element:
	var e: Element = Element.new()
	e.id = _next_id
	_next_id += 1
	e.kind = kind
	e.x0 = x0
	e.x1 = x1
	e.y0 = y_at(x0)
	e.y1 = y_at(x1)
	e.variant = _rng_items.randi_range(0, 3)
	elements.append(e)
	return e


func _add_item(item: Dictionary, start: float, stretch: float) -> void:
	# Always draw the same amount of random numbers so items stay independent.
	var roll: float = _rng_items.randf()
	var size_roll: float = _rng_items.randf()
	var at: float = start + float(item.get("at", 0.0)) * stretch
	var kind: String = item["k"]
	var chance: float = item.get("p", 1.0)
	var hard: float = difficulty(at)
	if kind == "rock" or kind == "pot":
		chance *= lerpf(0.72, 1.0, hard)
	if roll > chance or at < float(item.get("min", 0.0)):
		return
	match kind:
		"rock", "pot":
			if at < SAFE_DISTANCE + 10.0 or at - _hazard_end < HAZARD_GAP:
				return
			var tall: float = lerpf(0.75, 1.0 + 0.25 * hard, size_roll) if kind == "rock" else 0.95
			var half: float = tall * 0.8
			var e: Element = _new_element(Element.Kind.ROCK if kind == "rock" else Element.Kind.POT, at - half, at + half)
			e.h = tall
			_hazard_end = e.x1
		"ravine":
			var width: float = roundf(float(item["w"]) + 2.0 * hard * size_roll)
			var x0: float = roundf(at)
			if x0 < SAFE_DISTANCE + 20.0 or x0 - _hazard_end < HAZARD_GAP:
				return
			_new_element(Element.Kind.RAVINE, x0, x0 + width)
			_hazard_end = x0 + width
		"rope":
			var to: float = start + float(item["to"]) * stretch
			var e: Element = _new_element(Element.Kind.ROPE, at, to)
			var spans: int = int(item["spans"])
			for i: int in spans + 1:
				var f: float = float(i) / float(spans)
				var px: float = lerpf(at, to, f)
				e.poles.append(y_at(px) - lerpf(item["h0"], item["h1"], f))
			e.y0 = e.poles[0]
			e.y1 = e.poles[spans]
		"wall":
			var e: Element = _new_element(Element.Kind.WALL, at, start + float(item["to"]) * stretch)
			e.h = item["h"]
		"awning":
			var spot: float = _awning_spot(start + float(item["from"]) * stretch, item["h"]) if item.has("from") else _next_awning_spot(start, item["h"])
			if spot < 0.0:
				return
			var e: Element = _new_element(Element.Kind.AWNING, spot - float(item["w"]) * 0.5, spot + float(item["w"]) * 0.5)
			e.h = item["h"]
			e.y0 -= e.h + 0.35
			e.y1 -= e.h
		"water":
			_new_element(Element.Kind.WATER, at, start + float(item["to"]) * stretch)
		"post":
			_new_element(Element.Kind.POST, at, at + 5.0)
			_last_post = at
		"flowers":
			_add_flowers(item["mode"], at, start)


func _add_flowers(mode: String, at: float, start: float) -> void:
	match mode:
		"ground":
			_add_flowers_ground(at, _rng_items.randi_range(5, 9))
		"jump":
			_add_flowers_arc(at)
		"over":
			_add_flowers_arc(at - _speeds[floori(at) & MASK] * 0.42)
		"rope", "wall":
			var wanted: Element.Kind = Element.Kind.ROPE if mode == "rope" else Element.Kind.WALL
			for i: int in range(elements.size() - 1, -1, -1):
				var e: Element = elements[i]
				if e.x0 < start:
					break
				if e.kind == wanted:
					_add_flowers_along(e)
					break


func _finish_flowers(points: PackedVector2Array) -> void:
	if points.size() < 3:
		return
	var e: Element = _new_element(Element.Kind.FLOWERS, points[0].x, points[points.size() - 1].x)
	e.points = points
	e.taken.resize(points.size())


func _add_flowers_ground(at: float, amount: int) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in amount:
		var x: float = at + float(i) * 2.2
		points.append(Vector2(x, y_at(x) - 0.9))
	_finish_flowers(points)


## Follows the path of a jump made at x with the usual speed there.
func _add_flowers_arc(at: float) -> void:
	var v: float = _speeds[floori(at) & MASK]
	var slope: float = slope_at(at)
	var inv: float = 1.0 / sqrt(1.0 + slope * slope)
	var up: Vector2 = Vector2(slope * inv, -inv).lerp(Vector2.UP, _tuning.jump_up_blend).normalized()
	var vx: float = v * inv + up.x * _tuning.jump_velocity
	var vy: float = v * slope * inv + up.y * _tuning.jump_velocity
	var points: PackedVector2Array = PackedVector2Array()
	var y: float = y_at(at)
	var t: float = 0.14
	while t < 2.2:
		var px: float = at + vx * t
		var py: float = y + vy * t + 0.5 * _tuning.gravity * t * t
		if px > float(generated_to) - 2.0 or py > y_at(px) - 0.5:
			break
		points.append(Vector2(px, py - 0.9))
		t += 0.115
	_finish_flowers(points)


## Where a jump made at x comes down to this height above the ground.
func _awning_spot(at: float, height: float) -> float:
	var v: float = _speeds[floori(at) & MASK]
	var slope: float = slope_at(at)
	var inv: float = 1.0 / sqrt(1.0 + slope * slope)
	var up: Vector2 = Vector2(slope * inv, -inv).lerp(Vector2.UP, _tuning.jump_up_blend).normalized()
	return _come_down(at, y_at(at), v * inv + up.x * _tuning.jump_velocity, v * slope * inv + up.y * _tuning.jump_velocity, height)


## Where a bounce from the awning placed just before comes down again.
func _next_awning_spot(start: float, height: float) -> float:
	for i: int in range(elements.size() - 1, -1, -1):
		var e: Element = elements[i]
		if e.x0 < start:
			break
		if e.kind == Element.Kind.AWNING:
			var x: float = (e.x0 + e.x1) * 0.5
			var spot: float = _come_down(x, e.awning_y(x), _speeds[floori(x) & MASK], -_tuning.awning_bounce, height)
			return spot if spot > e.x1 + 8.0 else -1.0
	return -1.0


func _come_down(x: float, y: float, vx: float, vy: float, height: float) -> float:
	var t: float = 0.0
	while t < 3.0:
		t += 0.02
		var px: float = x + vx * t
		if px > float(generated_to) - 8.0:
			return -1.0
		if vy + _tuning.gravity * t > 2.0 and y + vy * t + 0.5 * _tuning.gravity * t * t > y_at(px) - height:
			return px
	return -1.0


func _add_flowers_along(line: Element) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var x: float = line.x0 + 6.0
	var is_rope: bool = line.kind == Element.Kind.ROPE
	while x < line.x1 - 4.0 and points.size() < 14:
		var y: float = line.rope_y(x, _tuning.rope_sag) - 0.95 if is_rope else y_at(x) - 4.4
		points.append(Vector2(x, y))
		x += 2.8
	_finish_flowers(points)
