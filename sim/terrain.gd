class_name Terrain
extends RefCounted
## Endless ground. Slope is described by smooth keyframes and height is its
## integral, so the surface never has a visible corner. y grows downwards and
## x to the right, both in metres, the same way Godot draws.

const RING: int = 2048
const MASK: int = RING - 1
const START_X: int = -192
const JOIN_SLOPE: float = 0.15
const SAFE_DISTANCE: float = 120.0
const ROUTE_EVERY: float = 400.0
const STRETCH_LOW: float = 0.94
const STRETCH_HIGH: float = 1.07
const HAZARD_GAP: float = 36.0
const LAND: PackedStringArray = ["wall", "water", "awning", "ravine"]
const FULL_DIFFICULTY: float = 3600.0
const REGION_BLEND: float = 160.0
const KEEP_BEHIND: float = 160.0
const PIECES_PATH: String = "res://content/pieces.json"

static var _piece_cache: Array = []
static var _openings: Array = []
static var _moments: Array = []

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
var _uses: Dictionary = {}
var _show_land: bool = false
var _next_post: float = 0.0
## Where the ground bends sharply on purpose, as start and end.
var lips: PackedVector2Array = PackedVector2Array()
## Where the path splits into a high and a low route, as start and end.
var routes: PackedVector2Array = PackedVector2Array()
## Calm rides use only the gentle pieces of the first version.
var calm: bool = false
var _plan: PackedStringArray = PackedStringArray()
var _wave_start: float = 0.0
var _wave_length: float = 560.0
var _last_route: float = 0.0
var _next_duel: float = 0.0
var _duel_end: float = -1.0
var _duel_due: float = 1990.0
## Something is right behind her, so the camera shows more of what is there.
var pursued: bool = false
var _moment_pieces: Array = []
var _next_moment: float = 0.0
var _moment: Element = null
var _moment_count: int = 0
var _moment_bag: PackedInt32Array = PackedInt32Array()
var _last_moment: int = -1
## The next big moments by number, for tests and pictures.
var wanted_moments: PackedInt32Array = PackedInt32Array()
var _by_name: Dictionary = {}
var _last_was_first: bool = false
var _est_speed: float = 17.0
var _region_starts: PackedFloat64Array = PackedFloat64Array([-10000.0])
var _region_kinds: PackedInt32Array = PackedInt32Array([0])
var _region_end: float = 0.0


## plan names the first pieces. Without one, one of the openings is chosen.
func _init(seed_in: int, tuning: Tuning, only: int = -1, plan: PackedStringArray = PackedStringArray(), first_region: int = 0) -> void:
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
		var data: Dictionary = Content.read(PIECES_PATH)
		_piece_cache = data["pieces"]
		_openings = data["openings"]
		_moments = data["moments"]
	for piece: Dictionary in _piece_cache:
		_by_name[piece["name"]] = piece
	_plan = plan.duplicate()
	if plan.is_empty():
		_plan = PackedStringArray(_openings[_rng_shape.randi_range(0, _openings.size() - 1)])
	_next_post = _rng_shape.randf_range(880.0, 1040.0)
	_next_moment = _rng_shape.randf_range(590.0, 640.0)
	_next_duel = 1.0e9
	_wave_length = _rng_shape.randf_range(520.0, 640.0)
	_region_kinds[0] = first_region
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


## 0 at the start, 1 from 3,600 m on.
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
		if e.kind == Element.Kind.BRIDGE and x < e.load_x and x < e.x1:
			return e
		if x < e.x1 and e.is_gap():
			return e
	return null


## The bridge that carries the path at x, or null.
func bridge_at(x: float) -> Element:
	for e: Element in elements:
		if e.x0 > x:
			break
		if e.kind == Element.Kind.BRIDGE and x < e.x1:
			return e
	return null


