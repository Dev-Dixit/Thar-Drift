extends Check
## --part=storm: 60 s in a heavy sandstorm, drawn, with script time and draws.
## --part=memory: 10 simulated minutes over many runs, nothing may grow.

const FRAME: float = 1.0 / 60.0

var game: Game
var bot: Bot = Bot.new(3)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://test_performance.json"
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(game.save_path)
	game.auto_pause = false
	game.next_seed = 21
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(FRAME)
		await process_frame
	if arg("part", "storm") == "storm":
		await _storm()
	else:
		await _memory()
	game.queue_free()
	await process_frame
	await process_frame
	done()


func _frame() -> void:
	bot.step(game.run, game.view.camera.right())
	game._pressed = bot.pressed
	game._released = bot.released
	game._held = bot.held
	game.tick(FRAME)


func _storm() -> void:
	game._held_weather = Ambience.Weather.STORM
	game._hold_sky()
	game.start_run()
	var times: PackedFloat32Array = PackedFloat32Array()
	var draws: int = 0
	var total: float = 0.0
	for i: int in 3600:
		if game.run.rider.state == RiderSim.State.CRASH and game.run.rider.state_time > 0.4:
			game.run.rider.recover()
		bot.step(game.run, game.view.camera.right())
		game._pressed = bot.pressed
		game._released = bot.released
		game._held = bot.held
		var from: int = Time.get_ticks_usec()
		game.tick(FRAME)
		var ms: float = float(Time.get_ticks_usec() - from) / 1000.0
		times.append(ms)
		total += ms
		await process_frame
		if i > 2:
			draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	times.sort()
	var average: float = total / float(times.size())
	var most: float = times[int(float(times.size()) * 0.99)]
	report("performance", average < 2.0 and most < 4.0 and draws > 0 and draws < 120, "script %.2f ms on average, 99%% under %.2f ms, at most %d draw calls" % [average, most, draws])


func _memory() -> void:
	game.start_run()
	# Compares the highest values of the second minute with those of the last
	# one, because sounding notes come and go. The first minute fills the pools.
	var early: Vector3i = Vector3i.ZERO
	var late: Vector3i = Vector3i.ZERO
	var rides: int = 1
	var hidden: int = 0
	var minute: int = 60 * 60
	for i: int in minute * 12:
		_frame()
		if game.mode == Game.Mode.RESULTS and not game._after_fade.is_valid():
			game.ride_again()
			rides += 1
		hidden += game.view.hidden_rivals()
		if i % 120 == 0:
			await process_frame
			var now: Vector3i = Vector3i(OS.get_static_memory_usage(), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)))
			if i >= minute and i < minute * 2:
				early = early.max(now)
			elif i >= minute * 11:
				late = late.max(now)
	var grown: float = float(late.x - early.x) / 1048576.0
	var more_nodes: int = late.y - early.y
	var more_objects: int = late.z - early.z
	report("performance", grown < 1.0 and more_nodes <= 12 and more_objects < 400 and hidden == 0, "10 min over %d rides: memory %+.2f MB, nodes %+d, objects %+d, %d rivals not drawn" % [rides, grown, more_nodes, more_objects, hidden])
