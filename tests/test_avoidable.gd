extends Check
## No crash may be unavoidable. Whenever the bot falls, the run is wound back
## a few seconds and other timings of the same single button are tried until
## one of them rides on past the place where she fell.

const RUNS: int = 40
const LIMIT: float = 5000.0
const EVERY: int = 60
const KEEP: int = 9


func _initialize() -> void:
	var tuning: Tuning = Tuning.load_default()
	var falls: int = 0
	var worst: int = 0
	var stuck: PackedStringArray = PackedStringArray()
	var from: int = arg("from", "0").to_int()
	for s: int in range(from, from + arg("runs", str(RUNS)).to_int()):
		var run: RunSim = RunSim.new(s, tuning, 0.4)
		var bot: Bot = Bot.new(s)
		run.rider.push_off()
		var past: Array[RunSim] = []
		var steps: int = 0
		while run.rider.state != RiderSim.State.CRASH and run.rider.x < LIMIT and steps < 60000:
			if steps % EVERY == 0:
				past.append(copy_run(run))
				if past.size() > KEEP:
					past.remove_at(0)
			bot.step(run, run.rider.x + maxf(run.rider.vx * CameraRig.SEE_AHEAD, 23.0))
			run.step(bot.pressed, bot.released, bot.held)
			run.events.clear()
			steps += 1
		if run.rider.state != RiderSim.State.CRASH:
			continue
		falls += 1
		var tries: int = _escape(past, s, run.rider.x + 25.0)
		worst = maxi(worst, tries)
		if tries < 0:
			stuck.append("seed %d %s at %d m" % [s, RiderSim.Fall.keys()[run.rider.fall], int(run.rider.x)])
	report("avoidable", stuck.is_empty() and falls > 0, "%d falls, all but %d avoidable with one button, hardest took %d tries%s" % [falls, stuck.size(), worst, "" if stuck.is_empty() else ": " + ", ".join(stuck)])
	done()


## How many attempts until one survives, or -1.
func _escape(past: Array[RunSim], s: int, goal: float) -> int:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = s
	for tries: int in 400:
		# Start close to the fall and go further back when that does not help.
		var back: int = 2 + floori(float(tries) / 60.0)
		var run: RunSim = copy_run(past[maxi(past.size() - back, 0)])
		var held: bool = false
		var left: int = rng.randi_range(0, 60)
		var pressed: bool = false
		var released: bool = run.rider._held
		for i: int in 1200:
			run.step(pressed, released, held)
			run.events.clear()
			pressed = false
			released = false
			if run.rider.state == RiderSim.State.CRASH:
				break
			if run.rider.x > goal and not run.rider.is_flying():
				return tries + 1
			left -= 1
			if left <= 0:
				held = not held
				pressed = held
				released = not held
				left = (rng.randi_range(4, 12) if rng.randf() < 0.7 else rng.randi_range(70, 100)) if held else rng.randi_range(30, 260)
	return -1


# ------------------------------------------------- copies of a whole run

## Builds a second run and copies every variable of the first one into it.
static func copy_run(run: RunSim) -> RunSim:
	var twin: RunSim = RunSim.new(run.seed_value, run.tuning)
	var known: Dictionary = {run.tuning: run.tuning}
	_pair(run, twin, known)
	for original: Object in known.keys():
		if original != run.tuning and original.get_script() != null:
			_fill(original, known[original], known)
	return twin


static func _names(value: Object) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for entry: Dictionary in (value.get_script() as GDScript).get_script_property_list():
		if int(entry["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE != 0:
			out.append(entry["name"])
	return out


## Notes which object of the new run stands for which one of the old run.
static func _pair(from: Object, to: Object, known: Dictionary) -> void:
	known[from] = to
	for name: String in _names(from):
		var value: Variant = from.get(name)
		if value is Element or not (value is Object) or known.has(value):
			continue
		if value is RandomNumberGenerator:
			known[value] = to.get(name)
		else:
			_pair(value, to.get(name), known)


static func _fill(from: Object, to: Object, known: Dictionary) -> void:
	for name: String in _names(from):
		var value: Variant = from.get(name)
		if value is Array and name == "elements":
			var list: Array[Element] = []
			for e: Element in value:
				list.append(_element(e, known))
			to.set(name, list)
		elif value is Element:
			to.set(name, _element(value, known))
		elif value is RandomNumberGenerator:
			var rng: RandomNumberGenerator = known[value]
			rng.seed = (value as RandomNumberGenerator).seed
			rng.state = (value as RandomNumberGenerator).state
		elif value is Object:
			to.set(name, known[value])
		elif value is Array or value is Dictionary or typeof(value) >= TYPE_PACKED_BYTE_ARRAY:
			to.set(name, value.duplicate())
		else:
			to.set(name, value)


static func _element(e: Element, known: Dictionary) -> Element:
	if not known.has(e):
		var twin: Element = Element.new()
		known[e] = twin
		_fill(e, twin, known)
	return known[e]
