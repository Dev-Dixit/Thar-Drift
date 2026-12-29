class_name RivalView
extends Node2D
## Rival flyers on their little towers, their bright strings and kites, and
## the kite master of a duel. Reads the simulation only.

const POOL: int = 6
## Kites of the three kinds: still, swaying, hunter.
const LOOKS: Array[Dictionary] = [
	{"id": "still", "a": "#FCEBCB", "b": "#2BA09A", "c": "#D8433F", "design": "diamond"},
	{"id": "sway", "a": "#5B3FA0", "b": "#FFC94F", "c": "#E46F86", "design": "rays"},
	{"id": "hunter", "a": "#241531", "b": "#E8362F", "c": "#FFC94F", "design": "eyes"},
]
const STRING: Color = Color("#FFF27A")
const HOT: Color = Color("#FF6A4D")

## The labels at the top belong to nobody else: a kite that would fly behind
## them slides down its own string, so the line she cuts stays the same.
const LABELS: float = 84.0
const DUEL_LABELS: float = 128.0
## Metres of air kept below the labels. A kite that has no string left to slide
## down, high on a crest, fades out inside it instead.
const AIR: float = 0.6
var _camera: CameraRig = null
# Where the lowest label ends now; the label of a duel comes and goes.
var _labels: float = LABELS
var _screen: Vector2 = Vector2(1600, 720)

## Stands behind the sand, so every slope covers the foot of the towers.
var towers: Node2D = Node2D.new()
var _stands: Array[MeshInstance2D] = []
var _flyers: Array[Puppet] = []
var _strings: Array[Strand] = []
var _kites: Array[Puppet] = []
var _shown: Array[Element] = []
var _kite_meshes: Array[ArrayMesh] = []
var _flyer_meshes: Array[ArrayMesh] = []
var _clock: float = 0.0
# The duel.
var _master: RiderView = RiderView.new()
var _ghost: RiderSim = null
var _rest_string: Strand = Strand.new(STRING, 0.075, 0.34)
var _hot_string: Strand = Strand.new(HOT, 0.10, 0.55)
var _prize: Puppet = Puppet.new(true)
var _prize_meshes: Dictionary = {}


func _init() -> void:
	var soft: ShaderMaterial = ShaderMaterial.new()
	soft.shader = load("res://render/shaders/soft.gdshader")
	soft.set_shader_parameter("haze", 0.10)
	for look: Dictionary in LOOKS:
		_kite_meshes.append(KiteView.draw_kite(look))
	for k: int in 3:
		_flyer_meshes.append(_draw_flyer(k))
	for i: int in POOL:
		var stand: MeshInstance2D = MeshInstance2D.new()
		stand.mesh = Props.flyer_tower()
		stand.material = soft
		_stands.append(stand)
		_flyers.append(Puppet.new(false))
		_strings.append(Strand.new(STRING, 0.075, 0.34))
		_kites.append(Puppet.new(true))
		_shown.append(null)
	for list: Array in [_stands, _flyers, _strings, _kites]:
		for node: Node2D in list:
			node.visible = false
			if node is MeshInstance2D and _stands.has(node):
				towers.add_child(node)
			else:
				add_child(node)
	_master.wear({"id": "master", "skin": "#8A5636", "top": "#1F2A5C", "trim": "#F7A833", "legs": "#7B1E3B", "hair": "#D8433F", "board": "#3B2430", "head": "turban",
		"build": Content.read("res://content/riders.json")["riders"][1]["build"]})
	for node: Node2D in [_rest_string, _hot_string, _prize, _master]:
		node.visible = false
		add_child(node)


