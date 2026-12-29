extends SceneTree
## Takes every picture listed in section 12 of the spec. Time is stepped by
## hand, so each picture is the same on every machine.
## Usage: tools/shots.sh [--part=0 --parts=4] [--only=name,name]

const DT: float = 1.0 / 120.0
const Copies: GDScript = preload("res://tests/test_avoidable.gd")

var _told: bool = false
var game: Game
var bot: Bot
var out: String = "res://shots/"
var _only: PackedStringArray = PackedStringArray()
var _part: int = 0
var _parts: int = 1
var _count: int = 0
var _same_game: bool = false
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
		return _only.has(name) and _only.find(name) % _parts == _part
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
	await _moments()
	await _falls()
	await _life()
	await _cast()
	print("SHOTS %d saved" % _count)
	if game != null:
		game.queue_free()
	await create_timer(0.5).timeout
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
		await _search(72, 1, 2, "wall_run", func() -> bool: return game.run.rider.state == RiderSim.State.WALL and game.run.rider.state_time > 0.5)
		await _save("wall")
	if _mine("awning"):
		await _search(75, 1, 1, "awning_hop", _just_bounced)
		await _save("awning")
	if _mine("ravine"):
		await _ride(76, 1, 0, 0)
		_until(func() -> bool: return _over_ravine(), 120.0)
		await _save("ravine")
	if _mine("water"):
		await _search(77, 2, 1, "channel", func() -> bool: return game.run.rider.on_water and game.run.rider.speed > 20.0)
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
			while game.run.chaser.is_active() and not _guard_close() and game.run.rider.state != RiderSim.State.CRASH:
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
		for i: int in 60:
			if game.mode != Game.Mode.RESULTS:
				_idle(0.1)
		_idle(0.6)
		game.ui.story.skip()
		_idle(1.2)
		await _save("results")
	await _journey()
	for name: String in ["goals", "riders", "workshop", "settings", "journey", "daily"]:
		if _mine(name):
			await _title(1)
			game.profile.flowers = 1480
			game.profile.level = 5
			game.profile.goals_done = ["lose_storm"]
			game.profile.totals = {"rope_metres": 88.0}
			game.profile.kites = ["patang", "peacock"]
			game.profile.glide_level = 1
			game.profile.place = 4
			game.profile.start_place = 3
			game.profile.daily_tries = 1
			game.profile.daily_best = 870.0
			game._on_action(name, null)
			_idle(0.6)
			await _save(name)
			await _set_size(1280, 960)
			_idle(0.1)
			await _save(name + "_4x3")
			await _set_size(1600, 720)


## The story in pictures, the first start, and a ghost next to her.
func _journey() -> void:
	if _mine("story"):
		await _title(2)
		game.ui.story.play(0, "", true)
		_idle(4.2)
		await _save("story")
	if _mine("strip_story"):
		await _title(1)
		game.ui.title.close()
		var next: PackedInt32Array = PackedInt32Array([0])
		game.ui.story.play(0, game.journey.title(0), false)
		_idle(4.0)
		await _strip("strip_story", func() -> void:
			next[0] = mini(next[0] + 1, 7)
			game.ui.story.play(next[0], game.journey.title(next[0]), false)
			_idle(5.4 if next[0] == 7 else 3.4))
	if _mine("strip_ghost"):
		await _title(1)
		game.daily.day = "2026-01-14"
		game.profile.daily_day = "2026-01-14"
		game.ui.title.close()
		game.start_daily()
		_idle(0.6)
		bot = Bot.new(1, 1.0)
		while game.run.time < 16.0 and game.run.rider.state != RiderSim.State.CRASH:
			_one(true)
		game._bank_daily()
		game.start_daily()
		_idle(0.6)
		bot = Bot.new(7, 0.5)
		while game.run.time < 7.0 and game.run.rider.state != RiderSim.State.CRASH:
			_one(true)
		await _strip("strip_ghost", func() -> void: _play(0.5, true))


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


