class_name Nearly
extends RefCounted
## The one thing she almost reached, shown after every ride. Everything within
## reach is given a nearness from 0 to 1 and the nearest wins.


static func line(run: RunSim, profile: Profile, goals: Goals, journey: Journey, old_best: float) -> String:
	var stats: RunStats = run.stats
	var best: float = -1.0
	var words: String = ""
	var from_home: float = run.start_metres + stats.distance
	var place: int = journey.place_at(from_home)
	if run.on_journey and place < journey.count() - 1 and place + 1 > profile.place:
		var left: float = journey.metres(place + 1) - from_home
		best = clampf(1.0 - left / journey.leg(place), 0.0, 1.0)
		words = "Only %d m from the %s" % [ceili(left), journey.title(place + 1)]
	if old_best > stats.distance:
		var near: float = stats.distance / old_best
		if near > best:
			best = near
			words = "Only %s m from your best ride" % Style.number(ceili(old_best - stats.distance))
	var list: Array = goals.for_level(profile.level)
	for i: int in list.size():
		var goal: Dictionary = list[i]
		if profile.goals_done.has(Goals.id_of(profile.level, i)) or not goal.has("stat"):
			continue
		var wanted: float = Goals.target(goal)
		var have: float = Goals.progress(goal, stats, profile.totals)
		if wanted < 2.0 or have <= 0.0 or have >= wanted:
			continue
		if have / wanted > best:
			best = have / wanted
			words = "%s of %s: %s" % [Style.number(int(have)), Style.number(int(wanted)), goal["text"]]
	if run.duel.cuts == DuelSim.NEEDED - 1 and stats.duels_won == 0 and best < 0.9:
		best = 0.9
		words = "One more cut and his kite was yours"
	if stats.camel_row == MomentSim.TUNE - 1 and best < 0.9:
		best = 0.9
		words = "One camel short of the whole tune"
	if words == "":
		# Always something: the next round number.
		var next: int = (floori(stats.distance / 500.0) + 1) * 500
		words = "Only %d m from %s m" % [next - int(stats.distance), Style.number(next)]
	return words
