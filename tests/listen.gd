extends Check
## Plays the real game for the recorder of Godot (tools/listen.sh).
## --part=mix: 30 s of a ride. --part=sand: 60 s of nothing but the board on sand
## at one speed. --part=speeds: slow to fast in 30 s. --part=falls: every fall.

const FRAME: float = 1.0 / 60.0

var game: Game
var bot: Bot


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var part: String = arg("part", "mix")
	game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://test_listen.json"
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(game.save_path)
	game.auto_pause = false
	game.next_seed = arg("seed", "66").to_int()
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(FRAME)
	game.profile.knows_jump = true
	game.profile.knows_flip = true
	bot = Bot.new(31, 0.8)
	while not game.sound._to_start.is_empty():
		game.sound._start_next()
	match part:
		"mix":
			game.start_run()
			for i: int in 30 * 60:
				# The bot steers at the pace of the simulation, two steps per picture.
				for half: int in 2:
					bot.step(game.run, game.view.camera.right())
					game._pressed = bot.pressed
					game._released = bot.released
					game._held = bot.held
					game.tick(FRAME * 0.5)
				await process_frame
		"sand":
			game.sound.effects_volume = 1.0
			for i: int in 60 * 60:
				game.sound.slide(FRAME, arg("speed", "17").to_float(), 0.2, 0.05, 1.0)
				await process_frame
		"speeds":
			game.sound.effects_volume = 1.0
			for i: int in 30 * 60:
				var t: float = float(i) * FRAME
				var speed: float = 32.0 * clampf(t / 22.0, 0.0, 1.0)
				# Three turns while she is fast.
				var turn: float = maxf(sin((t - 22.0) * 2.4), 0.0) if t > 22.0 else 0.0
				game.sound.slide(FRAME, speed, 0.2, turn, 1.0)
				await process_frame
		"falls":
			game.start_run()
			for k: int in 15:
				for what: String in ["thud", "pat", "oof", "spit", "laugh", "plop", "bonk", "twang", "knock", "hay", "squeak", "whoa", "drop", "grunt", "sneeze"].slice(k, k + 1):
					game.sound.cue(what)
				for i: int in 90:
					await process_frame
	game.queue_free()
	await process_frame
	done()