## The new moments of the upgrade, eight frames each, for docs/FUN_REVIEW.md.
func _moments() -> void:
	await _moment("strip_launch", ["go_drop", "lip_leap", "lip_leap"], SimEvents.Type.LAUNCH, 0.35, 0.2, 0, 2)
	await _moment("strip_route", ["go_lip", "route_roofs"], SimEvents.Type.ROOF_ON, 0.9, 0.5, 0, 2)
	await _moment("strip_ropes", ["go_lip", "route_ropes"], SimEvents.Type.ROPE_ON, 0.9, 0.5, 1, 1)
	await _moment("strip_near", ["go_lip", "rock_dance", "beam_rock"], SimEvents.Type.NEAR_MISS, 0.4, 0.12, 0, 1)
	await _moment("strip_cut", ["go_kite", "kite_crest", "kite_crest"], SimEvents.Type.CUT, 0.75, 0.2, 0, 2)
	await _moment("strip_snap", ["go_twin", "lip_awning", "kite_crest"], SimEvents.Type.SNAP, 0.6, 0.2, 0, 1, "loose")
	await _moment("strip_hunter", ["go_kite", "kite_hunt"], SimEvents.Type.HUNT, 0.2, 0.3, 0, 2)
	await _moment("strip_duel", ["go_kite"], SimEvents.Type.DUEL_WON, 1.5, 0.35, 0, 2, "bot", 9)
	await _moment("strip_duel_start", ["go_kite"], SimEvents.Type.DUEL_STRIKE, 1.6, 0.4, 2, 1, "bot", 9)
	await _moment("strip_duel_lost", ["go_kite"], SimEvents.Type.DUEL_LOST, 0.3, 0.35, 0, 1, "none", 9)
	await _moment("strip_perfect", ["go_drop", "lip_leap"], SimEvents.Type.LAND_PERFECT, 0.25, 0.08, 0, 1)
	await _moment("strip_sloppy", ["go_drop", "lip_leap"], SimEvents.Type.LAND_SLOPPY, 0.35, 0.16, 0, 2, "late")
	await _moment("strip_pair", ["go_drop", "lip_pair"], SimEvents.Type.LAND_PERFECT, 1.2, 0.2, 0, 1, "pair")
	await _moment("strip_sway", ["go_kite", "kite_pair", "kite_pair"], SimEvents.Type.CUT, 0.9, 0.2, 0, 1, "sway")
	await _moment("strip_beam", ["go_lip", "beam_gate"], SimEvents.Type.BEAM, 0.9, 0.2, 0, 2)
	await _moment("strip_cart", ["go_lip", "cart_road"], SimEvents.Type.CART, 0.8, 0.2, 0, 1, "hay")
	await _moment("strip_break", ["go_twin", "rope_rocks", "rock_dance"], SimEvents.Type.ROCK_BREAK, 0.5, 0.15, 0, 1, "idle")
	await _moment("strip_crumble", ["go_lip", "crumble_shelf"], SimEvents.Type.CRUMBLE_CRACK, 0.35, 0.2, 1, 1, "none")
	await _moment("strip_lasso", ["go_lip"], SimEvents.Type.LASSO_MISS, 1.35, 0.22, 0, 2, "bot", 0)
	await _moment("strip_shortcut", ["go_lip"], SimEvents.Type.SHORTCUT_PASSED, 1.7, 0.28, 0, 1, "bot", 1)
	await _big("strip_rooftops", MomentSim.ROOFTOPS, 1, 1)
	await _big("strip_storm", MomentSim.STORM, 0, 2)
	await _big("strip_festival", MomentSim.FESTIVAL, 0, 1)
	await _big("strip_caravan", MomentSim.CARAVAN, 0, 2)
	await _big("strip_bridge", MomentSim.BRIDGE, 1, 1)
	await _big("strip_well", MomentSim.WELL, 2, 0)
	await _moment("strip_beat", ["go_drop", "lip_leap", "lip_leap"], SimEvents.Type.BEAT, 0.9, 0.2, 0, 2, "bot", -1, "kabir")
	await _moment("strip_hop", ["go_drop", "kite_crest", "lip_leap"], SimEvents.Type.AIR_JUMP, 0.5, 0.17, 1, 1, "hop", -1, "tara")
	await _moment("strip_smash", ["go_twin", "rope_rocks", "rock_dance"], SimEvents.Type.ROCK_BREAK, 0.4, 0.14, 0, 0, "none", -1, "dadi")
	await _moment("strip_place", ["go_lip"], SimEvents.Type.PLACE, 5.2, 0.85, 0, 1, "bot", 8)
	await _moment("strip_second", ["go_lip"], SimEvents.Type.SECOND_RIDER, 0.9, 0.35, 2, 1, "slow", 2)