## The big moment that x belongs to, or -1.
func moment_at(x: float) -> int:
	for e: Element in elements:
		if e.x0 > x:
			break
		if e.kind == Element.Kind.MOMENT and x < e.x1:
			return e.variant
	return -1


## True in a tunnel and shortly before it, where the walls are high.
func is_deep(x: float) -> bool:
	for e: Element in elements:
		if e.x0 > x + 45.0:
			break
		if e.kind == Element.Kind.TUNNEL and x < e.x1:
			return true
	return false


## Where the tunnel at x begins, or the next one.
func tunnel_start(x: float) -> float:
	for e: Element in elements:
		if e.kind == Element.Kind.TUNNEL and x < e.x1:
			return e.x0
	return 1.0e9


# ------------------------------------------------------------- generation

## Tests and pictures that want a duel or a chase for themselves.
func postpone_moments() -> void:
	_next_moment = 1.0e9


func begin_moment_soon() -> void:
	_next_moment = float(generated_to)


## Makes sure the ground exists up to x and drops what is far behind.
func ensure(x: float, behind: float) -> void:
	while float(generated_to) < x:
		_add_piece()
	while not elements.is_empty() and elements[0].x1 < behind - KEEP_BEHIND:
		elements.remove_at(0)
	while not lips.is_empty() and lips[0].y < behind - KEEP_BEHIND:
		lips.remove_at(0)
	while routes.size() > 1 and routes[0].y < behind - KEEP_BEHIND:
		routes.remove_at(0)
	while _region_starts.size() > 2 and _region_starts[1] < behind - KEEP_BEHIND * 2.0:
		_region_starts.remove_at(0)
		_region_kinds.remove_at(0)


## The crest Mira sits on at the title, then the first slope.
func _opening() -> void:
	_lay_keys(PackedVector2Array([
		Vector2(0, 0.06), Vector2(120, 0.10), Vector2(172, -0.17), Vector2(192, 0.03),
		Vector2(212, 0.33), Vector2(230, JOIN_SLOPE),
	]), 230)


## A calm ride: takes away everything wild that is not yet in sight.
func make_calm(from: float) -> void:
	calm = true
	_plan.clear()
	for i: int in range(elements.size() - 1, -1, -1):
		var e: Element = elements[i]
		if e.kind >= Element.Kind.BEAM and e.kind != Element.Kind.ROOF and e.x0 > from:
			elements.remove_at(i)


## Moves what moves by itself: camels walk, hay carts roll once she is near.
func step(dt: float, rider_x: float) -> void:
	# Backwards, so nothing is moved twice when two of them change places.
	for i: int in range(elements.size() - 1, -1, -1):
		var e: Element = elements[i]
		if e.kind == Element.Kind.CAMEL and e.clock >= 0.0:
			e.clock += dt
			_move(i, _tuning.camel_speed * dt)
			_stand(e)
			continue
		if e.x0 > rider_x + 80.0:
			continue
		if e.kind != Element.Kind.CART or e.broken or e.used:
			continue
		if e.clock < 0.0 and e.x0 - rider_x < 62.0:
			e.clock = 0.0
		if e.clock < 0.0 or e.clock > 5.0:
			continue
		e.clock += dt
		var roll: float = _tuning.cart_speed * smoothstep(0.0, 0.6, e.clock) * (1.0 - smoothstep(4.0, 5.0, e.clock)) * dt
		_move(i, roll)


## Moves one thing to the right and keeps the list in order.
func _move(i: int, by: float) -> void:
	elements[i].x0 += by
	elements[i].x1 += by
	var k: int = i
	while k + 1 < elements.size() and elements[k + 1].x0 < elements[k].x0:
		var other: Element = elements[k + 1]
		elements[k + 1] = elements[k]
		elements[k] = other
		k += 1


