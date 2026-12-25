class_name JourneyView
extends Node2D
## The gate of the next place and, high above it, the golden kite: seen far
## ahead when a ride begins and before every new place, always just too fast.

const START_LOOK: float = 170.0

var gate: MeshInstance2D = MeshInstance2D.new()
var kite: MeshInstance2D = MeshInstance2D.new()
var _clock: float = 0.0
var _gate_at: float = 1.0e9
var _away: float = 0.0
var _size: float = 1.0


func _init(golden: Dictionary) -> void:
	var soft: ShaderMaterial = ShaderMaterial.new()
	soft.shader = load("res://render/shaders/soft.gdshader")
	gate.mesh = Cards.gate()
	gate.material = soft
	kite.mesh = Cards.golden(golden)
	kite.material = soft
	add_child(kite)
	Shape.never_cull(kite)
	forget()


func forget() -> void:
	gate.visible = false
	kite.visible = false
	_gate_at = 1.0e9
	_away = 0.0


func warm_up() -> void:
	gate.visible = true
	kite.visible = true


func update(dt: float, run: RunSim, camera: CameraRig) -> void:
	_clock += dt
	if not run.on_journey or run.calm:
		gate.visible = false
		kite.visible = false
		return
	var next: float = run.next_place_at()
	var x: float = run.rider.x
	if next < x + 200.0 and _gate_at != next:
		_gate_at = next
		_away = 0.0
		_size = 0.9 + 0.17 * float(run.next_place)
	gate.visible = _gate_at < camera.right() + 8.0 and _gate_at > camera.left() - 8.0
	if gate.visible:
		gate.position = Vector2(_gate_at, run.terrain.y_at(_gate_at) + 0.2)
	# How far ahead of the middle of the picture it flies, 0 to 1.
	var lead: float = 2.0
	if next < x + Journey.SEEN_FROM:
		lead = lerpf(0.32, 0.50, smoothstep(0.0, Journey.SEEN_FROM, next - x))
	elif _gate_at < x and x < _gate_at + 130.0:
		_away += dt
		lead = 0.32 + _away * _away * 0.10
	elif x < START_LOOK and run.next_place < 8 and next < 1.0e8:
		_size = 0.85 + 0.17 * float(run.next_place - 1)
		lead = 0.16 + 0.30 * pow(x / START_LOOK, 2.0)
		lead += 0.4 * smoothstep(0.75, 1.0, x / START_LOOK)
	kite.visible = lead < 0.62 and camera.title < 0.5
	if not kite.visible:
		return
	kite.scale = Vector2(_size, _size)
	kite.position = Vector2(camera.x + camera.width * lead + 0.8 * sin(_clock * 0.9), camera.y - camera.height() * (0.24 + 0.10 * _away) + 0.7 * sin(_clock * 1.5))
	kite.rotation = 0.35 + 0.16 * sin(_clock * 1.7)