## Looks for the event in a copy of the run, then lets the real game replay
## the same button presses and takes pictures around that moment.
func _moment(name: String, plan: Array, event: SimEvents.Type, lead: float, gap: float, region: int, time: int, player: String = "bot", special: int = -1, rider: String = "mira") -> void:
	if not _mine(name):
		return
	await _title(time)
	game.profile.rider = rider
	game.profile.knows_jump = true
	game.profile.knows_flip = true
	game.profile.knows_string = name != "strip_cut"
	game._held_region = region
	game._held_weather = 0
	if event == SimEvents.Type.PLACE:
		# Leave some room before the gate, the rooftops come first.
		game._held_region = -1
	game.next_plan = PackedStringArray(plan)
	game.ui.title.close()
	for s: int in range(1, 160):
		var inputs: PackedByteArray = PackedByteArray()
		_stage(s, special)
		var found: int = _scout(Copies.copy_run(game.run), event, player, s, inputs)
		if found < 0:
			continue
		_stage(s, special)
		for i: int in 40:
			game.view.update(1.0 / 60.0, 1.0)
		while _steps() < found - int(lead / DT):
			_replay(inputs)
		await _strip(name, func() -> void:
			for i: int in int(gap / DT):
				_replay(inputs))
		return
	print("SHOTS WARNING: moment not found for " + name)


## All four riders side by side, as black shapes, and their eight faces.
func _cast() -> void:
	for look: String in ["cast", "cast_black", "cast_faces"]:
		if not _mine(look):
			continue
		var stage: Node2D = Node2D.new()
		var back: ColorRect = ColorRect.new()
		back.color = Color("#F3C98F")
		back.size = Vector2(_size)
		stage.add_child(back)
		# In front of whatever part of the game is still there.
		stage.z_index = 4000
		if game != null:
			game.queue_free()
			game = null
		root.add_child(stage)
		RenderingServer.global_shader_parameter_set("g_light", Vector4(1, 1, 1, 1) if look != "cast_black" else Vector4(0, 0, 0, 1))
		RenderingServer.global_shader_parameter_set("g_rider", Vector4(1, 1, 1, 0) if look != "cast_black" else Vector4(0, 0, 0, 0))
		var riders: Array = Content.read("res://content/riders.json")["riders"]
		var tuning: Tuning = Tuning.load_default()
		var count: int = 32 if look == "cast_faces" else 8
		for i: int in count:
			var events: SimEvents = SimEvents.new()
			var stats: RunStats = RunStats.new()
			var rider: RiderSim = RiderSim.new(tuning, Terrain.new(1, tuning), events, Tricks.new(tuning, events, stats), stats)
			var view: RiderView = RiderView.new()
			var box: Control = Control.new()
			var holder: Node2D = Node2D.new()
			stage.add_child(box)
			box.add_child(holder)
			holder.add_child(view)
			rider.state = RiderSim.State.GROUND
			if look == "cast_faces":
				var row: int = floori(i / 8.0)
				view.wear(riders[row])
				view.feel(i % 8 as RiderView.Mood if i % 8 < 7 else RiderView.Mood.CALM, 99.0)
				box.position = Vector2(200.0 * (i % 8), 180.0 * row)
				box.size = Vector2(198, 178)
				box.clip_contents = true
				holder.scale = Vector2.ONE * 190.0
			else:
				view.wear(riders[i % 4])
				holder.scale = Vector2.ONE * 105.0
				holder.position = Vector2(220.0 + 390.0 * (i % 4), 335.0 + 355.0 * floori(i / 4.0))
				if i >= 4:
					rider.state = RiderSim.State.SIT if i == 4 or i == 6 else RiderSim.State.AIR
			rider.vx = 15.0
			rider.speed = 15.0
			for n: int in 90:
				view.kite = Vector2(-3.0, -4.6)
				view.update(1.0 / 60.0, rider, Vector2.ZERO, 0.0, false)
			if look == "cast_faces":
				holder.position = Vector2(84, 96) - view.joints[FallBody.Joint.HEAD] * 190.0
		await _save(look)
		stage.queue_free()
		await process_frame