## A camel's back follows the sand under its feet.
func _stand(e: Element) -> void:
	var middle: float = (e.x0 + e.x1) * 0.5
	if middle + 4.0 > float(generated_to):
		return
	var tilt: float = clampf(y_at(middle + 1.2) - y_at(middle - 1.2), -0.6, 0.6)
	e.y0 = y_at(middle) - e.h - tilt * 0.5
	e.y1 = e.y0 + tilt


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
	var planned: bool = not _plan.is_empty()
	var piece: Dictionary = _choose_piece(start, region)
	planned = planned or _moment != null
	_last_piece = piece["name"]
	_uses[_last_piece] = int(_uses.get(_last_piece, 0)) + 1
	var stretch: float = _rng_shape.randf_range(STRETCH_LOW, 1.0 if planned else STRETCH_HIGH)
	var length: int = roundi(float(piece["length"]) * stretch)
	if _moment != null:
		length = int(piece["length"])
	stretch = float(length) / float(piece["length"])
	var swell: float = _rng_shape.randf_range(0.86, 1.0 + 0.14 * difficulty(start))
	if piece.has("lips"):
		swell = _rng_shape.randf_range(0.93, 0.98)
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
	if piece.has("lips"):
		for lip: Array in piece["lips"]:
			lips.append(Vector2(start + float(lip[0]) * stretch - 1.0, start + float(lip[1]) * stretch + 1.0))
	if piece.has("route") and (_moment == null or routes.is_empty() or start + float(piece["route"][0]) >= routes[routes.size() - 1].y):
		routes.append(Vector2(start + float(piece["route"][0]) * stretch, start + float(piece["route"][1]) * stretch))
		_last_route = routes[routes.size() - 1].x
	for item: Dictionary in piece["items"]:
		_add_item(item, start, stretch)
	elements.sort_custom(_by_start)


static func _by_start(a: Element, b: Element) -> bool:
	return a.x0 < b.x0 or (a.x0 == b.x0 and a.id < b.id)


## The director. A named plan first, then a route when one is due, a duel, or
## a piece that fits the wave: build up, a peak, and a short rest.
func _choose_piece(start: float, region: int) -> Dictionary:
	if not _plan.is_empty():
		var name: String = _plan[0]
		_plan.remove_at(0)
		return _by_name[name]
	if calm:
		return _pick(start, region, "calm", 0.0)
	if _moment != null and _moment_pieces.is_empty():
		_end_moment(start)
	if _moment != null:
		return _moment_piece()
	var phase: float = (start - _wave_start) / _wave_length
	if start >= _next_duel:
		_next_duel = 1.0e9
		_duel_end = start + 560.0
		_duel_due = start + 1990.0
		_next_moment = start + 562.0
		var e: Element = _new_element(Element.Kind.DUEL, start + 4.0, start + 560.0)
		e.variant = _rng_items.randi_range(0, 2)
	var route_room: float = ROUTE_EVERY - (start - _last_route)
	# What comes next must end about where the next big moment begins.
	var space: float = _next_moment + 90.0 - start
	var room: float = minf(route_room, space)
	if start >= _duel_end and start > _next_post and room > 160.0 and space > 200.0:
		return _by_name["guard_post"]
	# Every stretch of open country begins with what only this landscape has:
	# fort walls and markets, or the water of the gardens.
	if _show_land:
		_show_land = false
		var own: Dictionary = _pick(start, region, "own", 0.0, route_room)
		if not own.is_empty() and route_room - float(own["length"]) * STRETCH_HIGH > 45.0:
			return own
	if start < _duel_end:
		var found: Dictionary = _pick(start, region, "duel", 2.0, room)
		if not found.is_empty():
			return found
	if space < 125.0 or (route_room < 125.0 and space < 270.0):
		_begin_moment(start)
		return _moment_piece()
	if start < _duel_end:
		return _pick(start, region, "route", 2.0)
	if phase >= 0.84:
		var rest: Dictionary = _pick(start, region, "rest", 0.0, room)
		if not rest.is_empty():
			_wave_start = start + float(rest["length"])
			_wave_length = _rng_shape.randf_range(480.0, 620.0)
			return rest
	var ready: float = 0.55 + 0.45 * clampf(start / 1800.0, 0.0, 1.0) + 0.4 * clampf((start - 1800.0) / 2000.0, 0.0, 1.0)
	var heat: float = lerpf(1.0, 3.0, smoothstep(0.1, 0.75, phase)) * ready
	var next: Dictionary = _pick(start, region, "", heat, room)
	if next.is_empty() and space < 270.0:
		_begin_moment(start)
		return _moment_piece()
	return next if not next.is_empty() else _pick(start, region, "route", heat)


