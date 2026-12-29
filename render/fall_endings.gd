class_name FallEndings
extends RefCounted
## How every fall ends. Fifteen last poses, each with a small loop that goes on
## behind the results. The plays in fall_body.gd hand over to these when their
## own joke is told.

enum End { CHIN, ANGEL, BURIED, ASLEEP, RAFT, FETCH, HAT, CRAWL, CURTSY, HAMMOCK, LADY, HANG, TUG, HUG, DUST }

## For every reason: variation, ending, the second it takes over and the second
## the results may come. The first ones belong to the variations, those after
## them only step in when the same ending would come twice in a row.
const CHOICES: Dictionary = {
	RiderSim.Fall.LANDING: [[0, End.CHIN, 2.95, 3.9], [1, End.ANGEL, 2.70, 3.9], [2, End.BURIED, 1.90, 3.3], [2, End.DUST, 3.05, 4.2]],
	RiderSim.Fall.ROCK: [[0, End.ASLEEP, 2.75, 4.0], [1, End.RAFT, 2.80, 3.8], [2, End.FETCH, 2.30, 4.1]],
	RiderSim.Fall.POT: [[0, End.HAT, 2.85, 3.9], [1, End.CRAWL, 3.10, 4.2], [2, End.CURTSY, 2.40, 3.7]],
	RiderSim.Fall.RAVINE: [[0, End.HANG, 2.60, 3.8], [0, End.DUST, 2.85, 4.1]],
	RiderSim.Fall.CAUGHT: [[0, End.TUG, 2.90, 4.1], [1, End.HUG, 2.60, 3.8]],
	RiderSim.Fall.BEAM: [[0, End.LADY, 3.05, 4.0], [0, End.CHIN, 3.05, 4.0]],
	RiderSim.Fall.CART: [[0, End.HAMMOCK, 2.85, 3.8], [0, End.BURIED, 1.40, 3.3]],
	RiderSim.Fall.STORM: [[0, End.DUST, 3.45, 4.3], [0, End.CURTSY, 3.45, 4.5]],
}


## The choice for this fall: never the ending that was seen last.
static func choose(reason: int, wish: int, last: int) -> Array:
	var all: Array = CHOICES.get(reason, CHOICES[RiderSim.Fall.LANDING])
	for k: int in all.size():
		var choice: Array = all[(wish + k) % all.size()]
		if choice[1] != last:
			return choice
	return all[0]


## One step of the last pose, s seconds after it began.
static func play(b: FallBody, view: RiderView, s: float) -> void:
	var grow: float = smoothstep(0.0, 0.45, s)
	b._grip = 0.9
	b.gaze = FallBody.PLAYER
	match b.ending:
		End.CHIN:
			_chin(b, view, s, grow)
		End.ANGEL:
			_angel(b, view, s, grow)
		End.BURIED:
			_buried(b, s)
		End.ASLEEP:
			_asleep(b, view, s, grow)
		End.RAFT:
			_raft(b, view, s, grow)
		End.FETCH:
			_fetch(b, view, s, grow)
		End.HAT:
			_hat(b, view, s)
		End.CRAWL:
			_crawl(b, view, s, grow)
		End.CURTSY:
			_curtsy(b, view, s, grow)
		End.HAMMOCK:
			_hammock(b, view, s, grow)
		End.LADY:
			_lady(b, view, s)
		End.HANG:
			_hang(b, view, s)
		End.TUG:
			_tug(b, view, s, grow)
		End.HUG:
			_hug(b, view, s, grow)
		End.DUST:
			_dust(b, view, s, grow)


## Hips at this height above the sand, in figure units.
static func _hip(b: FallBody, x: float, high: float, strength: float) -> void:
	b._pull(FallBody.Joint.HIP, Vector2(x, b.terrain.y_at(x) - high * b._z), strength)


## A place on the sand next to her, seen from her hip, for a foot.
static func _step(b: FallBody, x: float, lift: float) -> Vector2:
	return (Vector2(x, b.terrain.y_at(x) - (0.088 + lift) * b._z) - b.p[FallBody.Joint.HIP]) / b._z


