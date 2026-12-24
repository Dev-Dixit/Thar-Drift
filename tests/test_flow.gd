extends TouchCheck
## Plays the whole flow in the running game with touches, in real time.

const MIDDLE: Vector2 = Vector2(700, 300)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await open_game("user://test_flow.json")
	game.next_seed = 4
	expect(game.mode == Game.Mode.LOADING and game.ui.loading.visible, "does not begin with the loading screen")
	var loading: float = await until(func() -> bool: return game.mode == Game.Mode.TITLE, 20.0)
	expect(loading >= 1.15, "loading took %.2f s, shorter than 1.2 or never ended" % loading)
	await wait(1.0)
	expect(game.ui.title.visible and not game.ui.loading.visible, "no title after loading")
	await tap(MIDDLE)
	expect(game.mode == Game.Mode.RUN, "a tap on the title does not start the run")
	var ready: float = await until(func() -> bool: return game.run.rider.state == RiderSim.State.GROUND, 5.0)
	expect(ready >= 0.0 and ready < 1.5, "control only after %.2f s" % ready)
	await wait(1.6)
	expect(game.ui._hint.visible or game.profile.knows_jump, "no jump hint on the first run")
	await tap(MIDDLE)
	var jumped: float = await until(func() -> bool: return game.run.stats.jumps > 0, 0.5)
	expect(jumped >= 0.0, "a tap does not jump")
	await until(func() -> bool: return game.run.rider.is_grounded(), 6.0)
	# Pause with the button, resume, and see the count.
	await tap_on(TouchCheck.button_named(game.ui.hud, "Pause"))
	expect(game.mode == Game.Mode.PAUSED, "the pause button does not pause")
	await wait(0.4)
	var at: float = game.run.rider.x
	await wait(0.4)
	expect(at == game.run.rider.x, "the world moves during a pause")
	await tap_on(TouchCheck.button_named(game.ui.pause, "Resume"))
	expect(game.ui.pause.is_counting(), "no 3-2-1 after resume")
	var counted: float = await until(func() -> bool: return game.mode == Game.Mode.RUN, 5.0)
	expect(counted > 1.0, "the count ended after %.2f s" % counted)
	# Losing focus pauses by itself.
	game.auto_pause = true
	game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	expect(game.mode == Game.Mode.PAUSED, "losing focus does not pause")
	game.auto_pause = false
	await wait(0.3)
	game.go_back()
	await until(func() -> bool: return game.mode == Game.Mode.RUN, 5.0)
	# No more touches: sooner or later a rock is in the way.
	var fell: float = await until(func() -> bool: return game.run.rider.state == RiderSim.State.CRASH, 90.0)
	expect(fell >= 0.0, "never crashed")
	var shown: float = await until(func() -> bool: return game.mode == Game.Mode.RESULTS, 5.0)
	expect(shown >= 0.0, "no results after a crash")
	var metres: int = int(game.run.stats.distance)
	await wait(0.5)
	expect(game.ui.results.visible, "results are not visible")
	expect(game.profile.runs == 1 and game.profile.best_distance > 100.0, "the run was not counted")
	var from: int = Time.get_ticks_msec()
	await tap_on(TouchCheck.button_named(game.ui.results, "Ride again"))
	await until(func() -> bool: return game.mode == Game.Mode.RUN and game.run.rider.is_grounded(), 3.0)
	var again: float = float(Time.get_ticks_msec() - from) / 1000.0
	expect(game.mode == Game.Mode.RUN and again <= 0.6, "ride again took %.2f s" % again)
	await wait(1.0)
	expect(game.run.stats.distance > 5.0 and game.run.stats.distance < 60.0, "the new run does not move")
	await close_game()
	report("flow", problems.is_empty(), "loading %.1f s, control after %.2f s, crashed at %d m, ride again in %.2f s%s" % [loading, ready, metres, again, "" if problems.is_empty() else ", " + "; ".join(problems)])
	done()
