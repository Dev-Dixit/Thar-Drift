class_name LoadingScreen
extends Screen
## The dawn horizon with a small kite that rises as things really get ready.
## The boot splash and the web page show the same picture.

const TOP: Color = Color("#5B6C9E")
const HORIZON: Color = Color("#F6C7A6")
const FAR: Color = Color("#D9A79A")
const NEAR: Color = Color("#7A4F66")

var progress: float = 0.0
var _shown: float = 0.0
var _clock: float = 0.0
var _sky: TextureRect = TextureRect.new()


func _init() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP
	modulate.a = 1.0
	# The web page has already lifted the kite this far.
	if OS.has_feature("web"):
		_shown = 0.6
	var g: Gradient = Gradient.new()
	g.set_color(0, TOP)
	g.set_color(1, HORIZON)
	var t: GradientTexture2D = GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0, 1)
	t.height = 512
	t.width = 8
	_sky.texture = t
	_sky.stretch_mode = TextureRect.STRETCH_SCALE
	_sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sky.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sky.anchor_bottom = 0.72
	_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sky.show_behind_parent = true
	add_child(_sky)


func tick(dt: float) -> void:
	if is_open or modulate.a > 0.0:
		_clock += dt
		_shown = move_toward(_shown, progress, dt * 1.1)
		queue_redraw()
	var goal: float = 1.0 if is_open else 0.0
	modulate.a = move_toward(modulate.a, goal, dt * 1.8)
	visible = modulate.a > 0.0


func has_arrived() -> bool:
	return _shown >= 1.0


## Same outline as tools/make_images.py and the web page.
static func dune(points: int, area: Vector2, y: float, swell: float, turn: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in points + 1:
		var t: float = float(i) / float(points)
		out.append(Vector2(t * area.x, (y - swell * sin(t * 3.1 + turn)) * area.y))
	out.append(area + Vector2(0, 2))
	out.append(Vector2(0, area.y + 2.0))
	return out


func _draw() -> void:
	var a: Vector2 = size
	draw_rect(Rect2(0, a.y * 0.70, a.x, a.y * 0.31), HORIZON)
	for k: int in 2:
		var tone: Color = FAR if k == 0 else NEAR
		var shape: PackedVector2Array = dune(48, a, 0.76 if k == 0 else 0.90, 0.035 if k == 0 else 0.06, 0.4 if k == 0 else 2.2)
		draw_colored_polygon(shape, tone)
		draw_polyline(shape.slice(0, 49), tone, 2.0, true)
	var x: float = a.x * 0.5 + sin(_clock * 1.4) * 5.0
	var y: float = lerpf(a.y * 0.66, a.y * 0.34, smoothstep(0.0, 1.0, _shown))
	var hand: Vector2 = Vector2(a.x * 0.44, a.y * 0.90)
	var line: PackedVector2Array = PackedVector2Array()
	for i: int in 25:
		var t: float = float(i) / 24.0
		line.append(hand.lerp(Vector2(x, y), t) + Vector2(18.0 * sin(t * PI), 26.0 * sin(t * PI)))
	draw_polyline(line, Color(1, 0.96, 0.88, 0.75), 2.0, true)
	draw_kite(self, Vector2(x, y), a.y * 0.055, 0.12 + 0.06 * sin(_clock * 2.0))


static func draw_kite(item: CanvasItem, at: Vector2, k: float, turn: float) -> void:
	var p: Array[Vector2] = []
	for v: Vector2 in [Vector2(0, -1.07), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2.ZERO, Vector2(0.28, 1.28), Vector2(-0.28, 1.28), Vector2(0, 0.82)]:
		p.append(at + v.rotated(turn) * k)
	_face(item, PackedVector2Array([p[7], p[5], p[6]]), Color("#F4A02C"))
	_face(item, PackedVector2Array([p[0], p[4], p[3]]), Color("#D8433F"))
	_face(item, PackedVector2Array([p[1], p[2], p[4]]), Color("#D8433F"))
	_face(item, PackedVector2Array([p[0], p[1], p[4]]), Color("#FCEBCB"))
	_face(item, PackedVector2Array([p[4], p[2], p[3]]), Color("#FCEBCB"))


static func _face(item: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	item.draw_colored_polygon(points, color)
	var ring: PackedVector2Array = points.duplicate()
	ring.append(points[0])
	item.draw_polyline(ring, color, 1.5, true)
