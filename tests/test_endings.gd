extends SceneTree
## After every fall she ends in a pose of her own, and that pose stays alive
## behind the results. Compares the last pose of all 15 falls joint by joint.

const FAR: float = 0.24
## The furthest she may fly up from where she fell, in metres.
const HIGHEST: float = 6.0
## The furthest her hips, neck and head may be drawn from one picture to the next when
## the fall begins, up or down, in metres.
const POP: float = 0.6
var _pop: float = 0.0
var _failed: PackedStringArray = PackedStringArray()


func _init() -> void:
	var tuning: Tuning = Tuning.load_default()
	var land: Terrain = Terrain.new(3, tuning)
	land.ensure(400.0, 0.0)
	var poses: Dictionary = {}
	var sitting: PackedStringArray = PackedStringArray()
	var stillest: float = 9.0
	for reason: int in range(1, RiderSim.Fall.size()):
		for v: int in int(FallBody.VARIANTS.get(reason, 1)):
			var name: String = "%s %d" % [RiderSim.Fall.keys()[reason], v + 1]
			var view: RiderView = _rider(land)
			view.fall.forced = v
			# Four looks at the loop behind the results, and how much she moves.
			var pose: Array[PackedVector2Array] = []
			var moved: float = 0.0
			var before: PackedVector2Array = PackedVector2Array()
			var rider: RiderSim = _fall(view, land, tuning, reason, 90.0)
			var until: int = int(float((FallBody.LENGTHS[reason] as Array)[v]) * 60.0)
			for i: int in until + 180:
				_step(view, rider, reason, i)
				if i < until:
					continue
				var now: PackedVector2Array = _shape(view)
				if not before.is_empty():
					for k: int in now.size():
						moved += now[k].distance_to(before[k]) / float(now.size())
				before = now
				if (i - until) % 45 == 0:
					pose.append(now)
			poses[name] = pose
			stillest = minf(stillest, moved)
			if moved < 0.10:
				_failed.append("%s freezes behind the results" % name)
			if _sits(view, land):
				sitting.append(name)
			view.fall.free()
			view.free()
	var names: Array = poses.keys()
	var closest: float = 99.0
	var pair: String = ""
	var alike: int = 0
	for a: int in names.size():
		for b: int in a:
			var far: float = 0.0
			for one: PackedVector2Array in poses[names[a]] as Array[PackedVector2Array]:
				var nearest: float = 99.0
				for two: PackedVector2Array in poses[names[b]] as Array[PackedVector2Array]:
					var sum: float = 0.0
					for k: int in one.size():
						sum += one[k].distance_to(two[k])
					nearest = minf(nearest, sum / float(one.size()))
				far += nearest * 0.25
			if far < FAR:
				alike += 1
			if far < closest:
				closest = far
				pair = "%s and %s" % [names[a], names[b]]
	if alike > 0:
		_failed.append("%d pairs end alike, the worst are %s (%.2f m)" % [alike, pair, closest])
	if sitting.size() > 3:
		_failed.append("%d falls end sitting" % sitting.size())
	var thrown: float = _thrown(land, tuning)
	if thrown > HIGHEST:
		_failed.append("a head first landing throws her %.1f m up" % thrown)
	if _pop > POP:
		_failed.append("she pops %.2f m out of the sand between two pictures" % _pop)
	var twice: int = _twice(land, tuning)
	if twice > 0:
		_failed.append("the same ending came twice in a row %d times" % twice)
	var words: String = "%d last poses, the two most alike are %s (%.2f m apart, %.2f needed), %d sit (3 allowed), the stillest moves %.2f m in 3 s, same ending twice in a row: %d of 160, head first she flies %.1f m up at most (%.0f allowed) and her trunk moves %.2f m between two pictures (%.1f allowed)" % [names.size(), pair, closest, FAR, sitting.size(), stillest, twice, thrown, HIGHEST, _pop, POP]
	if _failed.is_empty():
		print("PASS endings | " + words)
	else:
		print("FAIL endings | %s; %s" % ["; ".join(_failed), words])
	quit(0 if _failed.is_empty() else 1)


