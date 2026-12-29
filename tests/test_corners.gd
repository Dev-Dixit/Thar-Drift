extends Check
## No empty corner shows while the picture tilts: whatever nobody draws is
## painted pink here, and no picture of a ride may hold any pink. Needs a screen.

const FRAME: float = 1.0 / 60.0
const PINK: Color = Color(1.0, 0.0, 1.0)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: Game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://corners_%s.json" % str(root.size.x)
	game.auto_pause = false
	game.next_seed = 5
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(FRAME)
		await process_frame
	RenderingServer.set_default_clear_color(PINK)
	# Only the pictures that are looked at are drawn. Goes with --fixed-fps 60.
	RenderingServer.render_loop_enabled = false
	var bot: Bot = Bot.new(3)
	var looked: int = 0
	var empty: int = 0
	var left_most: float = 0.0
	var right_most: float = 0.0
	game.start_run()
	for i: int in 60 * 75:
		var rider: RiderSim = game.run.rider
		if rider.state == RiderSim.State.CRASH:
			rider.recover()
			game.run.over = false
		bot.step(game.run, rider.x + 32.0)
		game._pressed = bot.pressed
		game._released = bot.released
		game._held = bot.held
		game.tick(FRAME)
		var tilt: float = rad_to_deg(game.view.camera.tilt)
		if i % 45 != 0 and not (absf(tilt) > 3.4 and i % 10 == 0):
			continue
		left_most = minf(left_most, tilt)
		right_most = maxf(right_most, tilt)
		RenderingServer.render_loop_enabled = true
		await process_frame
		await process_frame
		var image: Image = root.get_texture().get_image()
		RenderingServer.render_loop_enabled = false
		looked += 1
		empty += _pink(image)
	game.queue_free()
	RenderingServer.render_loop_enabled = true
	for i: int in 3:
		await process_frame
	report("corners", empty == 0 and looked > 90 and right_most > 3.0, "%d empty points in %d pictures of %d x %d, tilted from %.1f to %.1f degrees" % [empty, looked, root.size.x, root.size.y, left_most, right_most])
	done()


## Points along the four edges and the corners that nobody has drawn.
func _pink(image: Image) -> int:
	var w: int = image.get_width()
	var h: int = image.get_height()
	var found: int = 0
	for x: int in w:
		for y: int in [0, 2, h - 3, h - 1] as Array[int]:
			found += 1 if _is_pink(image.get_pixel(x, y)) else 0
	for y: int in h:
		for x: int in [0, 2, w - 3, w - 1] as Array[int]:
			found += 1 if _is_pink(image.get_pixel(x, y)) else 0
	return found


func _is_pink(c: Color) -> bool:
	return c.r > 0.75 and c.b > 0.75 and c.g < 0.35