## Every reason for a fall and every variation of it, eight frames each.
## Every small living thing: calm, noticing her, and a moment later.
func _life() -> void:
	for kind: String in ["goats", "dog", "cat", "lizard", "peacock", "hens", "gerbils", "beetle", "butterflies", "fireflies", "tumbleweed", "eagle", "children", "carrier", "tea", "washing", "heron"]:
		if not _mine("life_" + kind):
			continue
		var night: bool = kind == "fireflies"
		await _ride(31, 0 if kind != "heron" else 2, 4 if night else 1, 0)
		game.view.life.wanted = kind
		game.view.life.forget()
		var sheet: Image = Image.create_empty(1650, 460, false, Image.FORMAT_RGB8)
		for k: int in 3:
			var when: float = 0.42 * float(k)
			if k == 0:
				_until(func() -> bool: return game.view.life.awake(0.0).x > game.view.camera.left() + 3.5 and game.run.rider.is_grounded(), 25.0)
			else:
				_play(0.42, true)
			var at: Vector2 = game.view.life.awake(when) - Vector2(0, 1.2)
			var image: Image = await _capture()
			var unit: float = float(image.get_width()) / game.view.camera.shown_width()
			var p: Vector2 = (at - Vector2(game.view.camera.left(), game.view.camera.top())) * unit
			image.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(image, Rect2i(clampi(int(p.x) - 300, 0, 1050), clampi(int(p.y) - 250, 0, 260), 545, 460), Vector2i(550 * k, 0))
		sheet.save_png(ProjectSettings.globalize_path(out + "life_" + kind + ".png"))
		_count += 1


func _falls() -> void:
	for v: int in 3:
		await _fall("fall_landing_%d" % (v + 1), RiderSim.Fall.LANDING, v, ["go_drop", "lip_leap"], -1, [1, 2, 0][v])
		await _fall("fall_rock_%d" % (v + 1), RiderSim.Fall.ROCK, v, ["go_lip", "rock_dance", "rock_dance"], Element.Kind.ROCK, [2, 1, 3][v])
		await _fall("fall_pot_%d" % (v + 1), RiderSim.Fall.POT, v, ["go_lip", "rock_dance", "rock_dance", "rock_dance"], Element.Kind.POT, [1, 2, 0][v])
	await _fall("fall_cart", RiderSim.Fall.CART, 0, ["go_lip", "cart_road"], Element.Kind.CART, 1)
	await _fall("fall_gate", RiderSim.Fall.BEAM, 0, ["go_lip", "beam_gate"], Element.Kind.BEAM, 2)
	await _fall("fall_ravine", RiderSim.Fall.RAVINE, 0, ["go_lip", "ravine_leap", "lip_leap"], Element.Kind.RAVINE, 1)
	await _fall("fall_caught_1", RiderSim.Fall.CAUGHT, 0, ["go_lip"], -1, 2)
	await _fall("fall_caught_2", RiderSim.Fall.CAUGHT, 1, ["go_lip"], -1, 1)
	await _fall("fall_storm", RiderSim.Fall.STORM, 0, ["go_drop"], -1, 2)
	await _ends()


