extends Check
## Every event has a sound, the rules hold, and silence is really silent.

const FOLDER: String = "res://audio/files/"

var _bad: PackedStringArray = PackedStringArray()
var _count: int = 0


func _initialize() -> void:
	_run.call_deferred()


func expect(ok: bool, what: String) -> void:
	_count += 1
	if not ok:
		_bad.append(what)


func _run() -> void:
	var game: Game = (load("res://main.tscn") as PackedScene).instantiate()
	game.save_path = "user://test_audio.json"
	if FileAccess.file_exists(game.save_path):
		DirAccess.remove_absolute(game.save_path)
	game.auto_pause = false
	game.next_seed = 8
	root.add_child(game)
	game.set_process(false)
	while game.mode == Game.Mode.LOADING:
		game.tick(1.0 / 60.0)
	var sound: Sound = game.sound
	for type: int in SimEvents.Type.values():
		expect(Sound.EVENTS.has(type), "no sound for event %s" % SimEvents.Type.keys()[type])
	for name: String in ["jump", "flip", "clean", "perfect", "flower", "pot", "crash", "land"]:
		expect((sound._streams[name] as Array).size() >= 3, name + " has fewer than 3 variations")
	var bytes: int = 0
	for file: String in DirAccess.get_files_at(FOLDER):
		if file.ends_with(".ogg") or file.ends_with(".wav"):
			bytes += FileAccess.open(FOLDER + file, FileAccess.READ).get_length()
	expect(bytes > 0 and bytes < 12 * 1048576, "audio is %d bytes" % bytes)
	expect(AudioServer.bus_count == 1 and AudioServer.get_bus_effect_count(0) == 0, "bus effects are in use")
	# A ride: loops, effects and more music layers.
	game.start_run()
	var bot: Bot = Bot.new(8)
	var sand: bool = false
	var before: int = sound._next
	var pooled: bool = false
	for i: int in 60 * 75:
		if game.run.rider.state == RiderSim.State.CRASH and game.run.rider.state_time > 0.4:
			game.run.rider.recover()
		bot.step(game.run, game.view.camera.right())
		game._pressed = bot.pressed
		game._released = bot.released
		game._held = bot.held
		game.tick(1.0 / 60.0)
		sand = sand or (sound._loops["sand"] as AudioStreamPlayer).playing
		pooled = pooled or sound._next != before
	expect(sand, "the board makes no sound on sand")
	expect(pooled, "no effect was played")
	expect(sound.music.notes_played > 100, "only %d notes in 75 s" % sound.music.notes_played)
	expect(sound.music.layers_heard == 15, "music layers heard: %d of 15" % sound.music.layers_heard)
	# In the background everything stands still.
	var sounding: Array[AudioStreamPlayer] = []
	for p: Node in sound.get_children() + sound.music.get_children():
		if p is AudioStreamPlayer and (p as AudioStreamPlayer).playing:
			sounding.append(p as AudioStreamPlayer)
	expect(sounding.size() >= 3, "only %d sounds at once" % sounding.size())
	sound.rest(true)
	for p: AudioStreamPlayer in sounding:
		expect(p.stream_paused, "something plays on in the background")
	var step: int = sound.music.notes_played
	sound.update(5.0, game.run, true, false)
	expect(sound.music.notes_played == step, "the music plays on in the background")
	sound.rest(false)
	expect(not (sound._loops["wind"] as AudioStreamPlayer).stream_paused, "sound does not come back")
	# Both sliders at zero: nothing audible is left.
	game._on_action("music", 0.0)
	game._on_action("effects", 0.0)
	for i: int in 60 * 12:
		game.tick(1.0 / 60.0)
	for name: String in sound._loops:
		expect(not (sound._loops[name] as AudioStreamPlayer).playing, name + " plays although muted")
	for p: AudioStreamPlayer in sound.music._pool:
		expect(not p.playing or p.volume_db < -70.0, "music plays although muted")
	game.queue_free()
	await process_frame
	await process_frame
	report("unit", _bad.is_empty(), "%d audio assertions, %.1f MB of audio%s" % [_count, bytes / 1048576.0, "" if _bad.is_empty() else ", failed: " + "; ".join(_bad)])
	done()
