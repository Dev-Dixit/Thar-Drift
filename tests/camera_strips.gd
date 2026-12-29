extends SceneTree
## Draws 8 pictures of one moment of a fixed ride, to look at the camera.
## Arguments: the start of the file name, then drop, jump, flip, landing, chase
## or glide. The same ride every time, so versions can be compared.
var game: Game
var out: String
const W: int = 800
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	var which: String = OS.get_cmdline_user_args()[1]
	for f: String in ["user://camx_%s.json" % which, "user://camx_%s2.json" % which]:
		if FileAccess.file_exists(f): DirAccess.remove_absolute(f)
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://camx_%s.json" % which
	game.auto_pause = false
	game.next_seed = 21
	root.add_child(game)
	game.set_process(false)
	RenderingServer.render_loop_enabled = false
	while game.mode == Game.Mode.LOADING:
		game.tick(0.0166)
		await process_frame
	game.profile.knows_jump = true; game.profile.knows_flip = true; game.profile.knows_string = true
	# name: event, lead, gap, seed, skip, needs
	var list: Dictionary = {
		"drop": ["steep", 0.7, 0.3], "jump": ["launch", 0.25, 0.25], "flip": ["flip", 0.3, 0.14], "landing": ["hard", 0.35, 0.12],
		"chase": ["chase", 0.2, 0.55], "glide": ["glide", 0.25, 0.35]}
	var e: Array = list[which]
	game.start_run()
	var bot: Bot = Bot.new(3)
	var hit: int = -1
	var i: int = 0
	var gap: int = int(float(e[2]) * 60.0)
	var lead: int = int(float(e[1]) * 60.0)
	# two passes with the same seed: find the moment, then draw it
	while i < 60 * 120 and hit < 0:
		_step(bot)
		i += 1
		if i > 200 and _is(e[0]): hit = i
	print("HIT %s at %d x%.0f" % [which, hit, game.run.rider.x])
	if hit < 0: quit(); return
	game.queue_free()
	await process_frame
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://camx_%s2.json" % which
	game.auto_pause = false
	game.next_seed = 21
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(0.0166)
		await process_frame
	game.profile.knows_jump = true; game.profile.knows_flip = true; game.profile.knows_string = true
	game.start_run()
	bot = Bot.new(3)
	var shot: int = 0
	var sheet: Image = Image.create_empty(W * 2, 360 * 4, false, Image.FORMAT_RGB8)
	i = 0
	while shot < 8:
		_step(bot)
		i += 1
		if i == hit - lead + shot * gap:
			RenderingServer.render_loop_enabled = true
			await process_frame
			await process_frame
			var im: Image = root.get_texture().get_image()
			RenderingServer.render_loop_enabled = false
			im.resize(W, 360, Image.INTERPOLATE_LANCZOS)
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, W, 360), Vector2i((shot % 2) * W, shot / 2 * 360))
			shot += 1
			var c: CameraRig = game.view.camera
			if c.get("tilt") != null: print("HIT   %s %d tilt %.1f at %.3f shown/width %.3f h %.1f vy %.1f slope %.2f high %.1f" % [which, shot, rad_to_deg(float(c.get("tilt"))), (game.run.rider.x - c.left()) / c.width, c.shown_width() / c.width, c.height(), game.run.rider.vy, game.run.terrain.slope_at(game.run.rider.x), game.run.rider.height()])
	sheet.save_png("%s_%s.png" % [out, which])
	quit()
func _step(bot: Bot) -> void:
	var r: RiderSim = game.run.rider
	if r.state == RiderSim.State.CRASH:
		r.recover(); game.run.over = false
	bot.step(game.run, r.x + 32.0)
	game._pressed = bot.pressed; game._released = bot.released; game._held = bot.held
	game.tick(1.0/60.0)
func _is(what: String) -> bool:
	var r: RiderSim = game.run.rider
	var t: Terrain = game.run.terrain
	match what:
		"steep": return r.state == RiderSim.State.GROUND and t.slope_at(r.x) > 0.45 and r.speed > 14.0
		"launch": return r.state == RiderSim.State.AIR and r.vy < -4.0 and r.state_time > 0.05 and r.height() > 0.5 and r.vx > 15.0
		"flip": return r.state == RiderSim.State.AIR and r.spin < -4.0 and r.height() > 3.0
		"hard":
			var was: bool = _high > 9.0 and r.state == RiderSim.State.GROUND
			_high = maxf(_high, r.vy) if r.state == RiderSim.State.AIR else 0.0
			return was
		"chase": return game.run.chaser.state == ChaserSim.State.CHASE
		"glide": return r.state == RiderSim.State.GLIDE and r.state_time > 0.1 and _is_free()
	return false
var _high: float = 0.0


## Nothing dangerous on the next 60 metres.
func _is_free() -> bool:
	for e: Element in game.run.terrain.elements:
		if e.is_hazard() and e.x1 > game.run.rider.x and e.x0 < game.run.rider.x + 60.0:
			return false
	return true
