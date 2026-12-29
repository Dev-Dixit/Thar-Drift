extends Check
## The stopwatch of the tuning panel puts the time of a frame where it was
## spent: in our scripts, in the engine or in waiting for the screen.

var _wrong: PackedStringArray = PackedStringArray()


func _initialize() -> void:
	Laps.forget()
	Laps._screen_ms = 10.0
	var now: int = 1000
	for i: int in 200:
		now = _frame(now, 2000, 3000, 5000)
	_expect(Laps.late == 0 and absf(Laps.longest - 10.0) < 0.01, "even frames count as late")
	now = _frame(now, 12000, 3000, 5000)
	now = _frame(now, 2000, 14000, 4000)
	now = _frame(now, 2000, 14000, 4000)
	now = _frame(now, 2000, 3000, 25000)
	_expect(Laps.late == 4 and Laps.frames == 204, "%d of %d frames late, not 4 of 204" % [Laps.late, Laps.frames])
	_expect(Laps.late_from == PackedInt32Array([1, 2, 1]), "late frames have the wrong cause: %s" % str(Laps.late_from))
	_expect(absf(Laps.longest - 30.0) < 0.01 and absf(Laps.longest_shares[Laps.Share.WAITING] - 25.0) < 0.01, "the longest frame is split wrongly")
	Laps.count(now, now + 2000, now - 5000, now + 20000)
	_expect(Laps.shares[Laps.Share.ENGINE] == 0.0 and absf(Laps.shares[Laps.Share.WAITING] - 18.0) < 0.01, "a frame without a picture is split wrongly")
	Laps.forget()
	Laps._screen_ms = 10.0
	for i: int in 50:
		now = _frame(now, 2000, 60000 - 100 * (i % 7), 200 + 10 * (i % 5))
	_expect(Laps.late_from == PackedInt32Array([0, 50, 0]), "always late, and the wrong part is blamed: %s" % str(Laps.late_from))
	Laps.forget()
	_expect(Laps.late_from == PackedInt32Array([0, 0, 0]) and Laps.longest_shares[2] == 0.0, "a new ride does not count from zero")
	report("laps", _wrong.is_empty(), "; ".join(_wrong) if not _wrong.is_empty() else "every late frame finds its cause: scripts, engine or waiting")
	done()


func _frame(from: int, scripts: int, engine: int, waiting: int) -> int:
	var to: int = from + scripts + engine + waiting
	Laps.count(from, from + scripts, from + scripts + engine, to)
	return to


func _expect(good: bool, what: String) -> void:
	if not good:
		_wrong.append(what)
