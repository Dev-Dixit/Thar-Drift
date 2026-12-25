class_name MomentSim
extends RefCounted
## The big moments: rooftops, a storm, a festival, a caravan, a falling bridge
## and a stepwell. The ground marks where one begins and ends; this class keeps
## its rules. Kinds are counted from 0, an element's theme is kind + 1.

const ROOFTOPS: int = 0
const STORM: int = 1
const FESTIVAL: int = 2
const CARAVAN: int = 3
const BRIDGE: int = 4
const WELL: int = 5
const COUNT: int = 6
const NAMES: PackedStringArray = ["rooftops", "storm", "festival", "caravan", "bridge", "well"]

const REWARD: int = 400
const CLEAN_REWARD: int = 400
## Never further behind than this, so the wall is always in the picture.
const STORM_FAR: float = 17.0
const STORM_FROM: float = 34.0
const BREAK_FAR: float = 20.0
## How much slower she glides along in each of them.
const DRAG: PackedFloat32Array = [2.0, 1.25, 1.85, 1.9, 1.45, 1.15]
const PLANK: float = 4.0
## Notes in the tune of the camel bells.
const TUNE: int = 8

## The moment that is on, or -1.
var kind: int = -1
var time: float = 0.0
## Rode it in the best way: off the street, without a broken rock, ...
var clean: bool = true
## Front of the storm wall, or of the planks that have fallen.
var front: float = 0.0
var prev_front: float = 0.0
## The storm stays in the picture a little after it has lost her.
var storm_left: float = 0.0
var marker: Element = null
var bridge: Element = null
var _banks: int = 0
var _added: int = 0
var _start_count: int = 0
var _street: float = 0.0
var _row: int = 0
var _last_roofs: int = 0
var _tuning: Tuning
var _terrain: Terrain
var _events: SimEvents
var _tricks: Tricks
var _stats: RunStats


func _init(tuning: Tuning, terrain: Terrain, events: SimEvents, tricks: Tricks, stats: RunStats) -> void:
	_tuning = tuning
	_terrain = terrain
	_events = events
	_tricks = tricks
	_stats = stats


func is_active() -> bool:
	return kind >= 0


## How far she is through it, 0 to 1.
func progress(x: float) -> float:
	if marker == null or marker.x1 > 1.0e8:
		return 0.0
	return clampf((x - marker.x0) / (marker.x1 - marker.x0), 0.0, 1.0)


func step(dt: float, rider: RiderSim) -> void:
	prev_front = front
	if storm_left > 0.0:
		storm_left -= dt
		front += _tuning.storm_speed * maxf(storm_left / 2.5 - 0.35, 0.0) * dt
	if kind < 0:
		_watch(rider)
		return
	time += dt
	match kind:
		ROOFTOPS:
			_rooftops(dt, rider)
		STORM:
			_storm(dt, rider)
		BRIDGE:
			_bridge(dt, rider)
		WELL:
			clean = clean and _stats.sloppies == _start_count
	if rider.state != RiderSim.State.CRASH and rider.x > marker.x1:
		rider.drag_factor = 1.0
		_finish()


func _watch(rider: RiderSim) -> void:
	if rider.state == RiderSim.State.CRASH:
		return
	for e: Element in _terrain.elements:
		if e.x0 > rider.x:
			return
		if e.kind == Element.Kind.MOMENT and not e.used and rider.x < e.x1:
			e.used = true
			_start(e, rider)
			return


func _start(e: Element, rider: RiderSim) -> void:
	marker = e
	kind = e.variant
	time = 0.0
	clean = true
	_row = 0
	_street = 0.0
	_banks = _tricks.banks
	_added = _tricks.added
	_last_roofs = _stats.roofs + _stats.awnings + _stats.ropes
	bridge = null
	storm_left = 0.0
	rider.drag_factor = DRAG[kind]
	match kind:
		STORM:
			front = rider.x - STORM_FROM
			prev_front = front
			_start_count = _stats.rocks_broken + _stats.pots
			_terrain.pursued = true
		CARAVAN:
			_start_count = _stats.camel_row
			for camel: Element in _terrain.elements:
				if camel.kind == Element.Kind.CAMEL:
					camel.clock = 0.0
		WELL, BRIDGE:
			_start_count = _stats.sloppies
	_events.add(SimEvents.Type.MOMENT_ON, float(kind))


