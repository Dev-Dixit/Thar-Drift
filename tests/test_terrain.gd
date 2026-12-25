extends Check
## 200 seeds of 10,000 m each, split over processes with --from and --to.

const LENGTH: int = 10000


func _initialize() -> void:
	var tuning: Tuning = Tuning.load_default()
	var camera: CameraRig = CameraRig.new(tuning)
	var bend: float = 0.0
	var lip_bend: float = 0.0
	var joint: float = 0.0
	var fall_low: float = 1.0
	var fall_high: float = 0.0
	var gap: float = 1.0e9
	var first: float = 1.0e9
	var hidden: int = 0
	var unmarked: int = 0
	var hazards: int = 0
	var from: int = arg("from", "0").to_int()
	var to: int = arg("to", "200").to_int()
	for s: int in range(from, to):
		var terrain: Terrain = Terrain.new(s, tuning)
		var y0: float = terrain.y_at(0.0)
		var last_end: float = -1.0e9
		var last_id: int = 0
		var prev_slope: float = terrain.grid_slope(0)
		for x: int in range(1, LENGTH + 1):
			if x % 100 == 1:
				terrain.ensure(float(x) + 300.0, float(x) - 60.0)
				for e: Element in terrain.elements:
					if e.id <= last_id or e.x0 > float(x) + 100.0 or not e.is_hazard():
						continue
					last_id = e.id
					hazards += 1
					first = minf(first, e.x0)
					if not e.paired:
						gap = minf(gap, e.x0 - last_end)
					last_end = e.x1
					hidden += _hidden(camera, terrain, e, tuning)
				# The height curve itself must have no corner where two grid cells meet.
				var node: float = float(x + 40)
				var before: float = (terrain.y_at(node) - terrain.y_at(node - 0.01)) / 0.01
				var after: float = (terrain.y_at(node + 0.01) - terrain.y_at(node)) / 0.01
				joint = maxf(joint, absf(after - before))
			var slope: float = terrain.grid_slope(x)
			if _on_lip(terrain, float(x)):
				lip_bend = maxf(lip_bend, absf(slope - prev_slope))
			else:
				bend = maxf(bend, absf(slope - prev_slope))
			prev_slope = slope
		var fall: float = (terrain.y_at(float(LENGTH)) - y0) / float(LENGTH)
		fall_low = minf(fall_low, fall)
		fall_high = maxf(fall_high, fall)
	var gap_time: float = gap / tuning.speed_max
	report("terrain corners", bend < 0.14 and lip_bend <= 0.22 and joint < 0.01, "sharpest bend %.3f per metre, %.3f on a lip, largest corner %.4f" % [bend, lip_bend, joint])
	report("terrain fall", fall_low >= 0.12 and fall_high <= 0.18, "average fall %.1f%% to %.1f%%" % [fall_low * 100.0, fall_high * 100.0])
	report("terrain fairness", gap_time >= 0.9 and first >= 120.0 and hidden == 0 and unmarked == 0,
		"%d obstacles, closest pair %.2f s at top speed, first at %d m, hidden %d" % [hazards, gap_time, int(first), hidden])
	done()


## Lips are the marked crests that throw her. Only they may bend more.
func _on_lip(terrain: Terrain, x: float) -> bool:
	for lip: Vector2 in terrain.lips:
		if x >= lip.x and x <= lip.y:
			return true
	return false


## Counts screens on which this obstacle is not visible 1.2 s ahead at top speed.
func _hidden(camera: CameraRig, terrain: Terrain, e: Element, tuning: Tuning) -> int:
	var count: int = 0
	for aspect: float in [4.0 / 3.0, 20.0 / 9.0, 21.0 / 9.0]:
		camera.aspect = aspect
		var x: float = e.x0 - tuning.speed_max * 1.2
		camera.snap(terrain, x, terrain.y_at(x), tuning.speed_max)
		var y: float = terrain.y_at(e.x0)
		if e.x0 > camera.right() or y > camera.bottom() or y - 0.8 < camera.top():
			count += 1
	return count
