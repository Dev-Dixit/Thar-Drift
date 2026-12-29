extends Check
## No rival kite is drawn behind the combo label, the distance or the pause
## button. Works on 1.3.0 too, where it fails.

const FRAME: float = 1.0 / 60.0
## The labels in points of a picture 720 high: combo in the middle, distance
## and pause at the right edge, or with left hand the pause at the left edge.
const COMBO: Rect2 = Rect2(-190, 8, 380, 56)
const RIGHT: Rect2 = Rect2(-340, 20, 330, 74)
const LEFT: Rect2 = Rect2(10, 20, 80, 74)
const DUEL: Rect2 = Rect2(-200, 70, 400, 52)
## Half the cloth in metres, for a kite of size 1.
const CLOTH: float = 0.86


func _initialize() -> void:
	var tuning: Tuning = Tuning.load_default()
	var prize: Dictionary = Content.read("res://content/kites.json")["kites"][0]
	var seen: int = 0
	var behind: int = 0
	var worst: float = 0.0
	var slid: int = 0
	var faded: int = 0
	for aspect: float in [20.0 / 9.0, 4.0 / 3.0] as Array[float]:
		var screen: Vector2 = Vector2(720.0 * aspect, 720.0)
		for s: int in arg("runs", "8").to_int():
			var run: RunSim = RunSim.new(s, tuning, 0.4)
			var bot: Bot = Bot.new(s, 0.8)
			var camera: CameraRig = CameraRig.new(tuning)
			camera.aspect = aspect
			camera.snap(run.terrain, 0.0, run.rider.y, 0.0)
			var view: RivalView = RivalView.new()
			var six: bool = view.has_method("below_labels")
			view.forget(run)
			run.rider.push_off()
			var steps: int = 0
			var duel_shown: float = 0.0
			while run.rider.x < 3000.0 and not run.over and steps < 40000:
				steps += 1
				bot.step(run, camera.right())
				run.step(bot.pressed, bot.released, bot.held)
				if steps % 2 == 1:
					continue
				if camera.has_method("follow"):
					camera.call("follow", FRAME, run)
				else:
					camera.follow_chase(FRAME, run.chaser.is_active())
					camera.feel(FRAME, run.rider.state == RiderSim.State.GLIDE, run.rider.state == RiderSim.State.CRASH)
				camera.duel_y = run.duel.kite.y if run.duel.is_active() else 1.0e9
				camera.update(FRAME, run.terrain, run.rider.x, run.rider.y, run.rider.vx)
				run.events.clear()
				if six:
					view.callv("update", [FRAME, run, 1.0, camera.left(), camera.right(), prize, camera, screen])
				else:
					view.callv("update", [FRAME, run, 1.0, camera.left(), camera.right(), prize])
				# Its label needs a quarter of a second to appear.
				duel_shown = duel_shown + FRAME if run.duel.is_active() else 0.0
				for i: int in RivalView.POOL:
					var e: Element = view._shown[i]
					if e == null:
						continue
					var hit: float = _behind(camera, screen, view._kites[i], duel_shown > 0.25)
					if hit < -0.5:
						continue
					seen += 1
					slid += 1 if view._kites[i].bones[0].y > e.kite.y + 0.02 else 0
					var fade: Variant = view._kites[i]._material.get_shader_parameter("fade")
					faded += 1 if fade != null and float(fade) < 0.5 and not e.cut else 0
					behind += 1 if hit > 0.0 else 0
					worst = maxf(worst, hit)
				if run.duel.is_active():
					var hit: float = _behind(camera, screen, view._prize, duel_shown > 0.25)
					if hit >= -0.5:
						seen += 1
						behind += 1 if hit > 0.0 else 0
						worst = maxf(worst, hit)
			view.towers.free()
			view.free()
	report("labels", behind == 0 and seen > 2000, "a rival kite is behind a label in %d of %d drawn frames (0 allowed), %.0f points deep at worst; %d frames where it slid down its string, %d where it is faded" % [behind, seen, worst, slid, faded])
	done()


## How many points deep the cloth is behind a label, 0 if clear, -1 if the
## kite is not in the picture at all.
func _behind(camera: CameraRig, screen: Vector2, kite: Puppet, duel: bool) -> float:
	var bone: Vector4 = kite.bones[0]
	var at: Vector2 = _on_screen(camera, Vector2(bone.x, bone.y), screen)
	var r: float = CLOTH * bone.w * screen.x / camera.shown_width()
	if at.x < -r or at.x > screen.x + r or at.y < -r or at.y > screen.y + r:
		return -1.0
	# Faded away before it gets there.
	var fade: Variant = kite._material.get_shader_parameter("fade")
	if fade != null and float(fade) < 0.02:
		return 0.0
	var most: float = 0.0
	var labels: Array[Rect2] = [Rect2(COMBO.position + Vector2(screen.x * 0.5, 0), COMBO.size), Rect2(RIGHT.position + Vector2(screen.x, 0), RIGHT.size), LEFT]
	if duel:
		labels.append(Rect2(DUEL.position + Vector2(screen.x * 0.5, 0), DUEL.size))
	for box: Rect2 in labels:
		var near: Vector2 = at.clamp(box.position, box.end)
		most = maxf(most, r - at.distance_to(near))
	return most


func _on_screen(camera: CameraRig, at: Vector2, screen: Vector2) -> Vector2:
	if camera.has_method("to_screen"):
		return camera.call("to_screen", at, screen)
	return (at - Vector2(camera.left(), camera.top())) * screen.x / camera.shown_width()