## The last pose of all falls side by side, and the same as black shapes.
func _ends() -> void:
	if not _mine("fall_ends"):
		return
	const SIZE: Vector2i = Vector2i(384, 340)
	var sheet: Image = Image.create_empty(SIZE.x * 5, SIZE.y * 6, false, Image.FORMAT_RGB8)
	var falls: Array = [[RiderSim.Fall.LANDING, 0, -1], [RiderSim.Fall.LANDING, 1, -1], [RiderSim.Fall.LANDING, 2, -1], [RiderSim.Fall.ROCK, 0, Element.Kind.ROCK], [RiderSim.Fall.ROCK, 1, Element.Kind.ROCK],
		[RiderSim.Fall.ROCK, 2, Element.Kind.ROCK], [RiderSim.Fall.POT, 0, Element.Kind.POT], [RiderSim.Fall.POT, 1, Element.Kind.POT], [RiderSim.Fall.POT, 2, Element.Kind.POT], [RiderSim.Fall.CART, 0, Element.Kind.CART],
		[RiderSim.Fall.BEAM, 0, Element.Kind.BEAM], [RiderSim.Fall.RAVINE, 0, Element.Kind.RAVINE], [RiderSim.Fall.CAUGHT, 0, -1], [RiderSim.Fall.CAUGHT, 1, -1], [RiderSim.Fall.STORM, 0, -1]]
	for i: int in falls.size():
		var plan: Array = ["go_drop", "lip_leap"]
		match int(falls[i][2]):
			Element.Kind.ROCK, Element.Kind.POT:
				plan = ["go_lip", "rock_dance", "rock_dance", "rock_dance"]
			Element.Kind.CART:
				plan = ["go_lip", "cart_road"]
			Element.Kind.BEAM:
				plan = ["go_lip", "beam_gate"]
			Element.Kind.RAVINE:
				plan = ["go_lip", "ravine_leap", "lip_leap"]
		if not await _fall_down(falls[i][0], falls[i][1], plan, falls[i][2], 1):
			continue
		_same_game = true
		var fall: FallBody = game.view.fall
		_play(0.10, false)
		_play(fall.length() + 0.45, false)
		game.ui.visible = false
		var corner: Vector2i = Vector2i(i % 5, i / 5 * 2) * SIZE
		sheet.blit_rect(await _around_her(SIZE), Rect2i(Vector2i.ZERO, SIZE), corner)
		# Only her and what she holds, in black.
		var hidden: Array[CanvasItem] = []
		_only_her(game.view, hidden)
		RenderingServer.set_default_clear_color(Color.WHITE)
		var image: Image = await _around_her(SIZE)
		for y: int in SIZE.y:
			for x: int in SIZE.x:
				var tone: Color = image.get_pixel(x, y)
				image.set_pixel(x, y, Color.WHITE if minf(tone.r, minf(tone.g, tone.b)) > 0.985 else Color.BLACK)
		sheet.blit_rect(image, Rect2i(Vector2i.ZERO, SIZE), corner + Vector2i(0, SIZE.y))
		for item: CanvasItem in hidden:
			item.visible = true
		game.ui.visible = true
		game.view.fall.forced = -1
	_same_game = false
	sheet.save_png(ProjectSettings.globalize_path(out + "fall_ends.png"))
	_count += 1


func _around_her(size: Vector2i) -> Image:
	var image: Image = await _capture()
	image.convert(Image.FORMAT_RGB8)
	var middle: Vector2 = game.view.camera.to_screen(game.view.fall.p[FallBody.Joint.HIP] + Vector2(0.2, -0.3), Vector2(image.get_size()))
	return image.get_region(Rect2i(Vector2i(middle) - size / 2, size))


## Hides everything that is not on the way to her.
func _only_her(node: Node, hidden: Array[CanvasItem]) -> void:
	for child: Node in node.get_children():
		if child == game.view.rider_view or child == game.view.fall:
			continue
		if child.is_ancestor_of(game.view.fall):
			_only_her(child, hidden)
		elif child is CanvasItem and (child as CanvasItem).visible:
			(child as CanvasItem).visible = false
			hidden.append(child)


