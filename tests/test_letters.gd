extends Check
## No letter is painted for the first time during a ride: that sends whole
## pages of letters to the graphics chip and made late frames in 1.3.1.

const FRAME: float = 1.0 / 60.0
const SEEDS: PackedInt32Array = [21, 5, 77, 8]
const FRAMES: int = 3600


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game: Game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://letters.json"
	game.auto_pause = false
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(FRAME)
		await process_frame
	var before: int = _letters()
	for s: int in SEEDS:
		game.next_seed = s
		game.start_run()
		var bot: Bot = Bot.new(3)
		for i: int in FRAMES:
			if game.run.rider.state == RiderSim.State.CRASH:
				game.run.rider.recover()
				game.run.over = false
			bot.step(game.run, game.view.camera.right())
			game._pressed = bot.pressed
			game._released = bot.released
			game._held = bot.held
			game.tick(FRAME)
			# The words are drawn now and then, often enough for all of them.
			if i % 6 == 0:
				await process_frame
	var fresh: int = _letters() - before
	report("letters", before > 500 and fresh == 0, "%d letters painted while loading, %d more in %d rides (0 allowed)" % [before, fresh, SEEDS.size()])
	game.queue_free()
	await process_frame
	done()


## How many letters the engine keeps, in all sizes and outlines.
func _letters() -> int:
	var server: TextServer = TextServerManager.get_primary_interface()
	var all: int = 0
	for font: Font in [Style.display_font(), Style.text_font()]:
		for id: RID in font.get_rids():
			for size: Vector2i in server.font_get_size_cache_list(id):
				all += server.font_get_glyph_list(id, size).size()
	return all