## All six come up in a new order before one is seen again. The first one of a
## run is never the storm or the bridge: those want a warm rider.
func _next_kind() -> int:
	if not wanted_moments.is_empty():
		return wanted_moments[0]
	if _moment_bag.is_empty():
		for i: int in MomentSim.COUNT:
			_moment_bag.insert(_rng_shape.randi_range(0, i), i)
		for i: int in MomentSim.COUNT:
			var first: int = _moment_bag[0]
			if first != _last_moment and (_last_moment >= 0 or (first != MomentSim.STORM and first != MomentSim.BRIDGE)):
				break
			_moment_bag.remove_at(0)
			_moment_bag.append(first)
	return _moment_bag[0]


func _begin_moment(start: float) -> void:
	var kind: int = _next_kind()
	if wanted_moments.is_empty():
		_moment_bag.remove_at(0)
	else:
		wanted_moments.remove_at(0)
	_last_moment = kind
	_moment_count += 1
	_moment = _new_element(Element.Kind.MOMENT, start, 1.0e9)
	_moment.variant = kind
	_moment_pieces = (_moments[kind] as Array).duplicate()


func _end_moment(start: float) -> void:
	_moment.x1 = start
	_show_land = true
	# Every second one is followed by a duel, the others by open country that
	# is just long enough for the next duel to come in time.
	if _moment_count % 2 == 0:
		_next_duel = start
	else:
		var length: float = 0.0
		for names: Array in _moments[_next_kind()]:
			length += float(_by_name[names[0]]["length"])
		_next_moment = clampf(_duel_due - length - 45.0, start + 220.0, start + 280.0)
	# The road picks up again where the wave was, not from the bottom.
	_wave_length = _rng_shape.randf_range(480.0, 620.0)
	_wave_start = start - 0.35 * _wave_length
	_moment = null


func _moment_piece() -> Dictionary:
	var names: Array = _moment_pieces[0]
	_moment_pieces.remove_at(0)
	var pick: int = _rng_shape.randi_range(0, names.size() - 1)
	if names[pick] == _last_piece:
		pick = (pick + 1) % names.size()
	return _by_name[names[pick]]


## Picks by weight among the pieces of a group. Empty if nothing fits before
## the next route has to begin.
func _pick(start: float, region: int, group: String, heat: float, room: float = 1.0e9) -> Dictionary:
	var total: float = 0.0
	for turn: int in 2:
		var pick: float = _rng_shape.randf() * total
		for piece: Dictionary in _piece_cache:
			var weight: float = _piece_weight(piece, start, region, group, heat, room)
			if turn == 0:
				total += weight
			elif weight > 0.0:
				pick -= weight
				if pick <= 0.0:
					return piece
	return {}