func _fall(name: String, why: RiderSim.Fall, variant: int, plan: Array, kind: int, time: int) -> void:
	if not _mine(name):
		return
	if not await _fall_down(why, variant, plan, kind, time):
		print("SHOTS WARNING: no place for " + name)
		return
	_play(0.10, false)
	var gap: float = game.view.fall.length() / 7.6
	await _strip(name, func() -> void: _play(gap, false))
	game.view.fall.forced = -1


## Rides to a fitting place and lets her fall there.
func _fall_down(why: RiderSim.Fall, variant: int, plan: Array, kind: int, time: int) -> bool:
	await _title(time)
	game.profile.knows_jump = true
	game.profile.knows_flip = true
	game.profile.knows_string = true
	game._held_region = 0
	game._held_weather = 0
	game.next_plan = PackedStringArray(plan)
	game.ui.title.close()
	for s: int in range(1, 90):
		_stage(s, -1)
		bot = Bot.new(s)
		var rider: RiderSim = game.run.rider
		var goal: float = 230.0
		if kind >= 0:
			goal = 1.0e9
			while rider.x < 700.0 and rider.state != RiderSim.State.CRASH and goal > 1.0e8:
				_one(true)
				for e: Element in game.run.terrain.elements:
					if e.kind == kind and e.x0 > rider.x + 30.0:
						e.broken = kind == Element.Kind.POT and rider.x > e.x0 - 1.0
						goal = e.x0 + ((e.x1 - e.x0) * 0.45 if kind == Element.Kind.RAVINE else -0.1)
						break
		while rider.x < goal - 0.4 and rider.state != RiderSim.State.CRASH and rider.x < 900.0:
			_one(true)
		if rider.state == RiderSim.State.CRASH or absf(rider.x - goal) > 1.5:
			continue
		if why != RiderSim.Fall.RAVINE:
			rider.y = game.run.terrain.y_at(rider.x) - (1.5 if why == RiderSim.Fall.BEAM else 0.0)
		else:
			rider.y = maxf(rider.y, game.run.terrain.y_at(goal - 9.0))
		rider.vx = clampf(rider.vx, 17.0, 23.0)
		rider.vy = 2.0
		rider.state = RiderSim.State.GROUND
		rider.angle = atan(game.run.terrain.slope_at(rider.x)) + (0.9 if why == RiderSim.Fall.LANDING else 0.0)
		game.view.fall.forced = variant
		game.run.second_chances = 0
		game.view.update(1.0 / 120.0, 1.0)
		if why == RiderSim.Fall.POT:
			for e: Element in game.run.terrain.elements:
				e.broken = e.broken or (e.kind == Element.Kind.POT and absf(e.x0 - rider.x) < 3.0)
		rider.crash(why)
		return true
	return false



## One big moment from its beginning to its end, eight frames.
func _big(name: String, kind: int, region: int, time: int) -> void:
	if not _mine(name):
		return
	await _title(time)
	game.profile.knows_jump = true
	game.profile.knows_flip = true
	game.profile.knows_string = true
	game._held_region = region
	game._held_weather = 0
	game.ui.title.close()
	for s: int in range(1, 60):
		var inputs: PackedByteArray = PackedByteArray()
		_stage_big(s, kind)
		var run: RunSim = Copies.copy_run(game.run)
		var scout: Bot = Bot.new(s, 0.8)
		var from: int = -1
		var to: int = -1
		for i: int in 120 * 60:
			scout.step(run, run.rider.x + maxf(run.rider.vx * CameraRig.SEE_AHEAD, 23.0))
			inputs.append(int(scout.pressed) | (int(scout.released) << 1) | (int(scout.held) << 2))
			run.step(scout.pressed, scout.released, scout.held)
			run.events.clear()
			if run.rider.state == RiderSim.State.CRASH:
				break
			if from < 0 and run.moment.kind == kind:
				from = i
			if run.stats.moments > 0:
				to = i
				break
		if to < 0 or not _best(run, kind):
			continue
		_stage_big(s, kind)
		for i: int in 40:
			game.view.update(1.0 / 60.0, 1.0)
		while _steps() < from + 230:
			_replay(inputs)
		var gap: int = (to + 60 - from - 230) >> 3
		await _strip(name, func() -> void:
			for i: int in gap:
				_replay(inputs))
		return
	print("SHOTS WARNING: moment not found for " + name)


