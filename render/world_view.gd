class_name WorldView
extends Node2D
## The whole picture of a run. Reads the simulation and never changes it.

const LAYERS: Array[Dictionary] = [
	{"follow": 0.016, "base": 0.505, "tilt": 0.0, "size": 1.25, "wave": 13.0, "phase": 0.3, "slot": 44.0, "props": 0.42,
		"kinds": [["", "fort", ""], ["fort", "", "fort"], ["", "fort", "pavilion"]]},
	{"follow": 0.035, "base": 0.540, "tilt": 0.004, "size": 1.6, "wave": 17.0, "phase": 1.7, "slot": 40.0, "props": 0.40,
		"kinds": [["caravan", "", "kites"], ["fort", "kites", "caravan"], ["kites", "tree", "pavilion"]]},
	{"follow": 0.075, "base": 0.585, "tilt": 0.010, "size": 1.9, "wave": 21.0, "phase": 2.9, "slot": 34.0, "props": 0.55,
		"kinds": [["kites", "", "caravan", ""], ["fort", "kites", "pavilion"], ["pavilion", "tree", "tree"]]},
	{"follow": 0.14, "base": 0.640, "tilt": 0.020, "size": 2.3, "wave": 25.0, "phase": 4.1, "slot": 31.0, "props": 0.68,
		"kinds": [["", "tree", "", "pavilion"], ["pavilion", "", "fort", "tree"], ["tree", "pavilion", "tree"]]},
	{"follow": 0.25, "base": 0.715, "tilt": 0.036, "size": 2.7, "wave": 30.0, "phase": 5.3, "slot": 30.0, "props": 0.86,
		"kinds": [["tree0", "", "", "", ""], ["", "pavilion", "", "", "tree0"], ["tree0", "", "", "pavilion", ""]]},
	{"follow": 0.43, "base": 0.815, "tilt": 0.055, "size": 3.0, "wave": 37.0, "phase": 0.9, "slot": 33.0, "props": 1.05,
		"kinds": [["", "", "tree0", "", "", ""], ["", "", "", "tree0", "", ""], ["tree0", "", "", "", "tree0", ""]]},
]
const LAYER_UNITS: float = 20.0
## The rim around the picture, as a share of it, and where the first dunes
## always cover the sky.
const OVER: float = 0.12
const SKY_END: float = 0.66

var palette: Palette = Palette.new()
var camera: CameraRig
var run: RunSim
var held: bool = false
var reduced_motion: bool = false
var rider_view: RiderView = RiderView.new()
var fall: FallBody = FallBody.new()
var _drag_wait: float = 0.0
var kite_view: KiteView = KiteView.new()
## Counts frames so slow things can take turns.
var _frame: int = 0
var _time: float = 0.0
var _trend_y: float = 0.0
var _last_x: float = 0.0
var _drift: float = 0.0
var _spray: float = 0.0
var _shift: Vector2 = Vector2.ZERO
var _sky: MeshInstance2D = MeshInstance2D.new()
var _sky_material: ShaderMaterial = ShaderMaterial.new()
var _layers: Array[DuneLayer] = []
var _world: Node2D = Node2D.new()
## Everything that leans with the camera: sky, far dunes and the world.
var _stage: Node2D = Node2D.new()
var _shadows: Shadows = Shadows.new()
var _sun_up: float = 0.8
var _sun_power: float = 1.0
var _rim_light: float = 0.5
var _side_light: float = 0.8
var _ground: GroundView = GroundView.new()
var _elements: ElementView = ElementView.new()
var _roadside: Roadside = Roadside.new()
var _flock: Flock = Flock.new()
var life: Life = Life.new()
## The one wind: kite, cloth, hair, grass, flags and dust all read this.
var breeze: float = 0.4
var _grains: Puffs = Puffs.new(11.0, 0.9, 0.8, 1.0, 1.0)
var _slide: float = 0.0
var _pebble: float = 0.0
var _chaser: ChaserView = ChaserView.new()
var _rivals: RivalView = RivalView.new()
var _foreground: Foreground = Foreground.new()
var _ring: MeshInstance2D = MeshInstance2D.new()
var _ring_time: float = 99.0
## The kite the master of a duel flies, an entry of kites.json.
var prize: Dictionary = {}
var _dust: Puffs = Puffs.new(5.0, 2.2, 2.6, 0.0, 1.0)
var _bits: Puffs = Puffs.new(13.0, 1.0, 0.7, 1.0, 0.7)
var _halo: MeshInstance2D = MeshInstance2D.new()
var _flowers: MultiMeshInstance2D = MultiMeshInstance2D.new()
var _flower_keys: PackedInt32Array = PackedInt32Array()
var _weather: WeatherView
var _moments: MomentView
var journey: JourneyView
var ghost: GhostView
## Set for a daily ride only.
var daily: Daily = null
var _beat: MeshInstance2D = MeshInstance2D.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _dust_color: Color = Color.WHITE

## Layers that cost the graphics chip most. The tuning panel can leave them out,
## to find out on a real phone which one makes a frame late.
enum Extra { SUNBEAMS, DUST, SHADOWS, DUNES, FOREGROUND }
var _left_out: PackedByteArray = PackedByteArray([0, 0, 0, 0, 0])

const MAX_FLOWERS: int = 72


