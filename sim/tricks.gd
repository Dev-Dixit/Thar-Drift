class_name Tricks
extends RefCounted
## The kite as combo meter: every trick ties a ribbon to its tail. Landing
## cleanly banks the points; the ribbons then fade one by one.

enum Trick { FLIP, DOUBLE, TRIPLE, ROPE, WALL, AWNING, RAVINE, POT, ROCK, GLIDE, PERFECT, ROOF, CART, CRUMBLE, NEAR, CUT, CAMEL }

const POINTS: PackedInt32Array = [100, 220, 500, 60, 80, 60, 90, 60, 40, 60, 60, 70, 80, 70, 50, 300, 50]
const MAX_RIBBONS: int = 8

var ribbons: int = 0
## Points waiting to be banked in this chain.
var pending: int = 0
var chain_mask: int = 0
var chain_total: int = 0
var last_trick: int = -1
## Kite charge from 0 to 1. At 1 it can carry Mira.
var charge: float = 0.0
var fade_timer: float = 0.0
## How often a chain was banked, and whether the last time was perfect.
var banks: int = 0
var added: int = 0
var last_perfect: bool = false
var _tuning: Tuning
var _events: SimEvents
var _stats: RunStats


func _init(tuning: Tuning, events: SimEvents, stats: RunStats) -> void:
	_tuning = tuning
	_events = events
	_stats = stats


func add(trick: Trick, extra: float = 0.0) -> void:
	ribbons += 1
	added += 1
	last_trick = trick
	pending += POINTS[trick] + int(extra)
	chain_mask |= 1 << trick
	_stats.best_ribbons = maxi(_stats.best_ribbons, ribbons)
	add_charge(_tuning.charge_trick)
	_events.add(SimEvents.Type.RIBBON, float(ribbons))


## Points without a ribbon: for near misses and broken things.
func add_bonus(trick: Trick) -> void:
	last_trick = trick
	pending += POINTS[trick]
	chain_mask |= 1 << trick


## What this chain is worth if she lands now. Lost in a crash.
func at_stake() -> int:
	return pending * maxi(mini(ribbons, MAX_RIBBONS), 1)


## Pays with ribbons. Returns false, and takes nothing, if there are too few.
func spend(amount: int) -> bool:
	if ribbons < amount:
		return false
	ribbons = mini(ribbons, MAX_RIBBONS) - amount
	fade_timer = 0.0
	_stats.ribbons_spent += amount
	_events.add(SimEvents.Type.SPEND, float(amount))
	return true


func add_points(points: float) -> void:
	pending += int(points)


func add_charge(amount: float) -> void:
	if charge < 1.0:
		charge = minf(charge + amount, 1.0)
		if charge >= 1.0:
			_events.add(SimEvents.Type.KITE_FULL)


func bank(perfect: bool) -> void:
	banks += 1
	last_perfect = perfect
	if perfect:
		pending += POINTS[Trick.PERFECT]
	var gained: int = at_stake()
	pending = 0
	chain_total += gained
	_stats.score += gained
	_stats.add_chain_mask(chain_mask)
	if chain_total > _stats.best_chain:
		_stats.best_chain = chain_total
		_stats.best_chain_name = describe(chain_mask)
	fade_timer = 0.0
	_events.add(SimEvents.Type.BANK, float(gained))


## Ribbons wait until the boost is over, then leave one at a time. On a rope,
## roof or wall the last one stays, so points at stake are not lost up there.
func step(dt: float, resting: bool, stay: int = 0) -> void:
	if ribbons <= stay or not resting:
		return
	fade_timer += dt
	# A long tail is hard to keep: many ribbons leave faster than few.
	if fade_timer >= _tuning.ribbon_fade * (1.0 - 0.05 * float(mini(ribbons, MAX_RIBBONS) - 1)):
		fade_timer = 0.0
		ribbons = mini(ribbons, MAX_RIBBONS) - 1
		if ribbons == 0:
			end_chain()


func end_chain() -> void:
	ribbons = 0
	pending = 0
	chain_mask = 0
	chain_total = 0
	fade_timer = 0.0


static func describe(mask: int) -> String:
	const NAMES: PackedStringArray = [
		"Flip", "Double flip", "Triple flip", "Rope", "Wall", "Awning",
		"Ravine", "Pot", "Rock", "Glide", "Perfect",
		"Rooftop", "Hay cart", "Crumbling ground", "Close call", "Kite cut", "Camel",
	]
	var parts: PackedStringArray = PackedStringArray()
	for i: int in range(NAMES.size() - 1, -1, -1):
		if mask & (1 << i) == 0 or parts.size() >= 2:
			continue
		if i == Trick.FLIP and mask & ((1 << Trick.DOUBLE) | (1 << Trick.TRIPLE)) != 0:
			continue
		if i == Trick.DOUBLE and mask & (1 << Trick.TRIPLE) != 0:
			continue
		parts.append(NAMES[i])
	return " + ".join(parts)
