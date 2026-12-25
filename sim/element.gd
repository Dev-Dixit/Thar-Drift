class_name Element
extends RefCounted
## One thing in the world: an obstacle, something to ride, or a line of flowers.

enum Kind { ROCK, POT, RAVINE, ROPE, WALL, AWNING, WATER, FLOWERS, POST, BEAM, CART, CRUMBLE, ROOF, RIVAL, DUEL, CAMEL, BRIDGE, TUNNEL, MOMENT }
enum Mood { STILL, SWAY, HUNTER }

const SCORABLE_NAMES: PackedStringArray = [
	"rock", "pot", "ravine", "rope", "wall", "awning", "water", "flowers", "post",
	"beam", "cart", "crumble", "roof", "rival", "duel",
	"camel", "bridge", "tunnel", "moment",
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
## Crumbling ground: broken away for good.
var open: bool = false
## Crumbling ground, carts and rivals: seconds since they woke up, else -1.
var clock: float = -1.0
## The second rock of a pair. Both are cleared with one long jump.
var paired: bool = false
## Smallest distance she passed above it, for near misses.
var closest: float = 99.0
## Rival kites: how they move, the kite, and the hand that holds the string.
var mood: Mood = Mood.STILL
var kite: Vector2 = Vector2.ZERO
var last_kite: Vector2 = Vector2.ZERO
var hand: Vector2 = Vector2.ZERO
var touch: float = 0.0
var cut: bool = false
## Which big moment it belongs to, counted from 1. 0 is the open road.
var theme: int = 0


## True for things the player must react to.
func is_hazard() -> bool:
	return needs_jump() or kind == Kind.BEAM


## Dangers whose answer is a jump. A beam wants the opposite.
func needs_jump() -> bool:
	return kind == Kind.ROCK or kind == Kind.POT or kind == Kind.RAVINE or kind == Kind.CART or kind == Kind.CRUMBLE


## A hole in the ground: a ravine, or crumbling ground that has gone.
func is_gap() -> bool:
	return kind == Kind.RAVINE or (kind == Kind.CRUMBLE and open)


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


## The line she rides on: a rope sags, a roof does not.
func line_y(x: float, sag: float) -> float:
	if kind == Kind.CAMEL:
		return awning_y(x)
	return rope_y(x, sag if kind == Kind.ROPE else 0.0)


## Shortest distance from a point to a rival's string.
func string_distance(p: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, kite, hand))


func awning_y(x: float) -> float:
	return lerpf(y0, y1, clampf((x - x0) / (x1 - x0), 0.0, 1.0))