## A ride that shows what the moment is about.
func _best(run: RunSim, kind: int) -> bool:
	match kind:
		MomentSim.ROOFTOPS:
			return run.stats.roof_row >= 3
		MomentSim.FESTIVAL:
			return run.stats.cuts_in_jump >= 2
		MomentSim.CARAVAN:
			return run.stats.camel_row >= 3
	return true


func _stage_big(s: int, kind: int) -> void:
	game.next_seed = s
	game.next_plan = PackedStringArray(["go_lip"])
	game._new_run(false)
	game.mode = Game.Mode.RUN
	game.ui.hud.open()
	game.run.terrain.wanted_moments = PackedInt32Array([kind])
	game.run.terrain.begin_moment_soon()
	game.run.terrain.ensure(100.0 + RunSim.GENERATE_AHEAD, 100.0)
	game.run.rider.place(100.0, 20.0)
	game.view.show_run(game.run, 0.0)


func _stage(s: int, special: int) -> void:
	game.next_seed = s
	game._new_run(false)
	game.mode = Game.Mode.RUN
	game.ui.hud.open()
	var run: RunSim = game.run
	if special >= 0:
		var at: float = 1000.0 if special < 8 else 300.0 if special == 9 else 500.0
		if special < 8:
			run.terrain.postpone_moments()
		run.terrain.ensure(at + 20.0, at)
		run.rider.place(at, 21.0)
		if special == ChaserSim.Habit.SHORTCUT:
			run.terrain._plan = PackedStringArray(["guard_road", "guard_road", "guard_road"])
		run.terrain.ensure(run.rider.x + RunSim.GENERATE_AHEAD, run.rider.x)
		if special < 8:
			run.chaser.start(run.rider, special)
		elif special == 9:
			run.duel.start(run.rider, 0)
		game.view.show_run(run, 0.0)