## She comes down in every position, also on her head. How far up she flies
## after that. Pushed out of the sand joint by joint it was over 100 metres.
func _thrown(land: Terrain, tuning: Tuning) -> float:
	var worst: float = 0.0
	for reason: int in range(1, RiderSim.Fall.size()):
		if reason == RiderSim.Fall.RAVINE:
			continue
		for v: int in int(FallBody.VARIANTS.get(reason, 1)):
			for turn: int in 8:
				var view: RiderView = _rider(land)
				view.fall.forced = v
				var rider: RiderSim = _fall(view, land, tuning, reason, 90.0 + 4.0 * float(turn), TAU * float(turn) / 8.0)
				var from: float = rider.y
				var drawn: PackedVector2Array = view.joints.duplicate()
				for i: int in 300:
					_step(view, rider, reason, i)
					if i < 15:
						# Hands and feet swing fast on their own, her trunk must not.
						for k: int in [FallBody.Joint.HIP, FallBody.Joint.NECK, FallBody.Joint.HEAD] as Array[int]:
							_pop = maxf(_pop, absf(view.joints[k].y - drawn[k].y))
						drawn = view.joints.duplicate()
					worst = maxf(worst, from - view.fall.p[FallBody.Joint.HIP].y)
				view.fall.free()
				view.free()
	return worst


## Many falls with the same body, as in the game: runs of one reason and mixes.
func _twice(land: Terrain, tuning: Tuning) -> int:
	var view: RiderView = _rider(land)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var last: PackedVector2Array = PackedVector2Array()
	var count: int = 0
	var reason: int = 1
	for turn: int in 161:
		if turn % 3 == 0:
			reason = rng.randi_range(1, RiderSim.Fall.size() - 1)
		view.fall.seed_value = turn
		var rider: RiderSim = _fall(view, land, tuning, reason, 90.0 + float(turn % 7) * 3.0)
		for i: int in 300:
			_step(view, rider, reason, i)
		var now: PackedVector2Array = _shape(view)
		if not last.is_empty():
			var sum: float = 0.0
			for k: int in now.size():
				sum += now[k].distance_to(last[k])
			count += int(sum / float(now.size()) < 0.10)
		last = now
		view.fall.end()
	view.fall.free()
	view.free()
	return count


func _rider(land: Terrain) -> RiderView:
	var view: RiderView = RiderView.new()
	view.wear(Content.read("res://content/riders.json")["riders"][0])
	view.fall = FallBody.new()
	view.fall.terrain = land
	view.terrain = land
	return view


func _fall(view: RiderView, land: Terrain, tuning: Tuning, reason: int, place: float, angle: float = 0.0) -> RiderSim:
	var events: SimEvents = SimEvents.new()
	var stats: RunStats = RunStats.new()
	var rider: RiderSim = RiderSim.new(tuning, land, events, Tricks.new(tuning, events, stats), stats)
	rider.x = place
	rider.vx = 20.0
	rider.speed = 20.0
	rider.y = land.y_at(place) - (1.5 if reason == RiderSim.Fall.BEAM else 0.0)
	# Only in the air can she be the wrong way up.
	rider.state = RiderSim.State.GROUND if angle == 0.0 else RiderSim.State.AIR
	for i: int in 10:
		view.update(1.0 / 60.0, rider, Vector2(rider.x, rider.y), angle, false)
	rider.crash(reason as RiderSim.Fall)
	return rider


func _step(view: RiderView, rider: RiderSim, reason: int, i: int) -> void:
	if i < 60:
		rider.step(1.0 / 120.0, false, false, false)
		rider.step(1.0 / 120.0, false, false, false)
		rider.fall = reason as RiderSim.Fall
	view.update(1.0 / 60.0, rider, Vector2(rider.x, rider.y), rider.angle, false)


## Her joints seen from her hips, without the lean of the hill.
func _shape(view: RiderView) -> PackedVector2Array:
	var shape: PackedVector2Array = PackedVector2Array()
	for k: int in range(1, FallBody.BODY):
		shape.append(view.fall.p[k] - view.fall.p[FallBody.Joint.HIP])
	return shape


## Hips on the sand, back upright, feet in front.
func _sits(view: RiderView, land: Terrain) -> bool:
	var p: PackedVector2Array = view.fall.p
	var hip: Vector2 = p[FallBody.Joint.HIP]
	var back: Vector2 = p[FallBody.Joint.NECK] - hip
	return land.y_at(hip.x) - hip.y < 0.75 and absf(back.angle() + PI * 0.5) < 0.75 and p[FallBody.Joint.FOOT_F].x > hip.x + 0.3