func _init(tuning: Tuning, golden: Dictionary, mira: Dictionary) -> void:
	camera = CameraRig.new(tuning)
	var quad: ArrayMesh = _unit_quad()
	_sky.mesh = _grid(1, 1, SKY_END)
	_sky_material.shader = load("res://render/shaders/sky.gdshader")
	_sky.material = _sky_material
	add_child(_stage)
	_stage.add_child(_sky)
	for i: int in LAYERS.size():
		var config: Dictionary = LAYERS[i].duplicate()
		if i + 1 < LAYERS.size():
			config["depth"] = _covered(config, LAYERS[i + 1])
		var layer: DuneLayer = DuneLayer.new(config)
		_layers.append(layer)
		_stage.add_child(layer)
	_weather = WeatherView.new(_grid(48, 40, 1.0 + OVER))
	_stage.add_child(_weather.back)
	_stage.add_child(_world)
	_make_flowers()
	var light: Shape = Shape.new()
	light.glow(Vector2.ZERO, 4.6, Color(1.0, 0.80, 0.56, 0.34))
	_halo.mesh = light.build()
	_make_ring()
	_moments = MomentView.new(quad)
	journey = JourneyView.new(golden)
	ghost = GhostView.new(tuning, mira)
	_beat.mesh = _ring.mesh
	_beat.material = _ring.material
	_beat.visible = false
	for node: Node2D in [_roadside, life, _moments.back, journey, journey.gate, _moments.camels, _elements, _rivals.towers, _halo, _ground, _shadows, _moments.deck, _elements.front, _flock, _chaser, _flowers, _rivals, _ring, _beat, _dust, _grains, ghost, kite_view, rider_view, fall, _bits, _moments.roof]:
		_world.add_child(node)
	life.roadside = _roadside
	fall.sand.connect(_burst)
	fall.bits.connect(_scatter)
	add_child(_weather.sand)
	add_child(_weather.rain)
	add_child(_weather.rush)
	add_child(_moments.dark)
	add_child(_foreground)
	add_child(_moments.storm)
	add_child(_weather.front)


func _ready() -> void:
	for node: CanvasItem in [_weather.sand, _weather.rain, _weather.rush, _flowers]:
		Shape.never_cull(node)
	_moments.ready()


func show_extra(which: Extra, on: bool) -> void:
	_left_out[which] = 0 if on else 1
	_shadows.visible = shows(Extra.SHADOWS)
	_weather.dusty = shows(Extra.DUST)
	for puffs: Puffs in [_dust, _bits, _grains]:
		puffs.visible = shows(Extra.DUST)
	for layer: DuneLayer in _layers:
		layer.visible = shows(Extra.DUNES)
	_paint(true)


func shows(which: Extra) -> bool:
	return _left_out[which] == 0


## A ring of dust that runs outwards after a perfect landing.
func _make_ring() -> void:
	var s: Shape = Shape.new()
	# Four halves: a closed line cannot be filled as one shape.
	for k: int in 4:
		var points: PackedVector2Array = PackedVector2Array()
		var inner: bool = k > 1
		for i: int in 25:
			points.append(Vector2.from_angle(PI * float(i) / 24.0 + PI * float(k % 2)) * (0.80 if inner else 1.0))
		var thick: float = 0.07 if inner else 0.16
		s.stroke(points, thick, thick, Color(1.0, 0.95, 0.82, 0.55 if inner else 0.95))
	_ring.mesh = s.build()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/soft.gdshader")
	_ring.material = m
	_ring.visible = false


## How deep a layer has to be until the next one hides it: from its own crests
## to the lowest valley of the next, with room for bouncing, zoom and leaning.
static func _covered(config: Dictionary, next: Dictionary) -> float:
	var size: float = config["size"]
	var next_size: float = next["size"]
	var base: float = config["base"]
	var next_base: float = next["base"]
	var follow: float = config["follow"]
	var next_follow: float = next["follow"]
	var lean: float = config["tilt"]
	var next_lean: float = next["tilt"]
	return 1.25 * ((next_base - base) * LAYER_UNITS + 1.26 * size + 0.46 * next_size + 9.0 * (next_follow - follow) + 24.0 * (next_lean - lean) + 1.5)