## A flyer seen from the side: bone 0 is the body, bone 1 the raised arm.
static func _draw_flyer(variant: int) -> ArrayMesh:
	var s: Shape = Shape.new()
	var top: Color = [Color("#2BA09A"), Color("#E46F86"), Color("#A62F35")][variant]
	var cloth: Color = [Color("#F4A02C"), Color("#FCEBCB"), Color("#241531")][variant]
	var skin: Color = Color("#96603C")
	s.tag = 0
	s.limb(Vector2(-0.14, -0.75), Vector2(-0.24, 0.0), 0.12, 0.08, Color("#F3E2C2").darkened(0.12))
	s.limb(Vector2(0.06, -0.75), Vector2(0.18, 0.0), 0.12, 0.08, Color("#F3E2C2"))
	s.poly(PackedVector2Array([Vector2(-0.22, -1.42), Vector2(0.18, -1.42), Vector2(0.30, -0.58), Vector2(-0.34, -0.58)]), top, top.darkened(0.2))
	s.ellipse(Vector2(-0.04, -1.63), 0.17, 0.18, skin)
	s.ellipse(Vector2(-0.01, -1.80), 0.25, 0.14, cloth, cloth.darkened(0.15), 0.15)
	s.limb(Vector2(0.10, -1.30), Vector2(0.38, -0.98), 0.08, 0.06, top.darkened(0.1))
	s.tag = 1
	s.limb(Vector2.ZERO, Vector2(0.62, 0.0), 0.09, 0.06, top.lightened(0.08))
	s.ellipse(Vector2(0.68, 0.0), 0.075, 0.075, skin, Color.TRANSPARENT, 0.0, 12)
	return s.build()


func forget(run: RunSim) -> void:
	for i: int in POOL:
		_show(i, null)
	_ghost = RiderSim.new(run.tuning, run.terrain, SimEvents.new(), run.tricks, run.stats)
	_ghost.state = RiderSim.State.GLIDE


func update(dt: float, run: RunSim, alpha: float, left: float, right: float, prize: Dictionary, camera: CameraRig, screen: Vector2) -> void:
	_camera = camera
	_screen = screen
	_labels = move_toward(_labels, DUEL_LABELS if run.duel.is_active() else LABELS, dt * 200.0)
	_clock += dt
	for i: int in POOL:
		var e: Element = _shown[i]
		if e == null:
			continue
		# A cut kite tumbles on for a while, but never keeps its place for good:
		# the simulation forgets it soon and its clock stops.
		if e.x1 < left - (30.0 if e.cut else 14.0) or e.touch > 3.5:
			_show(i, null)
	for e: Element in run.terrain.elements:
		if e.x0 > right + 6.0:
			break
		if e.kind == Element.Kind.RIVAL and e.x1 > left - 8.0 and not _shown.has(e):
			var free: int = _shown.find(null)
			if free >= 0:
				_show(free, e)
	for i: int in POOL:
		if _shown[i] != null:
			_move(i, _shown[i], alpha)
	_duel(dt, run, alpha, prize)


## Where the kite is drawn. Labels are this many pixels of 720 high.
func below_labels(hand: Vector2, kite: Vector2, size: float, labels: float) -> Vector2:
	if _camera == null or _camera.title > 0.5:
		return kite
	var metres: float = _camera.shown_width() / _screen.x * _screen.y / 720.0
	var limit: float = _camera.top_at(kite.x) + labels * metres + size + AIR
	if kite.y >= limit or hand.y <= kite.y + 0.5:
		return kite
	return kite.lerp(hand, clampf((limit - kite.y) / (hand.y - kite.y), 0.0, 0.85))


func beside_labels(kite: Vector2, size: float, labels: float) -> float:
	if _camera == null or _camera.title > 0.5:
		return 1.0
	var metres: float = _camera.shown_width() / _screen.x * _screen.y / 720.0
	return clampf((kite.y - _camera.top_at(kite.x) - labels * metres - size) / (AIR * 0.8), 0.0, 1.0)


func is_shown(e: Element) -> bool:
	return _shown.has(e)


func _show(i: int, e: Element) -> void:
	_shown[i] = e
	for node: Node2D in [_stands[i], _flyers[i], _strings[i], _kites[i]]:
		node.visible = e != null
	if e == null:
		return
	_flyers[i].mesh = _flyer_meshes[e.mood]
	_kites[i].mesh = _kite_meshes[e.mood]
	_stands[i].position = Vector2(e.hand.x + 0.5, e.hand.y + 2.05)