func _piece_weight(piece: Dictionary, start: float, region: int, group: String, heat: float, room: float) -> float:
	var regions: Array = piece["regions"]
	var groups: String = piece.get("group", "")
	if start < float(piece["min"]) or not regions.has(float(region)) or piece["name"] == _last_piece:
		return 0.0
	# What was not seen yet in this ride comes first.
	var fresh: float = 1.0 / (1.0 + 2.0 * float(_uses.get(piece["name"], 0)))
	if group == "calm":
		return piece["weight"] if piece.has("calm") else 0.0
	if group == "own":
		return fresh if groups == "" and regions.size() < 3 and piece["items"].any(func(item: Dictionary) -> bool: return LAND.has(item["k"])) else 0.0
	if groups != group or (piece.has("calm") and groups == "" and not piece.has("heat")):
		return 0.0
	if group != "route" and float(piece["length"]) * STRETCH_HIGH + 50.0 > room:
		return 0.0
	if piece["name"] == "guard_post":
		return 0.0
	var off: float = float(piece.get("heat", 1.0)) - heat
	return float(piece["weight"]) * exp(-off * off * 0.8) * fresh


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
	e.theme = _moment.variant + 1 if _moment != null else 0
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
		chance = minf(chance * lerpf(0.8, 2.2, hard), 1.0)
	if roll > chance or at < float(item.get("min", 0.0)):
		return
	match kind:
		"rock", "pot":
			var second: bool = item.has("pair") and _last_was_first
			_last_was_first = false
			if at < SAFE_DISTANCE + 2.0 or (at - _hazard_end < HAZARD_GAP and not second) or (item.has("pair") and int(item["pair"]) == 2 and not second):
				return
			_last_was_first = item.has("pair")
			var tall: float = lerpf(0.75, 1.0 + 0.25 * hard, size_roll) if kind == "rock" else 0.95
			var half: float = tall * 0.8
			var e: Element = _new_element(Element.Kind.ROCK if kind == "rock" else Element.Kind.POT, at - half, at + half)
			e.h = tall
			e.paired = second
			_hazard_end = e.x1
		"ravine":
			var width: float = roundf(float(item["w"]) + 3.0 * hard * size_roll)
			var x0: float = roundf(at)
			if x0 < SAFE_DISTANCE + 2.0 or x0 - _hazard_end < HAZARD_GAP:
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
		"roof":
			var to: float = start + float(item["to"]) * stretch
			var e: Element = _new_element(Element.Kind.ROOF, at, to)
			e.y0 = y_at(at) - float(item["h0"])
			e.y1 = y_at(to) - float(item["h1"])
			# Never lower than a person over the ground in between.
			var raise: float = 0.0
			for i: int in 9:
				var f: float = float(i) / 8.0
				raise = maxf(raise, lerpf(e.y0, e.y1, f) - (y_at(lerpf(at, to, f)) - 2.7))
			e.y0 -= raise
			e.y1 -= raise
			e.poles = PackedFloat64Array([e.y0, e.y1])
		"beam", "cart", "crumble":
			if at < SAFE_DISTANCE + 2.0 or at - _hazard_end < HAZARD_GAP:
				return
			match kind:
				"beam":
					var e: Element = _new_element(Element.Kind.BEAM, at - 0.35, at + 0.35)
					e.h = 2.45
					_hazard_end = e.x1
				"cart":
					var e: Element = _new_element(Element.Kind.CART, at - 1.6, at + 1.6)
					e.h = 1.35
					# It may roll this far before she meets it.
					_hazard_end = e.x1 + _tuning.cart_speed * 4.6
				"crumble":
					var e: Element = _new_element(Element.Kind.CRUMBLE, roundf(at), roundf(start + float(item["to"]) * stretch))
					_hazard_end = e.x1
		"rival":
			_add_rival(at, item)
		"camels":
			# The whole line at once: they walk before their ground is known.
			for i: int in int(item["count"]):
				var x: float = at + float(i) * float(item["gap"])
				var e: Element = _new_element(Element.Kind.CAMEL, x - 1.5, x + 1.5)
				e.h = 2.15
				e.variant = i
				_stand(e)
		"bridge":
			_new_element(Element.Kind.BRIDGE, roundf(at), roundf(start + float(item["to"]) * stretch)).load_x = roundf(at)
		"bridge_end":
			for e: Element in elements:
				if e.kind == Element.Kind.BRIDGE and e.x1 > start:
					e.x1 = roundf(at)
		"tunnel":
			_new_element(Element.Kind.TUNNEL, at, start + float(item["to"]) * stretch).h = item["h"]
		"wall":
			var e: Element = _new_element(Element.Kind.WALL, at, start + float(item["to"]) * stretch)
			e.h = item["h"]
		"awning":
			var spot: float = at if not item.has("from") and item.has("spot") or item["w"] > 8.5 else _awning_spot(start + float(item["from"]) * stretch, item["h"]) if item.has("from") else _next_awning_spot(start, item["h"])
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
			# A chase needs its time before something bigger scares him off, and
			# an even, empty road for his tricks.
			if elements[-1].variant == ChaserSim.Habit.SHORTCUT:
				_plan.append("guard_road")
				_show_land = false
			_next_moment = maxf(_next_moment, at + 200.0)
			_next_post = at + _rng_shape.randf_range(1500.0, 2600.0)
		"flowers":
			_add_flowers(item["mode"], at, start)