func _finish() -> void:
	_stats.moments += 1
	match kind:
		ROOFTOPS:
			_stats.rooftops += 1
			_stats.rooftops_clean += int(clean)
		STORM:
			clean = _stats.rocks_broken + _stats.pots == _start_count
			_stats.storms += 1
			_stats.storms_clean += int(clean)
			storm_left = 2.5
		FESTIVAL:
			clean = _stats.cuts_in_jump >= 2
			_stats.festivals += 1
		CARAVAN:
			clean = _stats.camel_row >= TUNE
			_stats.caravans += 1
		BRIDGE:
			clean = _stats.sloppies == _start_count
			_stats.bridges += 1
			_stats.bridges_clean += int(clean)
			bridge.touch = 1.0
		WELL:
			_stats.wells += 1
			_stats.wells_clean += int(clean)
	_stats.score += reward()
	_terrain.pursued = false
	_events.add(SimEvents.Type.MOMENT_DONE, float(kind))
	kind = -1


## What the moment that has just ended was worth.
func reward() -> int:
	return REWARD + (CLEAN_REWARD if clean else 0)


## What hunts her gets a little faster the further she has come.
func _later(x: float) -> float:
	return lerpf(0.99, 1.12, Terrain.difficulty(x))


## The high road only counts while she stays off the street.
func _rooftops(dt: float, rider: RiderSim) -> void:
	var now: int = _stats.roofs + _stats.awnings + _stats.ropes
	if now > _last_roofs:
		_row += now - _last_roofs
		_stats.roof_row = maxi(_stats.roof_row, _row)
		_last_roofs = now
	if _row > 0 and rider.is_grounded():
		_street += dt
		if _street > 0.05 and progress(rider.x) < 0.88:
			clean = false
			_row = 0
	elif not rider.is_grounded():
		_street = 0.0


## It is a little faster than she is. Every trick pushes it back, and
## landing it pushes once more.
func _storm(dt: float, rider: RiderSim) -> void:
	var speed: float = _tuning.storm_speed * lerpf(0.86, 1.0, smoothstep(0.0, 7.0, time)) * lerpf(1.0, 1.07, Terrain.difficulty(rider.x))
	if _tricks.banks > _banks:
		_banks = _tricks.banks
		front -= _tuning.storm_shove * (0.9 if _tricks.last_perfect else 0.5)
		_events.add(SimEvents.Type.STORM_BACK)
	if _tricks.added > _added:
		front -= _tuning.storm_shove * 0.5 * float(_tricks.added - _added)
		_added = _tricks.added
	if rider.state == RiderSim.State.CRASH:
		if rider.fall != RiderSim.Fall.STORM:
			front += 9.0 * dt
		return
	if rider.safe_time > 0.0:
		speed = minf(speed, rider.vx)
	# The last metres take it some seconds, so there is always time for a trick.
	speed = minf(speed, rider.vx + lerpf(0.9, 8.0, clampf((rider.x - front - 3.5) / 9.5, 0.0, 1.0)))
	front = maxf(front + speed * dt, rider.x - maxf(STORM_FAR, STORM_FROM - 12.0 * time))
	if front > rider.x - 0.4 and rider.safe_time <= 0.0:
		rider.crash(RiderSim.Fall.STORM)
		front = rider.x - 0.4


## The planks let go one after the other, a little faster all the time.
func _bridge(dt: float, rider: RiderSim) -> void:
	if bridge == null:
		for e: Element in _terrain.elements:
			if e.kind == Element.Kind.BRIDGE and e.x0 > marker.x0:
				bridge = e
				break
		if bridge == null:
			return
		bridge.load_x = bridge.x0
	if rider.x < bridge.x0 + 12.0 or bridge.load_x >= bridge.x1:
		return
	_terrain.pursued = rider.x < bridge.x1
	var before: int = floori(bridge.load_x / PLANK)
	bridge.clock = maxf(bridge.clock, 0.0) + dt
	var speed: float = _tuning.bridge_speed * lerpf(0.8, 1.0, smoothstep(0.0, 8.0, bridge.clock)) * _later(rider.x)
	if rider.state != RiderSim.State.CRASH:
		if rider.safe_time > 0.0:
			speed = minf(speed, rider.vx)
		bridge.load_x = maxf(bridge.load_x, minf(rider.x, bridge.x1) - BREAK_FAR)
	bridge.load_x = minf(bridge.load_x + speed * dt, bridge.x1)
	if floori(bridge.load_x / PLANK) > before:
		_events.add(SimEvents.Type.PLANKS)
