extends Check
## The camera of round F: the whole kite stays in the picture, the camera
## tilts, but never far and never fast, and she moves about in the picture.
## --aspect=2.2222 or 2.3333 or 1.3333. Works on 1.3.0 too, where it fails.

const FRAME: float = 1.0 / 60.0
## The cloth of a kite: how far it reaches from its middle, in metres.
const KITE: float = 0.92
## Flights higher than this are counted apart.
const HIGH: float = 14.0
const MOST_TILT: float = 5.05
const MOST_ON_SAND: float = 3.6
## Degrees per second.
const MOST_SPEED: float = 16.0


func _initialize() -> void:
	var tuning: Tuning = Tuning.load_default()
	var aspect: float = arg("aspect", str(20.0 / 9.0)).to_float()
	var frames: int = 0
	var whole: int = 0
	var roomy: int = 0
	var high_frames: int = 0
	var high_whole: int = 0
	var most: float = 0.0
	var on_sand: float = 0.0
	var fastest: float = 0.0
	var jerk: float = 0.0
	var tilts: PackedFloat32Array = PackedFloat32Array()
	var places: PackedFloat32Array = PackedFloat32Array()
	var where: Dictionary = {}
	var pressed: int = 0
	for s: int in arg("runs", "12").to_int():
		var run: RunSim = RunSim.new(s, tuning, 0.4)
		var bot: Bot = Bot.new(s, 0.8)
		var camera: CameraRig = CameraRig.new(tuning)
		camera.aspect = aspect
		camera.snap(run.terrain, 0.0, run.rider.y, 0.0)
		var kite: KiteView = KiteView.new()
		kite.snap(Vector2(run.rider.x, run.rider.y))
		run.rider.push_off()
		var steps: int = 0
		var last_tilt: float = 0.0
		var last_speed: float = 0.0
		while run.rider.x < 3000.0 and not run.over and steps < 40000:
			steps += 1
			bot.step(run, camera.right())
			run.step(bot.pressed, bot.released, bot.held)
			if steps % 2 == 1:
				continue
			_follow(camera, run)
			run.events.clear()
			var her: Vector2 = Vector2(run.rider.x, run.rider.y)
			if kite.has_method("stay_in"):
				kite.call("stay_in", camera)
			else:
				kite.ceiling = camera.top() + 1.15
				kite.edge = camera.left() + 1.3
			kite.update(FRAME, run.rider, her + Vector2(0.3, -1.4), her, run.tricks.ribbons, run.tricks.charge, 0.5)
			if run.rider.x < 5.0:
				last_tilt = _tilt(camera)
				continue
			var room: float = _room(camera, kite.kite_at)
			if run.rider.height() > HIGH:
				high_frames += 1
				high_whole += 1 if room >= 0.0 else 0
			else:
				frames += 1
				whole += 1 if room >= 0.0 else 0
				roomy += 1 if room >= 0.25 else 0
				if room < 0.0:
					var state: String = RiderSim.State.keys()[run.rider.state]
					where[state] = int(where.get(state, 0)) + 1
			# Pushed down onto her head would be cheating.
			if kite.kite_at.distance_to(her + Vector2(0, -2.3)) < 1.75 and run.rider.state != RiderSim.State.GLIDE:
				pressed += 1
			var tilt: float = _tilt(camera)
			var speed: float = (tilt - last_tilt) / FRAME
			most = maxf(most, absf(tilt))
			fastest = maxf(fastest, absf(speed))
			jerk = maxf(jerk, absf(speed - last_speed))
			last_tilt = tilt
			last_speed = speed
			tilts.append(tilt)
			places.append((run.rider.x - camera.left()) / camera.width)
			if run.rider.state == RiderSim.State.GROUND and run.rider.state_time > 1.2:
				on_sand = maxf(on_sand, absf(tilt))
		kite.free()
	tilts.sort()
	places.sort()
	var n: int = tilts.size()
	var part: float = 100.0 * float(whole) / float(frames)
	var swing: float = tilts[int(float(n) * 0.95)] - tilts[int(float(n) * 0.05)]
	var roams: float = 100.0 * (places[int(float(n) * 0.95)] - places[int(float(n) * 0.05)])
	print("NOTE camera %.2f: whole kite in %.2f%% of frames, with air around it in %.1f%%, over %.0f m in %.1f%%; tilt %.1f to %.1f degrees, most %.1f, on the sand %.1f, %.1f degrees a second at most, changes by %.1f in a frame; she moves over %.1f%% of the width; missing: %s" % [
		aspect, part, 100.0 * float(roomy) / float(frames), HIGH, 100.0 * float(high_whole) / float(maxi(high_frames, 1)), tilts[int(float(n) * 0.05)], tilts[int(float(n) * 0.95)], most, on_sand, fastest, jerk, roams, str(where)])
	var squeezed: float = 100.0 * float(pressed) / float(frames + high_frames)
	print("NOTE camera %.2f: the kite sits on her head in %.2f%% of frames" % [aspect, squeezed])
	var ok: bool = squeezed < 1.0 and part >= 99.0 and most <= MOST_TILT and on_sand <= MOST_ON_SAND and fastest <= MOST_SPEED and jerk <= 2.5 and swing >= 2.5 and roams >= 6.0
	report("camera", ok, "%.2f: kite whole in %.2f%% of frames (99 needed), tilt up to %.1f degrees (5) at %.1f a second (16), swings %.1f (2.5 needed), she roams %.1f%% (6 needed)" % [aspect, part, most, fastest, swing, roams])
	_calm_eyes(tuning, aspect)
	done()


