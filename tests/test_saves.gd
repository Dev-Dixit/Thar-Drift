extends TouchCheck
## Runs as two separate processes: one plays and saves, the next one loads.
## Then the save is broken in several ways and must reset safely.

const PATH: String = "user://test_saves.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	if arg("phase", "write") == "write":
		await _write()
	else:
		await _read()
	done()


func _ready_game(fresh: bool) -> void:
	await open_game(PATH, fresh)
	await until(func() -> bool: return game.mode == Game.Mode.TITLE, 20.0)


func _write() -> void:
	await _ready_game(true)
	var p: Profile = game.profile
	p.flowers = 2600
	p.level = 5
	p.place = 3
	game._on_action("start_place", 2)
	p.daily_day = Daily.today()
	p.daily_tries = 2
	p.daily_best = 640.0
	game._on_action("kite", "peacock")
	game._on_action("buy", "glide")
	game._on_action("buy", "chance")
	game._on_action("rider", "kabir")
	game._on_action("music", 0.35)
	game._on_action("setting", ["left_handed", true])
	game._on_action("setting", ["vibration", false])
	# A real run whose results are stored when it ends.
	game.start_run()
	await until(func() -> bool: return game.run.rider.is_grounded(), 4.0)
	game.run.stats.flowers = 37
	game.run.stats.ravines = 1
	game.run.stats.flips = 9
	game.run.second_chances = 0
	# She wins a kite and falls. The app is put away before the results come,
	# and a phone may close it then without another word.
	var prize: String = String(game.view.prize["id"])
	game._win_kite()
	game.run.rider.crash(RiderSim.Fall.ROCK)
	await until(func() -> bool: return game.run.over, 3.0)
	expect(game.mode == Game.Mode.RUN, "the results came too early to test the fall")
	game._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	expect(Profile.load_from(PATH).kites.has(prize), "a kite won just before a fall is lost when the app is closed")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await until(func() -> bool: return game.mode == Game.Mode.RESULTS, 5.0)
	var file: FileAccess = FileAccess.open(PATH + ".expected", FileAccess.WRITE)
	file.store_string(JSON.stringify(p.to_dict()))
	file.close()
	expect(p.runs == 1 and p.kite == "peacock" and p.rider == "kabir" and p.glide_level == 1 and p.second_chance, "the actions did not work")
	await close_game()
	if not problems.is_empty():
		report("saves", false, "; ".join(problems))


func _read() -> void:
	await _ready_game(false)
	var wanted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PATH + ".expected"))
	var have: Dictionary = JSON.parse_string(JSON.stringify(game.profile.to_dict()))
	for key: String in wanted:
		expect(str(have[key]) == str(wanted[key]), "%s is %s instead of %s" % [key, have[key], wanted[key]])
	expect(game.ui.hud._bar.get_child(0) == game.ui.hud._pause, "the left-handed layout is not used after a restart")
	expect(game.run.second_chances == 1 and game.run.rider.ability == RiderSim.Ability.BEAT, "the unlocks are not used after a restart")
	var broken: Dictionary = {
		"cut off": JSON.stringify(wanted).left(140),
		"empty": "",
		"noise": "\u0001{{{]]",
		"a list": "[1, 2, 3]",
		"wrong types": "{\"version\": 1, \"flowers\": \"many\"}",
		"negative": "{\"version\": 1, \"flowers\": -5}",
		"future": "{\"version\": 99}",
		"bad totals": "{\"version\": 1, \"totals\": {\"flips\": \"x\"}}",
		"unknown rider": "{\"version\": 1, \"rider\": \"nobody\", \"kite\": \"brick\", \"level\": 700}",
	}
	for name: String in broken:
		var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
		file.store_string(broken[name])
		file.close()
		await _ready_game(false)
		var p: Profile = game.profile
		expect(game.mode == Game.Mode.TITLE and p.flowers == 0 and p.level >= 1 and p.level <= Goals.LEVELS + 1, name + " save did not reset")
		if name != "unknown rider":
			expect(p.was_reset and FileAccess.file_exists(PATH + ".broken"), name + " save was not set aside")
		expect(p.save() and not Profile.load_from(PATH).was_reset, name + " save cannot be written again")
	await close_game()
	for left: String in ["", ".expected", ".broken", ".tmp"]:
		if FileAccess.file_exists(PATH + left):
			DirAccess.remove_absolute(PATH + left)
	report("saves", problems.is_empty(), "%d values survived a restart, %d broken saves reset safely%s" % [wanted.size(), broken.size(), "" if problems.is_empty() else ", " + "; ".join(problems)])