## Standing with her feet exactly where they are wanted.
static func _on_feet(b: FallBody, x: float, high: float, back: float, front: float, lift_b: float, lift_f: float, lean: float, nod: float, hand_b: Vector2, hand_f: Vector2, strength: float) -> void:
	var legs: float = b._long[0] + b._long[1] + 0.088
	_hip(b, x, legs * high, strength)
	b._pose(0.0, lean, nod, _step(b, x + back * b._z, lift_b), _step(b, x + front * b._z, lift_f), hand_b, hand_f, strength)
	b._rest_still(strength)


## On her front, chin in her hands, feet swinging as if this was the beach.
static func _chin(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	var lie: float = b._slope(b.p[0].x) + PI * 0.5
	var swing: float = 0.26 * sin(s * 5.2)
	b._pose(lie, -0.72, -0.55 + 0.10 * sin(s * 2.1), Vector2(-0.52 + swing, 0.66), Vector2(-0.52 - swing, 0.62), Vector2(0.34, -0.20), Vector2(0.38, -0.22), 0.05 + 0.05 * grow)
	b._lie_down(0.26)
	b._rest_still(0.06)
	view.feel(RiderView.Mood.PROUD, 0.2)


## Flat on her back. Arms and legs sweep: a sand angel.
static func _angel(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	var lie: float = b._slope(b.p[0].x) - PI * 0.5
	var wave: float = 0.5 - 0.5 * cos(s * 2.8)
	var arm: float = lerpf(0.45, 2.85, wave)
	b._pose(lie, 0.0, -0.05, Vector2(0.05 + 0.10 * wave, 1.02), Vector2(0.08 + 0.52 * wave, 0.94), Vector2(sin(arm - 0.25), cos(arm - 0.25)) * 0.62, Vector2(sin(arm), cos(arm)) * 0.64, 0.05 + 0.07 * grow)
	b._lie_down(0.20)
	b._rest_still(0.05)
	view.feel(RiderView.Mood.DELIGHTED, 0.2)
	if (wave > 0.97 or wave < 0.03) and int(b.clock * 120.0) % 10 == 0:
		b.sand.emit(b.p[FallBody.Joint.HAND_F], 2, 1.6)


## Head still in the sand (or the hay). The legs kick, rest, and kick again.
static func _buried(b: FallBody, s: float) -> void:
	var bout: float = smoothstep(-0.25, 0.25, sin(s * 1.9 + 0.6))
	var kick: float = sin(s * 12.0) * bout
	var hay: bool = b.reason == RiderSim.Fall.CART
	var root: Vector2 = Vector2(b._spot if hay else b._x0, 0.0)
	root.y = b.terrain.y_at(root.x)
	b._free = 1.0
	if hay:
		b._pull(FallBody.Joint.HIP, root + Vector2(0.03 * kick, -1.02 * b._z), 0.25)
	else:
		b._pull(FallBody.Joint.HEAD, root + Vector2(0, 0.10), 0.30)
		b._pull(FallBody.Joint.NECK, root + Vector2(0.0, -0.14), 0.30)
		b._pull(FallBody.Joint.HIP, root + Vector2(0.05 * kick, -0.14 - b._long[2] * b._z), 0.20)
	# At rest one foot scratches the other leg.
	var itch: float = (1.0 - bout) * (0.10 * sin(s * 17.0))
	b._pose(PI, 0.0, 0.0, Vector2(-0.10 + 0.34 * kick, 0.96), Vector2(0.16 - 0.34 * kick, 0.92).lerp(Vector2(0.12, 0.66 + itch), 1.0 - bout), Vector2(-0.36, -0.10), Vector2(0.38, -0.12), 0.12)
	if not hay:
		b._pull(FallBody.Joint.HAND_B, root + Vector2(-0.42, -0.06), 0.2)
		b._pull(FallBody.Joint.HAND_F, root + Vector2(0.42, -0.06), 0.2)
	b._rest_still(0.05)


## Enough for today: flat on the board, one knee up, fast asleep.
static func _asleep(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	if b._once(11, 0.0):
		b._x0 = b.p[0].x
	var x: float = b._x0
	var breath: float = sin(s * 2.4)
	var slope: float = b._slope(x)
	b._place_board(Vector2(x - 0.25, b.terrain.y_at(x - 0.25) - 0.09), slope, 0.20 * grow)
	b._pull(FallBody.Joint.HIP, Vector2(x, b.terrain.y_at(x) - 0.13 - FallBody.RADIUS[0] * b._z), 0.14)
	# Down she sinks, one knee up, one arm hangs over the side.
	b._pose(slope - PI * 0.5 * smoothstep(0.0, 0.7, s), 0.06 + 0.04 * breath, -0.16 + 0.07 * breath, Vector2(0.12 + 0.07 * breath, 0.62 + 0.05 * sin(s * 1.2)), Vector2(0.05, 1.03), Vector2(-0.10, -0.60), Vector2(0.27 + 0.09 * breath, 0.42 - 0.05 * breath), 0.05 + 0.08 * grow)
	b._rest_still(0.10)
	view.feel(RiderView.Mood.DIZZY if s < 0.3 else RiderView.Mood.CALM, 0.2)
	if s > 0.4:
		view.doze()


## Sitting on the board that knocked her over, knees up, sulking. It rocks.
static func _raft(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	var x: float = b._x0 + 0.85 + 0.16 * sin(s * 2.0)
	var tip: float = 0.09 * sin(s * 2.0 + 1.2) * grow
	b._place_board(Vector2(x, b.terrain.y_at(x) - 0.08), b._slope(x) + tip, 0.3)
	var seat: float = x - 0.30
	b._pull(FallBody.Joint.HIP, Vector2(seat, b.terrain.y_at(seat) - 0.14 - FallBody.RADIUS[0] * b._z), 0.16)
	b._pose(b._slope(seat) * 0.6 + tip, 0.30, 0.22 + 0.06 * sin(s * 1.3), Vector2(0.60, 0.17), Vector2(0.50, 0.17), Vector2(0.52, 0.30), Vector2(0.46, 0.34), 0.05 + 0.08 * grow)
	b._rest_still(0.10)
	view.feel(RiderView.Mood.ANNOYED, 0.2)


## The board has its own plans. She walks after it, and it always slips away.
static func _fetch(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	var walk: float = 2.3 * smoothstep(0.35, 1.7, s)
	var x: float = b._x1 + walk
	var turn: float = fposmod(s - 1.7, 2.3) if s > 1.7 else 0.0
	# Nearly, nearly... and off it goes, and comes sliding back.
	var slip: float = smoothstep(1.0, 1.2, turn) * (1.0 - smoothstep(1.35, 2.3, turn))
	var on: float = smoothstep(0.35, 0.5, s) * (1.0 - smoothstep(1.55, 1.75, s))
	var cycle: float = s * 10.0
	var reach: float = smoothstep(0.1, 0.95, turn) * (1.0 - smoothstep(1.2, 1.6, turn)) if s > 1.7 else 0.35 * on
	var bx: float = b._x1 + 1.05 * b._z + 2.75 * smoothstep(0.0, 1.5, s) + 0.55 * slip
	b._place_board(Vector2(bx, b.terrain.y_at(bx) - 0.09), b._slope(bx), 0.30)
	_on_feet(b, x, 0.93 - 0.16 * reach, -0.34 + 0.40 * sin(cycle) * on, 0.36 - 0.40 * sin(cycle) * on, 0.16 * maxf(cos(cycle), 0.0) * on, 0.16 * maxf(-cos(cycle), 0.0) * on + 0.10 * slip,
		0.30 + 0.50 * reach, 0.15, Vector2(-0.42, 0.34), Vector2(0.52, 0.28).lerp(Vector2(0.60, 0.26), reach), 0.05 + 0.09 * grow)
	b.gaze = Vector2(1.0, 0.7) if slip < 0.2 or turn < 1.0 else FallBody.PLAYER
	view.feel(RiderView.Mood.FOCUSED if slip < 0.2 else RiderView.Mood.ANNOYED, 0.2)
	if slip > 0.2 and turn < 1.25 and int(b.clock * 120.0) % 6 == 0:
		b.sand.emit(Vector2(bx - 0.8, b.terrain.y_at(bx - 0.8)), 2, 2.0)


## She greets everyone with the pot, like a gentleman with his hat.
static func _hat(b: FallBody, view: RiderView, s: float) -> void:
	var bow: float = (0.5 - 0.5 * cos(s * 2.6)) * smoothstep(0.1, 0.5, s)
	b._stand(b._x0, 0.05 + 0.05 * bow, 0.0 + 0.24 * bow, 0.12 * bow, Vector2(-0.16, -0.66 + 0.16 * bow), Vector2(0.24, -0.66 + 0.16 * bow), 0.14)
	view.feel(RiderView.Mood.DELIGHTED, 0.2)


## On all fours with the pot over her eyes, patting the sand for the way home.
static func _crawl(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	if b._once(11, 0.0):
		b._x0 = b.p[0].x
	var pat: float = maxf(sin(s * 6.5), 0.0)
	var x: float = b._x0 + 0.35 * sin(s * 0.9)
	_hip(b, x, 0.66, 0.05 + 0.09 * grow)
	b._pose(b._slope(x) + PI * 0.5, -0.05, 0.10 + 0.10 * sin(s * 3.2), Vector2(0.52, 0.52), Vector2(0.52, 0.40), Vector2(0.60, 0.05), Vector2(0.50 - 0.22 * pat, -0.40), 0.04 + 0.08 * grow)
	b._rest_still(0.10)
	view.feel(RiderView.Mood.ANNOYED, 0.2)


## A deep curtsy for the audience.
static func _curtsy(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	if b._once(11, 0.0):
		b._x0 = b.p[0].x
	var dip: float = 0.55 + 0.45 * sin(s * 2.4)
	_on_feet(b, b._x0, 0.80 - 0.26 * dip, -0.66, 0.22, 0.0, 0.0, 0.16 + 0.34 * dip, 0.10 + 0.20 * dip, Vector2(-0.62, -0.10 - 0.18 * dip), Vector2(0.62, -0.02 - 0.22 * dip), 0.05 + 0.09 * grow)
	view.feel(RiderView.Mood.PROUD, 0.2)


## The hay is the best bed in the desert. Hands behind her head, toes wiggling.
static func _hammock(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	var hill: Vector2 = Vector2(b._spot, b.terrain.y_at(b._spot))
	b._free = 1.0
	b._pull(FallBody.Joint.HIP, hill + Vector2(0.10, -0.62 * b._z), 0.16)
	var toe: float = 0.09 * sin(s * 5.0)
	b._pose(b._slope(b._spot) - 0.62, 0.0, 0.18 + 0.05 * sin(s * 2.5), Vector2(1.00, 0.06 + toe), Vector2(0.92, -0.18 - toe), Vector2(-0.24, -0.26), Vector2(-0.10, -0.34), 0.04 + 0.09 * grow)
	b._rest_still(0.10)
	view.feel(RiderView.Mood.PROUD, 0.2)


## Propped up on one elbow, legs crossed, a foot bobbing, as if that had been
## the plan.
static func _lady(b: FallBody, view: RiderView, s: float) -> void:
	if b._once(11, 0.0):
		b._x0 = b.p[0].x
	var turn: float = smoothstep(0.0, 0.65, s)
	var bob: float = 0.12 * sin(s * 4.2)
	var x: float = b._x0
	b._pull(FallBody.Joint.HIP, Vector2(x, b.terrain.y_at(x) - (FallBody.RADIUS[0] + 0.25 * sin(turn * PI)) * b._z), 0.14)
	# Over she rolls, props herself up on an elbow and crosses her legs.
	b._pose(b._slope(x) + PI * (0.5 - turn), 0.62 * turn, -0.10, Vector2(0.62, 0.52), Vector2(0.86 + 0.5 * bob, 0.42 + bob), Vector2(-0.34, 0.36), Vector2(-0.02, -0.34), 0.06 + 0.07 * turn)
	b._rest_still(0.09)
	view.feel(RiderView.Mood.DIZZY if s < 0.4 else RiderView.Mood.PROUD, 0.2)


## The kite holds her, her toes just reach the sand, and she swings.
static func _hang(b: FallBody, view: RiderView, s: float) -> void:
	var on: float = smoothstep(0.0, 0.5, s)
	var swing: float = sin(s * 2.7 + 0.6)
	var x: float = b._edge + 0.35 * swing * on
	# Both legs swing like the clapper of a bell. The hips are just as high as
	# it takes for the toes to brush over the sand.
	var turn: float = 0.45 + 0.60 * swing
	var legs: float = (b._long[0] + b._long[1]) * 0.98
	var toe: float = x + sin(turn) * legs * b._z
	var high: float = b.terrain.y_at(toe) - (0.10 + cos(turn) * legs) * b._z
	high = minf(high, b.terrain.y_at(x) - 0.62 * b._z)
	b._free = 1.0 if s < 0.28 else 0.0
	b._turn_upright(PI * 0.5 - turn, 0.08)
	b._pull(FallBody.Joint.NECK, Vector2(x + 0.16 * swing, high - b._long[2] * 0.97 * b._z), 0.05 + 0.15 * on)
	b._pull(FallBody.Joint.HIP, Vector2(x, high), 0.05 + 0.13 * on)
	b._pose(0.0, 0.24 * swing - 0.10, -0.30, Vector2(sin(turn - 0.12), cos(turn - 0.12)) * legs * 0.94, Vector2(sin(turn), cos(turn)) * legs, Vector2(-0.03, -0.67), Vector2(0.42 + 0.10 * swing, 0.24), 0.05 + 0.15 * on)
	b._rest_still(lerpf(0.30, 0.06, on))
	b.kite_lift = on
	view.feel(RiderView.Mood.CALM if swing > -0.6 else RiderView.Mood.SCARED, 0.2)


## The camel still sits on the scarf. She pulls with all she has and stays
## exactly where she is.
static func _tug(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	var heave: float = sin(s * 3.0)
	var x: float = b._x0 + lerpf(-0.4, 0.95, smoothstep(0.0, 0.7, s)) + 0.10 * heave * grow
	var run: float = s * 11.0
	b.camel_sits = 1.0
	_on_feet(b, x, 0.74, -0.74 + 0.22 * sin(run), -0.62 - 0.22 * sin(run), 0.10 * maxf(cos(run), 0.0), 0.10 * maxf(-cos(run), 0.0), 0.92 + 0.08 * heave, -0.55, Vector2(0.50, -0.20), Vector2(0.62, -0.06 + 0.08 * heave), 0.05 + 0.13 * grow)
	view.feel(RiderView.Mood.ANNOYED, 0.2)
	if s > 0.6 and int(b.clock * 120.0) % 20 == 0:
		b.sand.emit(b.p[FallBody.Joint.FOOT_B], 2, 1.8)


## New friends: arms round the camel's neck, one foot in the air.
static func _hug(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	if b._once(11, 0.0):
		b._x0 = b.p[0].x
	var sway: float = 0.06 * sin(s * 2.2)
	b.camel_x = b._x0 - (2.35 + 0.70 * grow) * b._z
	b.camel_reach = lerpf(1.0, 0.86 + 0.40 * clampf(b.terrain.slope_at(b._x0), -0.3, 0.6), grow) + 0.04 * sin(s * 2.2)
	var up: float = smoothstep(0.6, 1.0, s)
	_on_feet(b, b._x0 - 0.05, 0.97, -0.10 - 0.40 * up, 0.06, 0.52 * up, 0.0, -0.20 + sway, -0.35, Vector2(-0.62, -0.20), Vector2(-0.60, 0.10), 0.05 + 0.11 * grow)
	view.feel(RiderView.Mood.DELIGHTED, 0.2)


## Sand everywhere: trousers, sleeves, trousers again.
static func _dust(b: FallBody, view: RiderView, s: float, grow: float) -> void:
	if b._once(11, 0.0):
		b._x0 = b.p[0].x
	var knees: float = smoothstep(-0.85, -0.55, sin(s * 1.5 + 0.4))
	var swipe: float = sin(s * 13.0)
	# Bent down to her knees with both hands, then up to brush her sleeve.
	_on_feet(b, b._x0, 0.90 + 0.05 * (1.0 - knees), -0.16, 0.20, 0.0, 0.0, 0.10 + 1.02 * knees, 0.25 + 0.25 * knees, Vector2(-0.02, 0.62).lerp(Vector2(0.02, 0.62 + 0.07 * swipe), knees), Vector2(0.16 + 0.05 * swipe, 0.22).lerp(Vector2(0.22, 0.58 - 0.08 * swipe), knees), 0.05 + 0.10 * grow)
	view.feel(RiderView.Mood.ANNOYED if knees > 0.5 else RiderView.Mood.CALM, 0.2)
	if swipe > 0.9 and int(b.clock * 120.0) % 5 == 0:
		b.sand.emit(b.p[FallBody.Joint.HAND_F], 2, 1.3)