## A sheet over the picture, with a rim that shows when the camera leans.
static func _grid(columns: int, rows: int, end: float) -> ArrayMesh:
	var v: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	for row: int in rows + 1:
		for k: int in columns + 1:
			v.append(Vector2(lerpf(-OVER, 1.0 + OVER, float(k) / float(columns)), lerpf(-OVER, end, float(row) / float(rows))))
			if row > 0 and k > 0:
				var b: int = v.size() - 1
				var up: int = b - columns - 1
				index.append_array(PackedInt32Array([up - 1, up, b, up - 1, b, b - 1]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = v
	arrays[Mesh.ARRAY_INDEX] = index
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _unit_quad() -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	arrays[Mesh.ARRAY_TEX_UV] = arrays[Mesh.ARRAY_VERTEX]
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _make_flowers() -> void:
	var mm: MultiMesh = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_custom_data = true
	mm.mesh = Props.marigold()
	mm.instance_count = MAX_FLOWERS
	mm.visible_instance_count = 0
	_flowers.multimesh = mm
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://render/shaders/flower.gdshader")
	_flowers.material = m


## Shows a new run. The camera jumps there, so hide this behind a fade.
func show_run(next: RunSim, title: float) -> void:
	run = next
	camera.title = title
	camera.reduced_motion = reduced_motion
	camera.snap(run.terrain, run.rider.x, run.rider.y, run.rider.vx)
	_trend_y = camera.y
	_last_x = camera.x
	_ground.forget()
	_elements.forget()
	_roadside.forget()
	_flock.forget()
	life.forget()
	_chaser.forget()
	_rivals.forget(run)
	_foreground.forget()
	_moments.forget()
	journey.forget()
	ghost.forget()
	fall.forget()
	fall.terrain = run.terrain
	_shadows.terrain = run.terrain
	rider_view.terrain = run.terrain
	rider_view.fall = fall
	_ring_time = 99.0
	camera.duel_y = 1.0e9
	_dust.clear()
	_bits.clear()
	_grains.clear()
	for layer: DuneLayer in _layers:
		layer.forget()
	_ground.update(run.terrain, camera.left(), camera.right() + 60.0, true)
	for i: int in 8:
		_roadside.update(run.terrain, camera.left())
		life.update(0.0, run.terrain, run.rider, Vector2(run.rider.x, run.rider.y), camera.left(), camera.right(), palette.lamp)
		_elements.update(run.terrain, camera.left(), camera.right(), run.tuning.rope_sag)
	_flower_keys = PackedInt32Array([-1])
	kite_view.snap(Vector2(run.rider.x, run.rider.y))
	_paint(true)


## Draws one frame. alpha is how far we are between two simulation steps.
func update(dt: float, alpha: float) -> void:
	_frame += 1
	_time += dt
	RenderingServer.global_shader_parameter_set("g_time", _time)
	_blow()
	var rider: RiderSim = run.rider
	var at: Vector2 = Vector2(lerpf(rider.prev_x, rider.x, alpha), lerpf(rider.prev_y, rider.y, alpha))
	var angle: float = lerp_angle(rider.prev_angle, rider.angle, alpha)
	var screen: Vector2 = get_viewport_rect().size
	camera.aspect = screen.x / screen.y
	camera.follow(dt, run)
	if fall.active:
		# The camera stays with her, whatever she does.
		var body: Vector2 = fall.p[FallBody.Joint.HIP]
		camera.update(dt, run.terrain, body.x, minf(body.y + 0.9, run.terrain.y_at(body.x) + 1.0), 0.0)
	else:
		camera.update(dt, run.terrain, at.x, at.y, rider.vx)
	var unit: float = screen.x / camera.shown_width()
	_world.scale = Vector2(unit, unit)
	_world.position = screen * 0.5 - Vector2(camera.x, camera.y) * unit
	_stage.rotation = -camera.tilt
	_stage.position = screen * 0.5 - (screen * 0.5).rotated(-camera.tilt)
	_place_layers(dt, screen)
	Laps.lap(Laps.Part.CAMERA)
	_paint(false)
	Laps.lap(Laps.Part.COLOURS)
	_react(at)
	Laps.lap(Laps.Part.EVENTS)
	var left: float = camera.left()
	var right: float = camera.right()
	_ground.track(at.x, rider.state == RiderSim.State.GROUND and not rider.on_water)
	_ground.push_tracks(_world.global_position, camera.tilt, unit)
	_ground.update(run.terrain, left, right, false)
	Laps.lap(Laps.Part.GROUND)
	_elements.update(run.terrain, left, right, run.tuning.rope_sag, dt)
	Laps.lap(Laps.Part.THINGS)
	_roadside.update(run.terrain, left)
	Laps.lap(Laps.Part.ROADSIDE)
	var here: Vector2 = camera.to_screen(at + Vector2(0, -1), screen)
	RenderingServer.global_shader_parameter_set("g_pass", Vector4(here.x, here.y, unit, clampf((rider.vx - 4.0) / 14.0, 0.0, 1.4)))
	life.breeze = breeze
	life.update(dt, run.terrain, rider, at, left, right, palette.lamp)
	Laps.lap(Laps.Part.LIFE)
	_flock.update(dt, run.terrain, at, palette.colors[Palette.NEAR])
	Laps.lap(Laps.Part.LIFE)
	_chaser.guest_x = fall.camel_x if fall.active else 1.0e9
	_chaser.guest_reach = fall.camel_reach
	_chaser.guest_sits = fall.camel_sits
	_chaser.update(dt, run.chaser, alpha, run.terrain, at + Vector2(0, -0.4), rider.is_flying())
	Laps.lap(Laps.Part.CHASE)
	_rivals.update(dt, run, alpha, left, right, prize, camera, screen)
	Laps.lap(Laps.Part.RIVALS)
	_foreground.update(camera, screen, run.seed_value, palette.colors[Palette.NEAR])
	Laps.lap(Laps.Part.FRONT)
	_moments.update(dt, run, alpha, camera, screen)
	_foreground.modulate.a = 1.0 - _moments.deep
	_foreground.visible = _moments.deep < 0.99 and shows(Extra.FOREGROUND)
	journey.update(dt, run, camera)
	ghost.update(dt, daily, run.time)
	Laps.lap(Laps.Part.MOMENTS)
	# Kabir's drum: a ring in the sand below him closes in until the beat.
	_beat.visible = rider.ability == RiderSim.Ability.BEAT and rider.is_flying() and camera.title < 0.5
	if _beat.visible:
		var wait: float = 1.0 - rider.beat_age / rider.beat_length
		var near: float = minf(rider.beat_age, rider.beat_length - rider.beat_age)
		_beat.position = Vector2(at.x, run.terrain.y_at(at.x))
		if rider.beat_age < run.tuning.beat_window:
			wait = 0.0
		_beat.scale = Vector2(1.0 + 2.6 * wait, 0.35 + 0.65 * wait)
		_beat.modulate = Color(1.0, 0.80, 0.35, 1.0) if near < run.tuning.beat_window else Color(1, 1, 1, 0.55)
	_ring_time += dt
	_ring.visible = _ring_time < 0.55
	if _ring.visible:
		var grow: float = 1.0 - pow(1.0 - _ring_time / 0.55, 2.5)
		_ring.scale = Vector2(0.6 + 4.4 * grow, 0.25 + 1.1 * grow)
		_ring.modulate.a = 1.0 - _ring_time / 0.55
	_show_flowers(left, right)
	Laps.lap(Laps.Part.THINGS)
	rider_view.kite = kite_view.kite_at
	fall.seed_value = run.seed_value
	_watch(dt, rider)
	rider_view.update(dt, rider, at, angle, held)
	Laps.lap(Laps.Part.RIDER)
	kite_view.stay_in(camera)
	var holder: Vector2 = at
	if fall.active:
		holder = fall.p[FallBody.Joint.HIP] + Vector2(0, 0.9)
		holder.y = minf(holder.y, run.terrain.y_at(holder.x))
		if fall.camel_x < 1.0e8:
			# Out of the way of the camel and its angry rider.
			holder.x += 5.6
		holder += Vector2(2.5, -1.1) * fall.kite_lift
	kite_view.update(dt, rider, rider_view.hand, holder, run.tricks.ribbons, run.tricks.charge, breeze)
	var chest: Vector2 = rider_view.position + Vector2(0, -0.6)
	var her: Vector2 = camera.to_screen(chest, screen)
	var cloth: Vector2 = camera.to_screen(kite_view.kite_at, screen)
	_moments.hush(her, cloth, 1.0 / unit)
	_elements.hush(her, cloth, 1.0 / unit)
	Laps.lap(Laps.Part.KITE)
	_light(at, rider)
	Laps.lap(Laps.Part.SHADOWS)
	_halo.position = at + Vector2(0, -0.9)
	_trail(dt, rider, at)
	Laps.lap(Laps.Part.SPRAY)
	_dust.set_unit(unit)
	_bits.set_unit(unit)
	_grains.set_unit(unit)
	_weather.update(dt, screen, run.ambience, rider, _shift, palette.colors, reduced_motion)
	Laps.lap(Laps.Part.WEATHER)
	_sky.scale = screen
	_sky_material.set_shader_parameter("aspect", camera.aspect)
	_sky_material.set_shader_parameter("flash", _weather.flash * _weather.flash)


## Gusts come and go, the same ones for everything that hangs or flies.
func _blow() -> void:
	var gust: float = 0.5 + 0.32 * sin(_time * 0.53) + 0.18 * sin(_time * 1.37 + 0.8)
	var a: Ambience = run.ambience
	breeze = clampf((0.22 + 0.78 * a.wind + 0.4 * a.storm) * (0.55 + 0.9 * gust), 0.0, 1.5)
	rider_view.breeze = breeze
	RenderingServer.global_shader_parameter_set("g_wind", breeze)


## Shadows, pools of light and the direction of the sun or moon. Lightning
## stands above everything for a moment and throws one hard shadow.
func _light(at: Vector2, rider: RiderSim) -> void:
	var bolt: float = smoothstep(0.55, 0.8, _weather.flash)
	_shadows.light(lerpf(_sun_up, 0.9, bolt), lerpf(0.74 * _sun_power, 0.95, bolt), bolt)
	_shadows.start()
	_shadows.left = camera.left() - 2.0
	_shadows.right = camera.right() + 2.0
	var lamp: float = clampf(palette.lamp, 0.0, 1.0)
	if fall.active:
		var hip: Vector2 = fall.p[FallBody.Joint.HIP]
		_shadows.flying(hip.x, run.terrain.y_at(hip.x) - hip.y - 0.7, 1.2, 0.8, 1.1)
		var board: Vector2 = (fall.p[FallBody.Joint.TAIL] + fall.p[FallBody.Joint.NOSE]) * 0.5
		_shadows.flying(board.x, run.terrain.y_at(board.x) - board.y, 1.6, 0.1, 0.8)
	else:
		_shadows.flying(at.x, run.terrain.y_at(at.x) - at.y, 1.9, 1.3 if rider.state != RiderSim.State.SIT else 0.8, 1.2)
	var kite: Vector2 = kite_view.kite_at
	_shadows.flying(kite.x, run.terrain.y_at(kite.x) - kite.y, 1.0, 0.5, 1.0)
	_elements.cast(_shadows, lamp)
	_roadside.cast(_shadows, lamp)
	_chaser.cast(_shadows)
	_flock.cast(_shadows, run.terrain)
	life.cast(_shadows)
	_shadows.finish()
	rider_view.puppet.set_warm(clampf(_roadside.lamp_at(at.x) * lamp * 1.3, 0.0, 1.0))
	var way: Vector2 = Vector2(cos(_sun_up), -sin(_sun_up)).lerp(Vector2(-0.35, -0.94), bolt)
	RenderingServer.global_shader_parameter_set("g_sun", Vector4(way.x, way.y, lerpf(_rim_light, 1.3, bolt), lerpf(_side_light, 1.2, bolt)))


## The height on the screen below which the sand she rides on fills the whole
## picture. The far dunes end there: a third of them was painted for nobody.
func _hidden_below(screen: Vector2) -> float:
	var low: float = -1.0e9
	var from: int = floori(camera.left()) - 4
	var to: int = ceili(camera.right()) + 4
	if to + 1 >= run.terrain.generated_to:
		return 1.0e6
	for e: Element in run.terrain.elements:
		# A hole in the sand shows what is behind.
		if (e.is_gap() or e.kind == Element.Kind.BRIDGE) and e.x1 > from - 2 and e.x0 < to + 2:
			return 1.0e6
	for x: int in range(from, to + 1, 3):
		low = maxf(low, run.terrain.grid_y(x))
	# Room for what lies between two steps, and for the soft edge.
	return screen.y * 0.5 + (low + 1.5 - camera.y) * screen.x / camera.shown_width()


func _place_layers(dt: float, screen: Vector2) -> void:
	_drift += dt
	_trend_y = lerpf(_trend_y, camera.y, 1.0 - exp(-1.1 * dt))
	var moved: float = camera.x - _last_x
	_last_x = camera.x
	_shift.x = fposmod(_shift.x + moved * 12.0, 1.0e5)
	var bounce: float = clampf(_trend_y - camera.y, -9.0, 9.0) * screen.y / LAYER_UNITS
	# When the view widens, near layers shrink a little more than far ones.
	var zoom: float = 38.0 / camera.width
	var region: int = run.terrain.region_at(camera.right() + 20.0)
	var hidden: float = _hidden_below(screen)
	for layer: DuneLayer in _layers:
		var unit: float = screen.y / LAYER_UNITS * lerpf(1.0, zoom, layer.follow * 0.8)
		layer.place(screen, unit, camera.x * layer.follow, bounce * layer.follow, region, run.seed_value, _drift, hidden)
	for i: int in _layers.size() - 1:
		_layers[i].covered_by(_layers[i + 1])
	_sky_material.set_shader_parameter("drift", fposmod(_drift * 0.004 + camera.x * 0.00012, 360.0))


## Colours change slowly, so they are refreshed every third frame.
func _paint(now: bool) -> void:
	if not now and _frame % 3 != 0:
		return
	var a: Ambience = run.ambience
	var x: float = run.rider.x + 12.0
	palette.update(a.day_time, a.storm, a.rain, run.terrain.region_weight(x, 1), run.terrain.region_weight(x, 2))
	var c: PackedColorArray = palette.colors
	var horizon: Color = c[Palette.HORIZON]
	var tones: Array[Color] = [
		Palette.blend(horizon, c[Palette.FAR], 0.45),
		Palette.blend(horizon, c[Palette.FAR], 0.85),
		Palette.blend(c[Palette.FAR], c[Palette.MID], 0.30),
		Palette.blend(c[Palette.FAR], c[Palette.MID], 0.70),
		Palette.blend(c[Palette.MID], c[Palette.NEAR], 0.06),
		Palette.blend(c[Palette.MID], c[Palette.NEAR], 0.42),
	]
	for i: int in _layers.size():
		var deeper: Color = tones[i + 1] if i < 5 else c[Palette.NEAR]
		var shade: Color = Palette.blend(tones[i], deeper, 0.85)
		var mist: Color = tones[i].lerp(horizon, 0.50 - 0.05 * float(i))
		mist.a = 0.85
		_layers[i].paint(tones[i], shade, mist, Palette.blend(tones[i], deeper, 0.62 - 0.07 * float(i)))
	if not shows(Extra.DUNES):
		RenderingServer.set_default_clear_color(tones[5])
	var near: Color = c[Palette.NEAR]
	var light: Color = Palette.blend(near, c[Palette.SUN], 0.20)
	_ground.paint(near, light, near.darkened(0.34))
	_elements.paint(near)
	fall.paint(near)
	_moments.paint(near, horizon, clampf(palette.lamp, 0.0, 1.0))
	_dust_color = Palette.blend(near, c[Palette.HORIZON], 0.62)
	var tint: Color = c[Palette.LIGHT]
	var rider: Color = c[Palette.RIDER]
	RenderingServer.global_shader_parameter_set("g_light", Vector4(tint.r, tint.g, tint.b, 1.0))
	RenderingServer.global_shader_parameter_set("g_haze", Vector4(tones[3].r, tones[3].g, tones[3].b, 1.0))
	RenderingServer.global_shader_parameter_set("g_rider", Vector4(rider.r, rider.g, rider.b, palette.lift))
	RenderingServer.global_shader_parameter_set("g_lamp", clampf(palette.lamp + 0.5 * a.storm, 0.0, 1.0))
	_halo.modulate.a = clampf(palette.lift * 4.0, 0.0, 1.0)
	_sky_material.set_shader_parameter("top", c[Palette.TOP])
	_sky_material.set_shader_parameter("horizon", horizon)
	_sky_material.set_shader_parameter("sun", c[Palette.SUN])
	_sky_material.set_shader_parameter("stars", palette.stars)
	_sky_material.set_shader_parameter("cover", clampf(a.rain * 0.8 + a.storm * 0.4, 0.0, 0.9))
	var up: float = (a.day_time - 0.215) / 0.61
	var sun_at: Vector2 = Vector2(0.86 - 0.30 * up, 0.60 - 0.42 * sin(clampf(up, -0.2, 1.2) * PI))
	_sky_material.set_shader_parameter("sun_at", sun_at)
	# By day the sun, at night the moon. Low light is long, warm and strong.
	var high: float = sin(clampf(up, 0.0, 1.0) * PI)
	var clear: float = (1.0 - 0.75 * a.rain) * (1.0 - 0.6 * a.storm)
	var moon: float = palette.stars * 0.9
	var day: float = smoothstep(-0.03, 0.08, up) * smoothstep(1.03, 0.92, up)
	_sun_up = lerpf(lerpf(0.42, 1.18, high), 0.80, clampf(moon, 0.0, 1.0))
	_sun_power = maxf(day, moon * 0.75) * clear
	_rim_light = maxf(day * lerpf(1.0, 0.42, high), moon * 0.85) * clear
	_side_light = lerpf(0.35, 1.0, _sun_power)
	var sun: Color = c[Palette.SUN]
	RenderingServer.global_shader_parameter_set("g_rim", Vector4(sun.r, sun.g, sun.b, 0.75 * day * clear))
	RenderingServer.global_shader_parameter_set("g_heat", smoothstep(0.75, 1.0, high) * day * clear)
	_weather.sun_at = sun_at
	_weather.beams = 0.36 * day * (1.0 - high * high) * (1.0 - a.rain) + 0.25 * a.storm * day if shows(Extra.SUNBEAMS) else 0.0
	var night: float = fposmod(a.day_time - 0.80, 1.0) / 0.42
	_sky_material.set_shader_parameter("moon_at", Vector2(0.80 - 0.16 * night, 0.52 - 0.36 * sin(clampf(night, 0.0, 1.0) * PI)))


func _show_flowers(left: float, right: float) -> void:
	# Rebuild the list only when a line arrives, leaves or loses a flower.
	var key: int = run.stats.flowers
	for e: Element in run.terrain.elements:
		if e.kind == Element.Kind.FLOWERS and e.x1 > left - 2.0 and e.x0 < right + 6.0:
			key = key * 31 + e.id
	if _flower_keys[0] == key:
		return
	_flower_keys[0] = key
	var n: int = 0
	var mm: MultiMesh = _flowers.multimesh
	for e: Element in run.terrain.elements:
		if e.kind != Element.Kind.FLOWERS or e.x1 < left - 2.0 or e.x0 > right + 6.0:
			continue
		for i: int in e.points.size():
			if e.taken[i] != 0 or n >= MAX_FLOWERS:
				continue
			mm.set_instance_transform_2d(n, Transform2D(0.0, e.points[i]))
			mm.set_instance_custom_data(n, Color(float(i) * 0.7, 0, 0, 0))
			n += 1
	mm.visible_instance_count = n


## Every rival in the picture must be drawn, the performance check asks.
func hidden_rivals() -> int:
	var hidden: int = 0
	for e: Element in run.terrain.elements:
		if e.kind == Element.Kind.RIVAL and not e.cut and e.x0 < camera.right() and e.x1 > camera.left() and not _rivals.is_shown(e):
			hidden += 1
	return hidden


## Her eyes, her face and her small gestures follow what is around her.
func _watch(dt: float, rider: RiderSim) -> void:
	rider_view.look_at = Vector2(1.0e6, 0.0)
	var danger: float = 1.0e9
	for e: Element in run.terrain.elements:
		if e.x0 > rider.x + 30.0:
			break
		if e.x1 < rider.x or e.used:
			continue
		if e.is_hazard():
			danger = e.x0 - rider.x
			rider_view.look_at = Vector2(e.x0, run.terrain.y_at(e.x0) - 0.5)
			break
		if e.kind == Element.Kind.RIVAL and not e.cut:
			rider_view.look_at = e.kite
			rider_view.tempt(RiderView.Act.POINT)
			break
	if danger < 15.0 and rider.state != RiderSim.State.SIT:
		rider_view.feel_quietly(RiderView.Mood.FOCUSED, 0.25)
	if run.chaser.state == ChaserSim.State.CHASE and not run.chaser.ahead:
		rider_view.tempt(RiderView.Act.LOOK_BACK)
	elif run.moment.kind == MomentSim.FESTIVAL and run.moment.is_active():
		rider_view.tempt(RiderView.Act.WAVE)
		rider_view.feel_quietly(RiderView.Mood.DELIGHTED, 0.3)
	elif run.moment.kind == MomentSim.STORM and run.moment.is_active():
		rider_view.tempt(RiderView.Act.LOOK_BACK)
	if rider.state == RiderSim.State.GLIDE and rider.state_time > 0.5:
		rider_view.feel_quietly(RiderView.Mood.DELIGHTED, 0.2)
	if rider.state == RiderSim.State.SIT and fposmod(_time, 9.0) < 3.0:
		rider_view.look_at = kite_view.kite_at
	if rider.state == RiderSim.State.GROUND and rider_view.is_dragging():
		_drag_wait -= dt
		if _drag_wait < 0.0:
			_drag_wait = 0.035
			var at: Vector2 = rider_view.joints[FallBody.Joint.HAND_F]
			at.y = run.terrain.y_at(at.x)
			_dust.emit(_time, at, Vector2(rider.vx * 0.5, -_rng.randf_range(0.6, 2.4)), _rng.randf_range(0.07, 0.18), 0.45, Color(_dust_color, 0.8))


## Sand, water and petals for the things that just happened.
func _react(at: Vector2) -> void:
	for i: int in run.events.count:
		var value: float = run.events.values[i]
		match run.events.types[i]:
			SimEvents.Type.LAND, SimEvents.Type.LAND_CLEAN, SimEvents.Type.LAND_PERFECT, SimEvents.Type.LAND_SLOPPY:
				if run.events.types[i] == SimEvents.Type.LAND_PERFECT:
					_ring_time = 0.0
					_ring.position = at + Vector2(0, 0.05)
					_ring.rotation = run.rider.angle
					camera.kick(1.0)
					rider_view.feel(RiderView.Mood.DELIGHTED if value > 9.0 else RiderView.Mood.PROUD, 0.9)
				elif run.events.types[i] == SimEvents.Type.LAND_SLOPPY:
					rider_view.wobble()
					rider_view.feel(RiderView.Mood.SCARED, 0.7)
				rider_view.landed(value)
				camera.landing(value)
				_ground.dent(at.x, value)
				_splash(at, value)
				_burst(at, int(clampf(value * 1.3, 4.0, 24.0)), clampf(value * 0.35, 1.5, 6.0))
			SimEvents.Type.JUMP:
				rider_view.hopped()
				_burst(at, 7, 2.2)
			SimEvents.Type.ROPE_ON, SimEvents.Type.ROOF_ON, SimEvents.Type.AWNING:
				rider_view.landed(8.0)
			SimEvents.Type.FLOWER:
				for k: int in 5:
					_bits.emit(_time, at + Vector2(0.6, -1.0), Vector2(_rng.randf_range(-3, 5) + run.rider.vx * 0.55, _rng.randf_range(-5, 0)), _rng.randf_range(0.05, 0.10), 0.6, Color("#FFB43A"))
			SimEvents.Type.POT, SimEvents.Type.ROCK_BREAK:
				var tone: Color = Color("#C05A33") if run.events.types[i] == SimEvents.Type.POT else Color("#7C5247")
				for k: int in 14:
					_bits.emit(_time, at + Vector2(_rng.randf_range(0, 1), _rng.randf_range(-0.9, 0)), Vector2(_rng.randf_range(0, 9) + run.rider.vx * 0.6, _rng.randf_range(-9, -1)), _rng.randf_range(0.08, 0.20), 0.9, tone)
				_burst(at, 10, 3.0)
			SimEvents.Type.CART, SimEvents.Type.CART_BREAK:
				_scatter(at, 22, Color("#F2CF72"))
				if run.events.types[i] == SimEvents.Type.CART_BREAK:
					_scatter(at, 10, Props.WOOD)
			SimEvents.Type.CRUMBLE_CRACK:
				_burst(at, 10, 2.4)
			SimEvents.Type.CRUMBLE:
				_scatter(at + Vector2(-2.0, 0.6), 14, Props.STONE_LIGHT)
			SimEvents.Type.NEAR_MISS:
				rider_view.feel(RiderView.Mood.SCARED, 0.45)
				camera.kick(0.7)
				_burst(at + Vector2(0, 0.4), 8, 3.0)
			SimEvents.Type.CAMEL:
				rider_view.landed(7.0)
				_scatter(at + Vector2(0.4, -0.3), 7, Props.MARIGOLD)
			SimEvents.Type.STORM_BACK:
				camera.kick(0.8)
				for k: int in 14:
					_dust.emit(_time, Vector2(run.moment.front + _rng.randf_range(0, 4), at.y - _rng.randf_range(0, 7)), Vector2(run.rider.vx * 0.3 - _rng.randf_range(4, 14), _rng.randf_range(-3, 3)), _rng.randf_range(0.3, 0.8), 0.9, Color(_dust_color, 0.6))
			SimEvents.Type.PLANKS:
				if run.moment.bridge != null:
					var gone: float = run.moment.bridge.load_x
					for k: int in 5:
						_bits.emit(_time, Vector2(gone + _rng.randf_range(-2, 1), run.terrain.y_at(gone) + _rng.randf_range(-0.2, 0.6)), Vector2(_rng.randf_range(-3, 4), _rng.randf_range(-6, 1)), _rng.randf_range(0.06, 0.16), 1.0, Color("#C98A57"))
			SimEvents.Type.BONK:
				camera.crash()
				_scatter(at + Vector2(0.2, -1.9), 12, Props.STONE_SHADE)
			SimEvents.Type.MOMENT_DONE:
				rider_view.feel(RiderView.Mood.PROUD, 1.4)
				camera.kick(1.4)
				for k: int in 40:
					_bits.emit(_time, at + Vector2(_rng.randf_range(-3, 14), -_rng.randf_range(2, 8)), Vector2(run.rider.vx * 0.9 + _rng.randf_range(-6, 6), _rng.randf_range(-9, 2)), _rng.randf_range(0.10, 0.24), 1.8, KiteView.RIBBON_COLORS[k % 8])
			SimEvents.Type.BEAT:
				camera.kick(1.0)
				_ring_time = 0.0
				_ring.position = at + Vector2(0, 0.05)
				_ring.rotation = run.rider.angle
				_scatter(at, 18, Props.MARIGOLD)
			SimEvents.Type.AIR_JUMP:
				rider_view.hopped()
				_ring_time = 0.1
				_ring.position = at + Vector2(0, 0.3)
				_ring.rotation = 0.0
				_scatter(at + Vector2(0, 0.3), 14, Color("#FFF1C4"))
			SimEvents.Type.PLACE:
				rider_view.feel(RiderView.Mood.DELIGHTED, 1.6)
				camera.kick(1.4)
				for k: int in 40:
					_bits.emit(_time, at + Vector2(_rng.randf_range(-2, 12), -_rng.randf_range(2, 9)), Vector2(run.rider.vx * 0.9 + _rng.randf_range(-6, 6), _rng.randf_range(-9, 2)), _rng.randf_range(0.10, 0.24), 1.8, Color("#F7C445") if k % 2 == 0 else Props.CREAM)
			SimEvents.Type.RECOVER:
				rider_view.feel(RiderView.Mood.DIZZY, 0.9)
				rider_view.wobble()
			SimEvents.Type.CUT, SimEvents.Type.DUEL_CUT:
				rider_view.feel(RiderView.Mood.DELIGHTED, 1.1)
				camera.kick(1.3)
				_scatter(at + Vector2(0, -1.0), 16, RivalView.STRING)
				_scatter(at + Vector2(0, -1.0), 10, Props.CRIMSON)
			SimEvents.Type.SNAP, SimEvents.Type.LASSO_HIT:
				rider_view.feel(RiderView.Mood.ANNOYED, 1.2)
				camera.crash()
				# Her ribbons blow away one by one.
				for k: int in 8:
					for j: int in 3:
						_bits.emit(_time, kite_view.kite_at + Vector2(_rng.randf_range(-1.5, 0.2), _rng.randf_range(0.2, 1.8)), Vector2(run.rider.vx * 0.55 - _rng.randf_range(2, 7), _rng.randf_range(-7, 2)), _rng.randf_range(0.10, 0.22), 1.2, KiteView.RIBBON_COLORS[k])
			SimEvents.Type.SPEND:
				for k: int in 12:
					_bits.emit(_time, at + Vector2(0.4, -1.0), Vector2(run.rider.vx * 0.7 + _rng.randf_range(-4, 7), _rng.randf_range(-9, 1)), _rng.randf_range(0.08, 0.18), 0.8, KiteView.RIBBON_COLORS[k % 8])
			SimEvents.Type.SHORTCUT:
				_burst(Vector2(run.chaser.x, run.terrain.y_at(run.chaser.x)), 16, 4.0)
			SimEvents.Type.CRASH:
				camera.crash()
				_burst(at, 26, 5.0)


## Bits of something that broke, thrown along with her.
func _scatter(at: Vector2, amount: int, tone: Color) -> void:
	for k: int in amount:
		_bits.emit(_time, at + Vector2(_rng.randf_range(-0.6, 0.9), _rng.randf_range(-0.6, 0.3)), Vector2(_rng.randf_range(-3, 7) + run.rider.vx * 0.6, _rng.randf_range(-10, 0)), _rng.randf_range(0.05, 0.16), 0.95, tone)


func _burst(at: Vector2, amount: int, power: float) -> void:
	for k: int in amount:
		var side: float = _rng.randf_range(-1.0, 1.0)
		_dust.emit(_time, at + Vector2(side * 0.5, -0.05), Vector2(side * power + run.rider.vx * 0.35, -_rng.randf_range(0.2, 1.0) * power), _rng.randf_range(0.14, 0.42), _rng.randf_range(0.5, 1.1), Color(_dust_color, 0.55))


## Single grains thrown out of the hole she lands in, forwards more than back.
func _splash(at: Vector2, hard: float) -> void:
	for k: int in int(clampf(hard * 3.0, 6.0, 44.0)):
		var way: float = _rng.randf_range(-2.7, -0.45)
		var push: float = _rng.randf_range(0.25, 1.0) * clampf(hard * 0.55, 2.0, 8.0)
		_grains.emit(_time, at + Vector2(_rng.randf_range(-0.7, 0.7), -0.03), Vector2.from_angle(way) * push + Vector2(run.rider.vx * _rng.randf_range(0.1, 0.85), 0), _rng.randf_range(0.028, 0.075), _rng.randf_range(0.5, 1.0), _grain_color())


func _grain_color() -> Color:
	return _dust_color.darkened(_rng.randf_range(0.0, 0.32))


## Steep sand does not hold: small slides run down behind her.
func _slides(dt: float, rider: RiderSim, at: Vector2) -> void:
	var slope: float = run.terrain.slope_at(at.x - 2.0)
	var steep: float = clampf((absf(slope) - 0.28) * 2.6, 0.0, 1.0) * clampf(rider.speed / 12.0, 0.0, 1.0)
	_slide += dt * steep * 46.0
	while _slide >= 1.0:
		_slide -= 1.0
		var x: float = at.x - _rng.randf_range(0.8, 7.0)
		if run.terrain.ravine_at(x) != null:
			continue
		var s: float = run.terrain.slope_at(x)
		var down: Vector2 = Vector2(1.0, s).normalized() * signf(s) * _rng.randf_range(1.2, 4.2)
		var root: Vector2 = Vector2(x, run.terrain.y_at(x) - 0.03)
		if _rng.randf() < 0.3:
			_dust.emit(_time, root, down * 0.8 + Vector2(0, -0.2), _rng.randf_range(0.08, 0.20), 0.7, Color(_dust_color, 0.45))
		else:
			_grains.emit(_time, root, down + Vector2(0, -0.9), _rng.randf_range(0.022, 0.055), 0.42, _grain_color())


## The wind lifts a veil of sand off the crests far from her.
func _smoke(dt: float) -> void:
	_pebble += dt * (2.0 + 16.0 * breeze)
	while _pebble >= 1.0:
		_pebble -= 1.0
		var x: float = _rng.randf_range(camera.left(), camera.right())
		if run.terrain.slope_at(x - 1.5) > -0.12 or run.terrain.slope_at(x + 1.5) < 0.05 or run.terrain.ravine_at(x) != null:
			continue
		_dust.emit(_time, Vector2(x, run.terrain.y_at(x) - 0.06), Vector2(-2.0 - 5.0 * breeze, -0.7), _rng.randf_range(0.10, 0.26), 1.1, Color(_dust_color, 0.34))


func _trail(dt: float, rider: RiderSim, at: Vector2) -> void:
	_smoke(dt)
	if rider.state != RiderSim.State.GROUND and rider.state != RiderSim.State.WALL and not (rider.state == RiderSim.State.CRASH and absf(rider.vx) > 1.0):
		return
	_slides(dt, rider, at)
	# She throws more sand the faster she is and the more the ground turns.
	var turn: float = clampf(absf(run.terrain.slope_at(at.x + 0.8) - run.terrain.slope_at(at.x - 0.8)) * 5.0, 0.0, 1.0)
	_spray += dt * clampf((rider.speed - 5.0) * (2.8 + 2.2 * turn), 0.0, 125.0)
	var tail: Vector2 = Vector2(-0.8, 0.0).rotated(rider.angle)
	while _spray >= 1.0:
		_spray -= 1.0
		var lift: float = _rng.randf()
		if rider.on_water:
			_bits.emit(_time, at + tail * _rng.randf_range(-0.4, 1.0), Vector2(rider.vx * _rng.randf_range(0.3, 0.8), rider.vy * 0.5 - 2.0 - 5.0 * lift), _rng.randf_range(0.035, 0.085), 0.5, Color(0.80, 0.94, 0.92, 0.9))
			continue
		var power: float = (0.4 + rider.speed * 0.06) * (1.0 + 0.8 * turn)
		if _rng.randf() < 0.6:
			_grains.emit(_time, at + tail * _rng.randf_range(0.3, 1.1) + Vector2(0, -0.03), Vector2(rider.vx * _rng.randf_range(0.25, 0.75), rider.vy * 0.4 - power * (0.6 + 2.0 * lift)), _rng.randf_range(0.022, 0.062), 0.35 + 0.5 * lift, _grain_color())
			continue
		_dust.emit(_time, at + tail + Vector2(0, -0.04), Vector2(rider.vx * _rng.randf_range(0.10, 0.40), rider.vy * 0.25 - power * lift * 1.7), 0.12 + 0.30 * lift, 0.40 + (0.65 + 0.9 * clampf((rider.speed - 18.0) / 14.0, 0.0, 1.0)) * lift, Color(_dust_color, 0.30 + 0.25 * (1.0 - lift)))


func has_thunder() -> bool:
	return _weather.struck


## Draws every material once so nothing stutters the first time it is used.
func warm_up() -> void:
	for i: int in 3:
		_dust.emit(_time, Vector2(camera.x, camera.y), Vector2.ZERO, 0.2, 0.2, Color.WHITE)
		_bits.emit(_time, Vector2(camera.x, camera.y), Vector2.ZERO, 0.2, 0.2, Color.WHITE)
	_grains.emit(_time, Vector2(camera.x, camera.y), Vector2.ZERO, 0.2, 0.2, Color.WHITE)
	_flowers.multimesh.visible_instance_count = 1
	for node: MeshInstance2D in [_weather.back, _weather.front, _weather.sand, _weather.rain]:
		node.visible = true
	_weather.rush.visible = true
	_ring.visible = true
	_ring_time = 0.0
	_chaser.warm_up()
	_moments.warm_up()
	journey.warm_up()
	ghost.warm_up()
	_beat.visible = true
	fall.warm_up()
	_rivals.warm_up()