## Plays the copy and writes down every press. Returns the step of the event.
func _scout(run: RunSim, event: SimEvents.Type, player: String, s: int, inputs: PackedByteArray) -> int:
	var scout: Bot = Bot.new(s, 0.0 if player == "loose" else 0.8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = s
	var hold: int = rng.randi_range(20, 150)
	var armed: bool = false
	var near: float = rng.randf_range(8.0, 34.0)
	if player == "hay":
		hold = rng.randi_range(3, 40)
	var found: int = -1
	var tapped: int = 0
	for i: int in 120 * 45:
		var ribbons: int = run.tricks.ribbons
		if player == "late" and ribbons >= 2 and run.rider.is_flying():
			armed = true
		if player == "idle" and ribbons >= 2 and run.rider.is_grounded():
			armed = true
		if player == "hay" and not armed:
			for e: Element in run.terrain.elements:
				if e.kind == Element.Kind.CART and e.x0 > run.rider.x and e.x0 - run.rider.x < near and run.rider.is_grounded():
					armed = true
		if not armed:
			if player == "hop" and run.rider.state == RiderSim.State.AIR and run.rider.air_time > 0.55 and run.rider.air_jumps > 0:
				# One quick tap in the middle of a flight.
				tapped += 1
				scout.pressed = tapped == 1
				scout.released = tapped == 6
				scout.held = tapped < 6
			elif player != "none" and (player != "slow" or i % 120 < 60):
				tapped = 0
				scout.step(run, run.rider.x + maxf(run.rider.vx * CameraRig.SEE_AHEAD, 23.0))
			elif scout.held:
				scout.held = false
		else:
			# From here on a clumsy player: one hold of the wrong length, or none.
			var want: bool = player != "idle" and hold > 0
			scout.pressed = want and not scout.held
			scout.released = scout.held and not want
			scout.held = want
			hold -= 1
		inputs.append(int(scout.pressed) | (int(scout.released) << 1) | (int(scout.held) << 2))
		run.step(scout.pressed, scout.released, scout.held)
		for k: int in run.events.count:
			if run.events.types[k] == event and found < 0:
				if (player == "pair" or player == "sway") and not _shows(run, player):
					continue
				if (event == SimEvents.Type.SNAP or event == SimEvents.Type.LAND_SLOPPY) and ribbons < 2:
					return -1
				# The very first crest is small, show one at full speed.
				if event == SimEvents.Type.LAUNCH and run.rider.x < 130.0:
					continue
				found = i
		run.events.clear()
		if player == "slow":
			# Both camels close enough to be seen.
			var chaser: ChaserSim = run.chaser
			found = -1
			if chaser.has_second() and run.rider.x - minf(chaser.x, chaser.second_x) < 15.0:
				return i
		if run.rider.state == RiderSim.State.CRASH:
			return found
		if found >= 0 and i > found + 200:
			return found
	return -1


## The event belongs to what the strip is about: the swaying kite she has just
## cut, or the two rocks she has just flown over.
func _shows(run: RunSim, what: String) -> bool:
	for e: Element in run.terrain.elements:
		if what == "sway" and e.kind == Element.Kind.RIVAL and e.mood == Element.Mood.SWAY and e.cut and e.touch < 0.1:
			return true
		if what == "pair" and e.paired and not e.broken and run.rider.x > e.x1 and run.rider.x < e.x1 + 25.0 and run.rider.prev_x > e.x1:
			return true
	return false


func _steps() -> int:
	return roundi(game.run.time / DT)


func _replay(inputs: PackedByteArray) -> void:
	var i: int = _steps()
	var b: int = inputs[i] if i < inputs.size() else 0
	game._pressed = b & 1 != 0
	game._released = b & 2 != 0
	game._held = b & 4 != 0
	# The scout heard no music, only its own even beat.
	game.run.rider.hear_beat(fposmod(game.run.time, 1.1), 1.1)
	# A hair less than one step, so there are never two steps in one tick.
	game.tick(DT * 0.999)
	if game.view.hidden_rivals() > 0 and not _told:
		_told = true
		print("SHOTS WARNING: a rival in the picture is not drawn")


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
	if _same_game and game != null and game.mode != Game.Mode.LOADING:
		# Loading again for each fall of one sheet takes longer than the falls.
		game.go_home()
		while game.mode != Game.Mode.TITLE:
			game.tick(1.0 / 60.0)
		game._held_time = time
		_idle(1.0)
		return
	await _fresh_game()
	game._held_time = time
	while game.mode == Game.Mode.LOADING:
		game.tick(1.0 / 60.0)
	game.sound.rest(true)
	game.ui.story.close()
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


## Rides one track after the other, with the right piece of road, until the moment comes.
func _search(seed_value: int, region: int, time: int, piece: String, done: Callable) -> void:
	for s: int in 12:
		await _ride(seed_value + s, region, time, 0)
		game.next_plan = PackedStringArray(["go_lip", piece, piece])
		game._new_run(false)
		for i: int in int(16.0 / DT):
			if done.call():
				return
			if game.run.rider.state == RiderSim.State.CRASH:
				break
			_one(true)
	print("SHOTS WARNING: moment not found, picture %d" % _index)


func _until(done: Callable, seconds: float, with_bot: bool = true) -> void:
	for i: int in int(seconds / DT):
		if done.call():
			return
		if game.run.rider.state == RiderSim.State.CRASH:
			game.run.rider.recover()
		_one(with_bot)
	print("SHOTS WARNING: moment not found, picture %d" % _index)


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
	print("SHOT %s at %d s" % [name, floori(Time.get_ticks_msec() / 1000.0)])
	var sheet: Image = Image.create_empty(1600, 1440, false, Image.FORMAT_RGB8)
	for k: int in 8:
		var image: Image = await _capture()
		image.convert(Image.FORMAT_RGB8)
		image.resize(800, 360, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(image, Rect2i(0, 0, 800, 360), Vector2i(800 * (k % 2), 360 * floori(k / 2.0)))
		next.call()
	sheet.save_png(ProjectSettings.globalize_path(out + name + ".png"))
	_count += 1
