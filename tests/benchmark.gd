extends Check
## Not a check, a measurement: how long every part of a frame takes, over whole
## rides on fixed seeds. tools/benchmark.sh runs it for two versions.
##   godot --path . --script res://tests/benchmark.gd -- --seeds=21,5,77 --frames=3600

const FRAME: float = 1.0 / 60.0

var game: Game
var bot: Bot = Bot.new(3)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://benchmark.json"
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(game.save_path)
	game.auto_pause = false
	var seeds: PackedStringArray = arg("seeds", "21,5,77").split(",")
	game.next_seed = seeds[0].to_int()
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(FRAME)
		await process_frame
	var screen: RID = root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(screen, true)
	var sum: PackedFloat32Array = PackedFloat32Array()
	var worst: PackedFloat32Array = PackedFloat32Array()
	var often: PackedInt32Array = PackedInt32Array()
	sum.resize(Laps.PARTS)
	worst.resize(Laps.PARTS)
	often.resize(Laps.PARTS)
	var times: PackedFloat32Array = PackedFloat32Array()
	var cpu: PackedFloat32Array = PackedFloat32Array()
	var gpu: PackedFloat32Array = PackedFloat32Array()
	var draws: int = 0
	var most_draws: int = 0
	var corners: int = 0
	var frames: int = arg("frames", "3600").to_int()
	for text: String in seeds:
		game.next_seed = text.to_int()
		game.start_run()
		for i: int in frames:
			if game.run.rider.state == RiderSim.State.CRASH and game.run.rider.state_time > 1.6:
				game.run.rider.recover()
				game.run.over = false
			bot.step(game.run, game.view.camera.right())
			game._pressed = bot.pressed
			game._released = bot.released
			game._held = bot.held
			var from: int = Time.get_ticks_usec()
			game.tick(FRAME)
			times.append(float(Time.get_ticks_usec() - from) * 0.001)
			var most: int = 0
			for k: int in Laps.PARTS:
				sum[k] += Laps.ms[k]
				worst[k] = maxf(worst[k], Laps.ms[k])
				if Laps.ms[k] > Laps.ms[most]:
					most = k
			if times[-1] > 3.0 and arg("each", "") != "":
				print("BENCH frame %d of seed %s: %.2f, %s %.2f" % [i, text, times[-1], Laps.NAMES[most], Laps.ms[most]])
			if times[-1] > 3.0:
				often[most] += 1
			await process_frame
			if i > 2:
				cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(screen))
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(screen))
				var now: int = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
				draws += now
				most_draws = maxi(most_draws, now)
				corners += int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	# Every ride is the same every time, so the lowest of a few runs per frame
	# leaves the noise of the machine out.
	if arg("out", "") != "":
		var file: FileAccess = FileAccess.open(arg("out", ""), FileAccess.WRITE)
		for t: float in times:
			file.store_line("%.3f" % t)
		file.close()
	print("BENCH script %s" % _line(times))
	print("BENCH render on the processor %s" % _line(cpu))
	print("BENCH picture %s" % _line(gpu))
	print("BENCH draws %.1f on average, %d at most; %d triangles" % [float(draws) / float(cpu.size()), most_draws, corners / cpu.size()])
	for k: int in Laps.PARTS:
		print("BENCH part %-10s %.3f average, %.2f worst, slowest in %d frames over 3 ms" % [Laps.NAMES[k], sum[k] / float(times.size()), worst[k], often[k]])
	game.queue_free()
	await process_frame
	done()


func _line(values: PackedFloat32Array) -> String:
	var total: float = 0.0
	for v: float in values:
		total += v
	values.sort()
	return "%.2f average, %.2f in 99%%, %.2f worst" % [total / float(values.size()), values[int(float(values.size()) * 0.99)], values[-1]]
