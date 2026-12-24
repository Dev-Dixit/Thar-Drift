class_name Element
extends RefCounted
## One thing in the world: an obstacle, something to ride, or a line of flowers.

enum Kind { ROCK, POT, RAVINE, ROPE, WALL, AWNING, WATER, FLOWERS, POST }

const SCORABLE_NAMES: PackedStringArray = [
	"rock", "pot", "ravine", "rope", "wall", "awning", "water", "flowers", "post",
]

var id: int = 0
var kind: Kind = Kind.ROCK
var x0: float = 0.0
var x1: float = 0.0
var y0: float = 0.0
var y1: float = 0.0
## Height in metres above the ground: rock size, wall height, awning height.
var h: float = 1.0
var variant: int = 0
var used: bool = false
var broken: bool = false
## Rope: y of every pole top. Flowers: unused.
var poles: PackedFloat64Array = PackedFloat64Array()
## Rope: how strongly it is pulled down by the rider, 0 to 1, and where.
var load_amount: float = 0.0
var load_x: float = 0.0
## Awning: time since it was last bounced on.
var bounce_age: float = 99.0
var points: PackedVector2Array = PackedVector2Array()
var taken: PackedByteArray = PackedByteArray()


## True for things the player must react to.
func is_hazard() -> bool:
	return kind == Kind.ROCK or kind == Kind.POT or kind == Kind.RAVINE


## Height of the rope line at x, including the dip under the rider.
func rope_y(x: float, sag: float) -> float:
	var spans: int = poles.size() - 1
	var span_len: float = (x1 - x0) / float(spans)
	var f: float = clampf((x - x0) / span_len, 0.0, float(spans) - 0.0001)
	var i: int = floori(f)
	var t: float = f - float(i)
	var y: float = lerpf(poles[i], poles[i + 1], t) + sag * 2.4 * t * (1.0 - t)
	if load_amount > 0.0:
		var lf: float = (load_x - x0) / span_len
		if floori(lf) == i:
			var lt: float = clampf(lf - float(i), 0.001, 0.999)
			var shape: float = t / lt if t < lt else (1.0 - t) / (1.0 - lt)
			y += sag * load_amount * 4.0 * lt * (1.0 - lt) * shape
	return y


func awning_y(x: float) -> float:
	return lerpf(y0, y1, clampf((x - x0) / (x1 - x0), 0.0, 1.0))
