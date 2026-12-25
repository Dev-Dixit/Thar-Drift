extends SceneTree
## Measures whether the game is exciting, not whether it works. Three automatic
## players ride the same seeds: a skilled one, a cautious one that only jumps
## over dangers, and one that never touches the screen.
## Run: godot --headless --path . -s tests/fun_report.gd
## New interactive events and elements must be added to the lists below.

const SEEDS: int = 60
const LIMIT: float = 6000.0
const PLAYER_EVENTS: PackedStringArray = [
	"JUMP", "FLIP", "LAUNCH", "ROPE_ON", "WALL_ON", "AWNING", "GLIDE_ON",
	"ROCK_BREAK", "POT", "RAVINE", "WATER_ON", "CHASE_ON",
	"NEAR_MISS", "ROOF_ON", "BEAM", "CART", "CART_BREAK", "CRUMBLE",
	"CUT", "SNAP", "DUEL_ON", "DUEL_CUT", "LASSO_THROW", "SHORTCUT",
	"MOMENT_ON", "CAMEL", "STORM_BACK", "BONK",
	"BEAT", "AIR_JUMP",
]
const NOT_PLAY: PackedStringArray = ["FLOWERS", "POST", "DUEL", "MOMENT", "PLACE"]
const BIG_AIR: float = 0.5

var _passed: bool = true


func _initialize() -> void:
	var tuning: Tuning = Tuning.load_default()
	var skilled: Dictionary = _ride(tuning, "skilled")
	var cautious: Dictionary = _ride(tuning, "cautious")
	var idle: Dictionary = _ride(tuning, "idle")
	print("FUN REPORT, %d seeds, stops at %d m" % [SEEDS, int(LIMIT)])
	_line("empty road: nothing to ride, reach or avoid in the next 2 s", skilled["empty"], 0.0, 20.0, "% of time")
	_line("quiet gap: 9 of 10 gaps between moments are shorter than", skilled["gap90"], 0.0, 2.5, "s")
	_line("big launches from dunes without jumping", cautious["launches"], 4.0, 9.0, "per km")
	_line("different things to play with in the first 1,000 m", _first_km(tuning), 6.0, 99.0, "kinds")
	_line("boosted, so rocks cannot hurt", skilled["boost"], 0.0, 25.0, "% of time")
	_line("combo at its maximum of 8", skilled["maxed"], 0.0, 8.0, "% of time")
	_line("skilled player, middle run", skilled["median"], 2200.0, 4500.0, "m")
	_line("cautious player, middle run", cautious["median"], 700.0, 1500.0, "m")
	_line("nobody touching the screen, middle run", idle["median"], 0.0, 400.0, "m")
	print("FUN: ALL PASS" if _passed else "FUN: FAILED")
	quit(0 if _passed else 1)


func _line(what: String, value: float, low: float, high: float, unit: String) -> void:
	var ok: bool = value >= low and value <= high
	_passed = _passed and ok
	print("%s | %s: %.1f %s (target %.1f to %.1f)" % ["PASS" if ok else "FAIL", what, value, unit, low, high])


func _ride(tuning: Tuning, who: String) -> Dictionary:
	var ends: Array[float] = []
	var gaps: Array[float] = []
	var samples: int = 0
	var empty: int = 0
	var boosted: int = 0
	var maxed: int = 0
	var launches: int = 0
	var metres: float = 0.0
	for s: int in SEEDS:
		var run: RunSim = RunSim.new(s, tuning, 0.4)
		var bot: Bot = Bot.new(s)
		var camera: CameraRig = CameraRig.new(tuning)
		camera.snap(run.terrain, 0.0, run.rider.y, 0.0)
		run.rider.push_off()
		var last: float = 0.0
		var steps: int = 0
		var launched: bool = false
		while not run.over and run.rider.x < LIMIT and steps < 90000:
			steps += 1
			match who:
				"skilled":
					bot.step(run, camera.right())
					run.step(bot.pressed, bot.released, bot.held)
				"cautious":
					run.step(_must_jump(run, bot, camera.right()), false, false)
				_:
					run.step(false, false, false)
			for i: int in run.events.count:
				var name: String = SimEvents.Type.keys()[run.events.types[i]]
				if name == "LAUNCH":
					launched = true
				elif name == "JUMP":
					launched = false
				if PLAYER_EVENTS.has(name) and name != "LAUNCH":
					if run.time > 3.0:
						gaps.append(run.time - last)
					last = run.time
			run.events.clear()
			if launched and run.rider.state == RiderSim.State.AIR and run.rider.air_time >= BIG_AIR:
				launches += 1
				launched = false
				gaps.append(run.time - last)
				last = run.time
			if run.rider.is_grounded():
				launched = false
			if steps % 2 == 0:
				camera.follow_chase(1.0 / 60.0, run.chaser.state == ChaserSim.State.CHASE)
				camera.update(1.0 / 60.0, run.terrain, run.rider.x, run.rider.y, run.rider.vx)
			if steps % 12 == 0 and run.time > 3.0:
				samples += 1
				empty += 1 if _nothing_ahead(run) else 0
				boosted += 1 if run.rider.boost_time > 0.0 else 0
				maxed += 1 if run.tricks.ribbons >= Tricks.MAX_RIBBONS else 0
		ends.append(run.rider.x)
		metres += run.rider.x
	ends.sort()
	gaps.sort()
	return {
		"median": ends[ends.size() >> 1],
		"gap90": gaps[int(float(gaps.size() - 1) * 0.9)] if not gaps.is_empty() else 999.0,
		"empty": 100.0 * float(empty) / float(maxi(samples, 1)),
		"boost": 100.0 * float(boosted) / float(maxi(samples, 1)),
		"maxed": 100.0 * float(maxed) / float(maxi(samples, 1)),
		"launches": 1000.0 * float(launches) / metres,
	}


func _must_jump(run: RunSim, bot: Bot, view_right: float) -> bool:
	var rider: RiderSim = run.rider
	if rider.state != RiderSim.State.GROUND or rider.boost_time > 0.0:
		return false
	var danger: Element = bot._danger(run, rider.x, view_right)
	if danger == null:
		return false
	return danger.x0 - rider.x < (3.0 if danger.kind == Element.Kind.RAVINE else rider.vx * 0.33)


func _nothing_ahead(run: RunSim) -> bool:
	for e: Element in run.terrain.elements:
		if e.x0 > run.rider.x + run.rider.vx * 2.0:
			break
		if e.x1 > run.rider.x and not NOT_PLAY.has(Element.Kind.keys()[e.kind]):
			return false
	return true


## Average number of different playable elements a new player meets early on.
func _first_km(tuning: Tuning) -> float:
	var total: int = 0
	for s: int in SEEDS:
		var terrain: Terrain = Terrain.new(s, tuning)
		var kinds: Dictionary = {}
		var x: float = 0.0
		while x < 1000.0:
			terrain.ensure(x + 200.0, x)
			for e: Element in terrain.elements:
				if e.x0 < 1000.0 and not NOT_PLAY.has(Element.Kind.keys()[e.kind]):
					kinds[e.kind] = true
			x += 40.0
		total += kinds.size()
	return float(total) / float(SEEDS)