## A kite, a bright string and the hand that holds it, above her head.
func _add_rival(at: float, item: Dictionary) -> void:
	var e: Element = _new_element(Element.Kind.RIVAL, at - 11.6, at + 1.5)
	var style: int = int(item.get("style", -1))
	if style < 0:
		style = 0 if at < 600.0 else _rng_items.randi_range(0, 1 if at < 1000.0 else 2)
	e.mood = style as Element.Mood
	e.h = item.get("h", 3.7)
	e.hand = Vector2(at, y_at(at) - e.h)
	e.y1 = y_at(at)
	e.kite = rival_kite(e, 0.0)
	e.last_kite = e.kite


## Where a rival's kite is, this long after it woke up.
static func rival_kite(e: Element, time: float) -> Vector2:
	const LENGTH: float = 11.4
	if e.mood == Element.Mood.SWAY:
		var turn: float = deg_to_rad(40.0 + 27.0 * sin(time * 2.6 + float(e.variant)))
		return e.hand + Vector2(-cos(turn), -sin(turn)) * LENGTH
	return e.hand + Vector2(-0.68, -0.733) * LENGTH


func _add_flowers(mode: String, at: float, start: float) -> void:
	match mode:
		"ground":
			_add_flowers_ground(at, _rng_items.randi_range(5, 9))
		"jump":
			_add_flowers_arc(at)
		"fly":
			_add_flowers_path(at + 1.0, y_at(at + 1.0), _speeds[floori(at) & MASK], _speeds[floori(at) & MASK] * slope_at(at + 1.0))
		"bounce":
			for e: Element in elements:
				if e.kind == Element.Kind.AWNING and e.x0 > start and at > e.x0 - 3.0 and at < e.x1 + 3.0:
					var x: float = (e.x0 + e.x1) * 0.5
					_add_flowers_path(x, e.awning_y(x), _speeds[floori(x) & MASK], -_tuning.awning_bounce)
					break
		"over":
			_add_flowers_arc(at - _speeds[floori(at) & MASK] * 0.42)
		"rope", "wall", "roof":
			var wanted: Element.Kind = Element.Kind.ROPE if mode == "rope" else Element.Kind.WALL if mode == "wall" else Element.Kind.ROOF
			for i: int in range(elements.size() - 1, -1, -1):
				var e: Element = elements[i]
				if e.x0 < start - 12.0:
					break
				if e.kind == wanted and e.touch == 0.0:
					e.touch = 1.0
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
	_add_flowers_path(at, y_at(at), vx, vy)


## Flowers along a flight that starts here with this speed.
func _add_flowers_path(at: float, y: float, vx: float, vy: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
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
	var is_rope: bool = line.kind != Element.Kind.WALL
	while x < line.x1 - 4.0 and points.size() < 14:
		var y: float = line.line_y(x, _tuning.rope_sag) - 0.95 if is_rope else y_at(x) - 4.4
		points.append(Vector2(x, y))
		x += 2.8
	_finish_flowers(points)
