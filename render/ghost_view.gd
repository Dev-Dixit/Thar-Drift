class_name GhostView
extends Node2D
## Mira's best try of the day, a pale shape that rides along.

var figure: RiderView = RiderView.new()
var _stand_in: RiderSim
var _pose: PackedFloat32Array = PackedFloat32Array([0, 0, 0, 0])
var _shown: float = 0.0


func _init(tuning: Tuning, entry: Dictionary) -> void:
	var events: SimEvents = SimEvents.new()
	var stats: RunStats = RunStats.new()
	_stand_in = RiderSim.new(tuning, Terrain.new(1, tuning), events, Tricks.new(tuning, events, stats), stats)
	figure.wear(entry)
	add_child(figure)
	visible = false


func forget() -> void:
	visible = false
	_shown = 0.0


func warm_up() -> void:
	visible = true
	figure.puppet.set_fade(0.3)


## daily is null in every other ride.
func update(dt: float, daily: Daily, time: float) -> void:
	var here: bool = daily != null and daily.pose(time, _pose)
	_shown = move_toward(_shown, 1.0 if here else 0.0, dt * 1.5)
	visible = _shown > 0.0
	if not visible:
		return
	if here:
		var at: Vector2 = Vector2(_pose[0], _pose[1])
		if dt > 0.0:
			_stand_in.vx = clampf((at.x - _stand_in.x) / dt, 0.0, 40.0)
			_stand_in.vy = clampf((at.y - _stand_in.y) / dt, -30.0, 30.0)
		_stand_in.speed = _stand_in.vx
		_stand_in.x = at.x
		_stand_in.y = at.y
		_stand_in.state = int(_pose[3]) as RiderSim.State
	figure.puppet.set_fade(0.40 * _shown)
	figure.update(dt, _stand_in, Vector2(_stand_in.x, _stand_in.y), _pose[2], false)
