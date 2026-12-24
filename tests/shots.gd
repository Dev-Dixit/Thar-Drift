extends SceneTree
## Takes every picture listed in section 12 of the spec. Time is stepped by
## hand, so each picture is the same on every machine.
## Usage: tools/shots.sh [--part=0 --parts=4] [--only=name,name]

const DT: float = 1.0 / 120.0

var game: Game
var bot: Bot
var out: String = "res://shots/"
var _only: PackedStringArray = PackedStringArray()
var _part: int = 0
var _parts: int = 1
var _count: int = 0
var _index: int = 0
var _size: Vector2i = Vector2i(1600, 720)


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			_only = a.get_slice("=", 1).split(",")
		elif a.begins_with("--parts="):
			_parts = a.get_slice("=", 1).to_int()
		elif a.begins_with("--part="):
			_part = a.get_slice("=", 1).to_int()
	_all.call_deferred()


func _mine(name: String) -> bool:
	_index += 1
	if not _only.is_empty():
		return _only.has(name)
	return _index % _parts == _part


func _all() -> void:
	await _set_size(1600, 720)
	if _mine("loading"):
		await _fresh_game()
		for i: int in 60:
			game.tick(1.0 / 60.0)
		game.ui.loading._shown = 0.62
		await _save("loading")
	await _title_group()
	await _times_and_regions()
	await _riding()
	await _menus()
	await _shapes()
	print("SHOTS %d saved" % _count)
	game.queue_free()
	await process_frame
	await process_frame
	quit()


func _title_group() -> void:
	if _mine("title"):
		await _title()
		await _save("title")
	if _mine("run_start"):
		await _title(1)
		game.start_run()
		_play(1.3, false)
		await _save("run_start")
	if _mine("strip_start"):
		await _title(2)
		game.start_run()
		await _strip("strip_start", func() -> void: _play(0.16, false))


func _times_and_regions() -> void:
	for t: int in 5:
		if _mine("time_" + Ambience.TIME_NAMES[t]):
			await _ride(40 + t, [0, 2, 1, 2, 0][t], t, 0)
			_until(func() -> bool: return game.run.rider.x > 420.0 + 60.0 * t and game.run.rider.is_grounded(), 60.0)
			await _save("time_" + Ambience.TIME_NAMES[t])
	for r: int in 3:
		var name: String = ["region_dunes", "region_fort", "region_gardens"][r]
		if _mine(name):
			await _ride(61 + r, r, [1, 2, 0][r], 0)
			_until(func() -> bool: return game.run.rider.x > 640.0 and game.run.rider.state == RiderSim.State.AIR and game.run.rider.air_time > 0.4, 60.0)
			await _save(name)


func _riding() -> void:
	if _mine("rope"):
		await _ride(71, 0, 1, 0)
		_until(func() -> bool: return game.run.rider.state == RiderSim.State.ROPE and game.run.rider.state_time > 0.6, 90.0)
		await _save("rope")
	if _mine("wall"):
		await _ride(72, 1, 2, 0)
		_until(func() -> bool: return game.run.rider.state == RiderSim.State.WALL and game.run.rider.state_time > 0.5, 120.0)
		await _save("wall")
	if _mine("awning"):
		for s: int in 30:
			await _ride(75 + s, 1, 1, 0)
			while game.run.rider.x < 1800.0 and not _just_bounced() and game.run.rider.state != RiderSim.State.CRASH:
				_one(true)
			if _just_bounced():
				break
		await _save("awning")
	if _mine("ravine"):
		await _ride(76, 1, 0, 0)
		_until(func() -> bool: return _over_ravine(), 120.0)
		await _save("ravine")
	if _mine("water"):
		await _ride(77, 2, 1, 0)
		_until(func() -> bool: return game.run.rider.on_water and game.run.rider.speed > 20.0, 120.0)
		_play(0.4, true)
		await _save("water")
	if _mine("glide"):
		await _ride(73, 2, 2, 0)
		_until(func() -> bool: return game.run.rider.state == RiderSim.State.GLIDE and game.run.rider.state_time > 1.0, 120.0)
		await _save("glide")
	if _mine("combo"):
		await _ride(74, 0, 3, 0)
		_until(func() -> bool: return game.run.tricks.ribbons >= 5 and game.run.rider.is_grounded(), 200.0)
		_play(0.3, true)
		await _save("combo")
		await _crop("zoom_kite", game.view.kite_view.kite_at + Vector2(-1.2, 0.2))
	if _mine("sandstorm"):
		await _ride(81, 0, 1, Ambience.Weather.STORM)
		_until(func() -> bool: return _rock_ahead(), 120.0)
		await _save("sandstorm")
	if _mine("rain"):
		await _ride(82, 2, 3, Ambience.Weather.RAIN)
		_until(func() -> bool: return game.run.rider.x > 520.0 and game.run.rider.is_grounded(), 60.0)
		game.view._weather.flash = 0.8
		await _save("rain")
	if _mine("chaser"):
		for s: int in 12:
			await _ride(83 + s, 0, 2, 0)
			_until(func() -> bool: return game.run.rider.x > 420.0 and game.run.rider.is_grounded(), 60.0)
			game.run.chaser.start(game.run.rider)
			while game.run.chaser.is_active() and not _guard_close():
				_one(false)
			if _guard_close():
				break
		await _save("chaser")
	if _mine("crash"):
		await _ride(84, 0, 1, 0)
		_until(func() -> bool: return game.run.rider.x > 330.0 and game.run.rider.is_grounded(), 60.0)
		game.run.rider.crash(RiderSim.Fall.ROCK)
		_play(0.42, false)
		await _save("crash")
	if _mine("game_4x3"):
		await _set_size(1280, 960)
		await _ride(62, 1, 1, 0)
		_until(func() -> bool: return game.run.rider.x > 500.0 and game.run.rider.is_grounded(), 60.0)
		await _save("game_4x3")
		await _title()
		await _save("title_4x3")
		await _set_size(1600, 720)
	if _mine("game_21x9"):
		await _set_size(1680, 720)
		await _ride(63, 2, 2, 0)
		_until(func() -> bool: return game.run.rider.x > 500.0 and game.run.rider.is_grounded(), 60.0)
		await _save("game_21x9")
		await _title(3)
		await _save("title_21x9")
		await _set_size(1600, 720)