func _move(i: int, e: Element, alpha: float) -> void:
	var kite: Vector2 = below_labels(e.hand, e.last_kite.lerp(e.kite, alpha), 1.62, _labels)
	var line: Strand = _strings[i]
	var flyer: Puppet = _flyers[i]
	var arm: float = -2.35 + 0.10 * sin(_clock * 3.1 + float(i))
	var turn: float = (e.hand - kite).angle() - PI * 0.5 + 0.12 * sin(_clock * 2.6 + float(i))
	if e.cut:
		# The loose end falls while the kite tumbles off; he throws up his arms.
		var fall: float = e.touch
		var end: Vector2 = kite + Vector2(4.6 - 1.5 * fall, 3.2 + 3.0 * minf(fall, 1.0))
		line.span(end, kite, 0.7 * minf(fall * 3.0, 1.0))
		line.shine(0.0)
		turn += fall * 5.5
		arm = -1.6 + 0.7 * sin(_clock * 13.0)
		line.modulate.a = clampf(2.6 - fall, 0.0, 1.0)
	else:
		line.span(e.hand, kite, 0.0)
		line.modulate.a = 1.0
		line.shine(0.30 + 0.12 * sin(_clock * 7.0))
	_kites[i].set_fade((clampf(3.4 - e.touch, 0.0, 1.0) if e.cut else 1.0) * beside_labels(kite, 1.62, _labels))
	line.push()
	flyer.position = e.hand + Vector2(0.55, 2.05)
	var sway: float = 0.05 * sin(_clock * 2.0 + float(i))
	flyer.set_bone(0, Vector2.ZERO, sway)
	flyer.set_bone(1, Vector2(-0.02, -1.32).rotated(sway), arm)
	flyer.push()
	var hunting: bool = e.mood == Element.Mood.HUNTER and e.bounce_age < RivalSim.HUNT_TIME and not e.cut
	_kites[i].set_bone(0, kite, turn, 1.45 + (0.14 * sin(_clock * 16.0) if hunting else 0.0))
	_kites[i].push()


func _duel(dt: float, run: RunSim, alpha: float, prize: Dictionary) -> void:
	var duel: DuelSim = run.duel
	var on: bool = duel.state != DuelSim.State.OFF
	_prize.visible = on
	_master.visible = on
	_rest_string.visible = on and duel.state != DuelSim.State.WON
	_hot_string.visible = on and duel.low > 0.01
	if not on:
		return
	var id: String = prize["id"]
	if not _prize_meshes.has(id):
		_prize_meshes[id] = KiteView.draw_kite(prize)
	_prize.mesh = _prize_meshes[id]
	var x: float = lerpf(duel.prev_x, duel.x, alpha)
	var at: Vector2 = Vector2(x, run.terrain.y_at(x))
	_ghost.vx = (duel.x - duel.prev_x) / RunSim.DT
	_ghost.speed = _ghost.vx
	# Won: he looks back in surprise. Lost: he laughs and lets the kite lift him.
	_ghost.state = RiderSim.State.GROUND if duel.state == DuelSim.State.WON else RiderSim.State.GLIDE
	_ghost.stumble = 0.7 if duel.state == DuelSim.State.WON and duel.time < 1.5 else 0.0
	if duel.state == DuelSim.State.LOST:
		at.y -= 2.2 * duel.time * duel.time
	_master.update(dt, _ghost, at, atan(run.terrain.slope_at(x)) if duel.state != DuelSim.State.LOST else -0.15, false)
	var kite: Vector2 = duel.last_kite.lerp(duel.kite, alpha)
	var hand: Vector2 = duel.last_hand.lerp(duel.hand, alpha)
	if duel.state == DuelSim.State.ENTER or duel.state == DuelSim.State.FIGHT:
		kite = below_labels(hand, kite, 2.25, DUEL_LABELS)
	if duel.state == DuelSim.State.LOST:
		hand.y = at.y - 2.3
	var turn: float = (hand - kite).angle() - PI * 0.5 + 0.10 * sin(_clock * 2.2)
	if duel.state == DuelSim.State.WON:
		turn += duel.time * 4.0
	for line: Strand in [_rest_string, _hot_string]:
		line.span(hand, kite, 0.0)
		line.push()
	_rest_string.shine(0.22)
	_hot_string.modulate.a = duel.low
	_hot_string.shine(0.45 + 0.25 * sin(_clock * 18.0))
	_prize.set_bone(0, kite, turn, 2.3 + 0.18 * duel.low * sin(_clock * 18.0))
	_prize.set_fade(beside_labels(kite, 2.25, DUEL_LABELS))
	_prize.push()


## Shows everything once behind the loading picture.
func warm_up() -> void:
	for list: Array in [_stands, _flyers, _strings, _kites]:
		for node: Node2D in list:
			node.visible = true
	for i: int in POOL:
		_flyers[i].mesh = _flyer_meshes[i % LOOKS.size()]
		_kites[i].mesh = _kite_meshes[i % LOOKS.size()]
	for node: Node2D in [_rest_string, _hot_string, _prize, _master]:
		node.visible = true
	_prize.mesh = _kite_meshes[0]
