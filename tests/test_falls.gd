extends Check
## Real falls in the real game, with the uneven frames of a slow phone: she
## jumps, holds on to flip and comes down as she may, or rides into whatever
## comes. Her hips and her head stay in the picture through the whole fall.

const WANTED: int = 220
## The furthest she may fly up from where she fell, in metres.
const HIGHEST: float = 6.0

var game: Game
var rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part: int = arg("part", "0").to_int()
	rng.seed = 40 + part
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://falls_%d.json" % part
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(game.save_path)
	game.auto_pause = false
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(1.0 / 60.0)
		await process_frame
	game.profile.knows_jump = true
	game.profile.knows_flip = true
	game.profile.knows_string = true
	var screen: Vector2 = game.view.get_viewport_rect().size
	var falls: int = 0
	var gone: int = 0
	var head_first: int = 0
	var highest: float = 0.0
	var kinds: Dictionary = {}
	var where: PackedStringArray = PackedStringArray()
	var wanted: int = arg("falls", str(WANTED)).to_int()
	for s: int in range(1 + part * 1000, 1 + part * 1000 + wanted * 3):
		if falls >= wanted:
			break
		# The engine has work of its own that must not pile up.
		await process_frame
		game.next_seed = s
		game.ride_again()
		var waited: int = 0
		while (game.mode != Game.Mode.RUN or game._after_fade.is_valid()) and waited < 600:
			game.tick(1.0 / 60.0)
			waited += 1
		game.run.second_chances = 0
		if not _ride(s):
			continue
		falls += 1
		var rider: RiderSim = game.run.rider
		var body: FallBody = game.view.fall
		var upside: bool = absf(angle_difference(rider.angle, atan(game.run.terrain.slope_at(rider.x)))) > 1.6
		head_first += int(upside)
		var from: float = minf(rider.y, game.run.terrain.y_at(rider.x))
		# In a ravine it is the kite that pulls her up, and high on purpose.
		var pulled: bool = rider.fall == RiderSim.Fall.RAVINE
		var out_of_sight: bool = false
		var up: float = 0.0
		var time: float = 0.0
		var name: String = RiderSim.Fall.keys()[rider.fall]
		while time < 6.0 and rider.state == RiderSim.State.CRASH and not body.is_done():
			var dt: float = _frame()
			time += dt
			game.tick(dt)
			if not body.active:
				continue
			for k: int in [FallBody.Joint.HIP, FallBody.Joint.HEAD] as Array[int]:
				var at: Vector2 = game.view.camera.to_screen(body.p[k], screen)
				if not at.is_finite() or not Rect2(Vector2.ZERO, screen).has_point(at):
					out_of_sight = true
			# Over the place where she fell and over the sand below her: she may
			# also slide up the next dune.
			var hip: Vector2 = body.p[FallBody.Joint.HIP]
			if not pulled:
				up = maxf(up, minf(from, game.run.terrain.y_at(hip.x)) - hip.y)
		highest = maxf(highest, up)
		kinds[name] = int(kinds.get(name, 0)) + 1
		if out_of_sight or up > HIGHEST:
			gone += int(out_of_sight)
			where.append("%s seed %d %.0f m up" % [name, s, up])
	game.queue_free()
	await process_frame
	await process_frame
	var words: String = "out of the picture in %d of %d real falls (0 allowed), %.1f m up at most (%.0f allowed), %d head first, %s" % [gone, falls, highest, HIGHEST, head_first, kinds]
	if not where.is_empty():
		words += "; " + ", ".join(where.slice(0, 5))
	report("falls", gone == 0 and highest <= HIGHEST and falls >= wanted and head_first * 8 >= falls, words)
	done()


## Between 17 and 100 thousandths of a second, mostly short, as on a phone.
func _frame() -> float:
	return lerpf(0.017, 0.1, pow(rng.randf(), 2.5))


## Until she falls. Two rides of three end with a flip held into the ground,
## the others ride straight on without a hand on the screen.
func _ride(s: int) -> bool:
	var bot: Bot = Bot.new(s, 0.8)
	game._let_go()
	var run: RunSim = game.run
	var rider: RiderSim = run.rider
	var flips: bool = s % 3 != 0
	var let_go_at: float = rng.randf_range(60.0, 420.0) if flips else rng.randf_range(250.0, 1100.0)
	var turned: float = rng.randf_range(0.25, 1.6)
	var steps: int = 0
	# The bot steers at the pace of the simulation, drawn 30 times a second.
	while rider.state != RiderSim.State.CRASH and (rider.x < let_go_at or not rider.is_grounded()) and steps < 12000:
		bot.step(run, game.view.camera.right())
		run.step(bot.pressed, bot.released, bot.held)
		steps += 1
		if steps % 4 == 0 or rider.state == RiderSim.State.CRASH:
			game.view.update(1.0 / 30.0, 1.0)
			run.events.clear()
	for i: int in 900:
		if rider.state == RiderSim.State.CRASH:
			return true
		var hold: bool = flips and (rider.is_grounded() or (rider.state == RiderSim.State.AIR and rider.air_time < turned))
		game._pressed = hold and (rider.is_grounded() or not game._held)
		game._released = game._held and not hold
		game._held = hold
		game.tick(_frame())
	return false