func _menus() -> void:
	if _mine("pause"):
		await _ride(91, 1, 2, 0)
		_until(func() -> bool: return game.run.rider.x > 420.0, 60.0)
		game.pause_run()
		_idle(0.5)
		await _save("pause")
	if _mine("results"):
		await _ride(92, 0, 2, 0)
		_until(func() -> bool: return game.run.rider.x > 1240.0 and game.run.rider.is_grounded(), 100.0)
		game.run.rider.crash(RiderSim.Fall.ROCK)
		_idle(3.0)
		await _save("results")
	for name: String in ["goals", "riders", "workshop", "settings"]:
		if _mine(name):
			await _title(1)
			game.profile.flowers = 1480
			game.profile.level = 5
			game.profile.goals_done = ["5-0"]
			game.profile.totals = {"rope_metres": 88.0}
			game.profile.kites = ["patang", "peacock"]
			game.profile.glide_level = 1
			game._on_action(name, null)
			_idle(0.6)
			await _save(name)
			await _set_size(1280, 960)
			_idle(0.1)
			await _save(name + "_4x3")
			await _set_size(1600, 720)


func _shapes() -> void:
	if _mine("strip_jump"):
		await _ride(95, 0, 1, 0)
		_until(func() -> bool: return _at_crest(), 60.0, false)
		game._pressed = true
		await _strip("strip_jump", func() -> void: _play(0.16, false))
	if _mine("strip_flip"):
		await _ride(95, 0, 2, 0)
		_until(func() -> bool: return _at_crest(), 60.0, false)
		game._pressed = true
		game._held = true
		await _strip("strip_flip", _flip_step)
	if _mine("zoom_dune"):
		await _ride(96, 0, 1, 0)
		_until(func() -> bool: return game.run.rider.x > 210.0 and game.run.rider.is_grounded(), 60.0)
		var r: RiderSim = game.run.rider
		await _crop("zoom_dune", Vector2(r.x + 14.0, game.run.terrain.y_at(r.x + 14.0)))
		await _crop("zoom_rider", Vector2(r.x, r.y - 1.0))


# --------------------------------------------------------------- helpers

func _set_size(w: int, h: int) -> void:
	_size = Vector2i(w, h)
	root.size = _size
	var from: int = Time.get_ticks_msec()
	while DisplayServer.window_get_size() != _size and Time.get_ticks_msec() - from < 5000:
		await process_frame
	for i: int in 8:
		await process_frame


## Pictures never touch a real save.
func _fresh_game() -> void:
	if game != null:
		game.queue_free()
		await process_frame
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://shots_%d.json" % _part
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(game.save_path)
	game.auto_pause = false
	game.next_seed = 12
	root.add_child(game)
	game.set_process(false)


