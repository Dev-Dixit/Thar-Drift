class_name RunStats
extends RefCounted
## Counters for one run. Goals read them by name, so names are part of the
## goals.json format.

var distance: float = 0.0
var score: int = 0
var flowers: int = 0
var flower_row: int = 0
var flips: int = 0
var best_flip: int = 0
var doubles: int = 0
var triples: int = 0
var ropes: int = 0
var rope_metres: float = 0.0
var walls: int = 0
var wall_metres: float = 0.0
var awnings: int = 0
var ravines: int = 0
var pots: int = 0
var rocks_broken: int = 0
var perfects: int = 0
var perfect_row: int = 0
var glides: int = 0
var glide_seconds: float = 0.0
var best_ribbons: int = 0
var best_chain: int = 0
var best_chain_name: String = ""
var escapes: int = 0
var storm_metres: float = 0.0
var rain_metres: float = 0.0
var night_metres: float = 0.0
var water_metres: float = 0.0
var top_speed: float = 0.0
var regions_seen: int = 0
var jumps: int = 0
var big_airs: int = 0
var near_misses: int = 0
var sloppies: int = 0
var roofs: int = 0
var roof_metres: float = 0.0
var beams: int = 0
var carts: int = 0
var crumbles: int = 0
var cuts: int = 0
var snaps: int = 0
var duels_won: int = 0
var ribbons_spent: int = 0
## Every different set of tricks finished in one chain, as bit masks.
var chain_masks: Dictionary = {}
var _perfect_now: int = 0


func count_perfect(perfect: bool) -> void:
	if perfect:
		perfects += 1
		_perfect_now += 1
		perfect_row = maxi(perfect_row, _perfect_now)
	else:
		_perfect_now = 0


func add_chain_mask(mask: int) -> void:
	chain_masks[mask] = true


func has_chain(mask: int) -> bool:
	for m: int in chain_masks:
		if m & mask == mask:
			return true
	return false