## Reduced motion: no tilt, no pushing in or out, no sway, in a whole ride.
func _calm_eyes(tuning: Tuning, aspect: float) -> void:
	var run: RunSim = RunSim.new(3, tuning, 0.4)
	var bot: Bot = Bot.new(3, 0.8)
	var camera: CameraRig = CameraRig.new(tuning)
	camera.aspect = aspect
	camera.reduced_motion = true
	camera.snap(run.terrain, 0.0, run.rider.y, 0.0)
	run.rider.push_off()
	var most: float = 0.0
	var pushed: float = 0.0
	for i: int in 9000:
		bot.step(run, camera.right())
		run.step(bot.pressed, bot.released, bot.held)
		if i % 2 == 1:
			continue
		_follow(camera, run)
		run.events.clear()
		if i % 400 == 0:
			camera.landing(1.0)
		most = maxf(most, absf(_tilt(camera)))
		pushed = maxf(pushed, absf(camera.shown_width() / camera.width - 1.0))
	report("camera", most < 0.001 and pushed < 0.001, "%.2f with reduced motion: tilt %.3f degrees, pushes %.2f%% (0 allowed)" % [aspect, most, 100.0 * pushed])


func _follow(camera: CameraRig, run: RunSim) -> void:
	if camera.has_method("follow"):
		camera.call("follow", FRAME, run)
	else:
		camera.follow_chase(FRAME, run.chaser.is_active())
		camera.feel(FRAME, run.rider.state == RiderSim.State.GLIDE, run.rider.state == RiderSim.State.CRASH)
	camera.duel_y = run.duel.kite.y if run.duel.is_active() else 1.0e9
	camera.update(FRAME, run.terrain, run.rider.x, run.rider.y, run.rider.vx)


## In degrees, 0 for a camera that cannot tilt.
func _tilt(camera: CameraRig) -> float:
	var tilt: Variant = camera.get("tilt")
	return rad_to_deg(float(tilt)) if tilt != null else 0.0


## How much space is left between the cloth and the nearest edge.
func _room(camera: CameraRig, at: Vector2) -> float:
	var there: Vector2 = (at - Vector2(camera.x, camera.y)).rotated(-deg_to_rad(_tilt(camera)))
	var wide: float = camera.shown_width() * 0.5
	return minf(wide - absf(there.x), wide / camera.aspect - absf(there.y)) - KITE