func _title(time: int = 0) -> void:
	await _fresh_game()
	game._held_time = time
	while game.mode == Game.Mode.LOADING:
		game.tick(1.0 / 60.0)
	_idle(3.0)


## A run already under way, with everything chosen.
func _ride(seed_value: int, region: int, time: int, weather: int) -> void:
	await _title(time)
	game.profile.knows_jump = true
	game.profile.knows_flip = true
	game.next_seed = seed_value
	game._held_region = region
	game._held_weather = weather
	game.ui.title.close()
	game.ride_again()
	_idle(0.7)
	bot = Bot.new(seed_value)


func _idle(seconds: float) -> void:
	for i: int in int(seconds * 60.0):
		game.tick(1.0 / 60.0)


func _play(seconds: float, with_bot: bool) -> void:
	for i: int in int(seconds / DT):
		_one(with_bot)


func _one(with_bot: bool) -> void:
	if with_bot:
		bot.step(game.run, game.view.camera.right())
		game._pressed = bot.pressed
		game._released = bot.released
		game._held = bot.held
	game.tick(DT)


func _until(done: Callable, seconds: float, with_bot: bool = true) -> void:
	for i: int in int(seconds / DT):
		if done.call():
			return
		if game.run.rider.state == RiderSim.State.CRASH:
			game.run.rider.recover()
		_one(with_bot)
	print("SHOTS WARNING: moment not found")


func _just_bounced() -> bool:
	for e: Element in game.run.terrain.elements:
		if e.kind == Element.Kind.AWNING and e.bounce_age < 0.4 and e.bounce_age > 0.12:
			return true
	return false


func _guard_close() -> bool:
	var gap: float = game.run.rider.x - game.run.chaser.x
	return game.run.chaser.state == ChaserSim.State.CHASE and gap < 9.0 and game.run.rider.is_grounded()


func _over_ravine() -> bool:
	var e: Element = game.run.terrain.ravine_at(game.run.rider.x)
	return e != null and game.run.rider.x > e.x0 + 2.0


func _rock_ahead() -> bool:
	if game.run.rider.x < 400.0 or not game.run.rider.is_grounded():
		return false
	for e: Element in game.run.terrain.elements:
		if e.kind == Element.Kind.ROCK and e.x0 - game.run.rider.x > 14.0 and e.x0 - game.run.rider.x < 20.0:
			return true
	return false


func _at_crest() -> bool:
	var r: RiderSim = game.run.rider
	return r.x > 160.0 and r.is_grounded() and game.run.terrain.slope_at(r.x) < 0.0 and game.run.terrain.slope_at(r.x + 3.0) > 0.0


func _flip_step() -> void:
	for i: int in 19:
		if game._held and game.run.rider._rotation > TAU - 0.75:
			game._held = false
			game._released = true
		game.tick(DT)


func _capture() -> Image:
	for i: int in 2:
		await process_frame
	var image: Image = root.get_texture().get_image()
	if image.get_size() != _size:
		print("SHOTS WARNING: picture is %s instead of %s" % [image.get_size(), _size])
	return image


func _save(name: String) -> void:
	var image: Image = await _capture()
	image.save_png(ProjectSettings.globalize_path(out + name + ".png"))
	_count += 1


## A 4 times enlarged part of the picture around a point in the world.
func _crop(name: String, at: Vector2) -> void:
	var image: Image = await _capture()
	var unit: float = float(image.get_width()) / game.view.camera.width
	var p: Vector2 = (at - Vector2(game.view.camera.left(), game.view.camera.top())) * unit
	var part: Rect2i = Rect2i(clampi(int(p.x) - 120, 0, image.get_width() - 240), clampi(int(p.y) - 75, 0, image.get_height() - 150), 240, 150)
	image = image.get_region(part)
	image.resize(960, 600, Image.INTERPOLATE_NEAREST)
	image.save_png(ProjectSettings.globalize_path(out + name + ".png"))
	_count += 1


## Eight moments, one above the other in two columns.
func _strip(name: String, next: Callable) -> void:
	var sheet: Image = Image.create_empty(1600, 1440, false, Image.FORMAT_RGB8)
	for k: int in 8:
		var image: Image = await _capture()
		image.convert(Image.FORMAT_RGB8)
		image.resize(800, 360, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image, Rect2i(0, 0, 800, 360), Vector2i(800 * (k % 2), 360 * floori(k / 2.0)))
		next.call()
	sheet.save_png(ProjectSettings.globalize_path(out + name + ".png"))
	_count += 1
