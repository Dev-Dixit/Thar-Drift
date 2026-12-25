class_name Postcard
extends Control
## A picture with a paper rim. Its story has no words: the golden kite tears
## loose at home, sails past every place, and comes down at the last one.

const TIME: float = 7.0
const RIM: float = 0.028
## Where the kite enters and leaves each picture, and how large it is.
const PATHS: Array = [
	[Vector2(4.3, 1.15), Vector2(9.2, 0.5), 0.55], [Vector2(3.4, 1.9), Vector2(8.6, 0.9), 0.20], [Vector2(3.2, 2.2), Vector2(9.0, 1.3), 0.25],
	[Vector2(3.0, 1.7), Vector2(7.2, 0.9), 0.30], [Vector2(2.9, 2.3), Vector2(6.0, 0.9), 0.36], [Vector2(3.4, 2.6), Vector2(8.0, 1.0), 0.43],
	[Vector2(4.8, 2.9), Vector2(8.2, 2.7), 0.50], [Vector2(8.8, 0.6), Vector2(4.6, 2.2), 0.74],
]

var place: int = -1
var age: float = 0.0
var _picture: Node2D = Node2D.new()
var _clip: Control = Control.new()
var _back: MeshInstance2D = MeshInstance2D.new()
var _kite: MeshInstance2D = MeshInstance2D.new()
var _string: PackedVector2Array = PackedVector2Array()
var _line: Line2D = Line2D.new()
var _wind: Array[Line2D] = []
var _rim: StyleBoxFlat = Style.box(Color("#FBEFD6"), 14.0)
static var _scenes: Dictionary = {}
static var _golden: ArrayMesh = null


static func release() -> void:
	_scenes.clear()
	_golden = null


func _init(golden: Dictionary) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_clip.add_child(_picture)
	if _golden == null:
		_golden = Cards.golden(golden)
	_back.material = Icons.soft_material()
	_kite.material = Icons.soft_material()
	_kite.mesh = _golden
	_picture.add_child(_back)
	for k: int in 5:
		var gust: Line2D = Line2D.new()
		gust.width = 0.035
		gust.antialiased = true
		gust.default_color = Color(1, 0.97, 0.88, 0.0)
		gust.points = PackedVector2Array([Vector2.ZERO, Vector2(0.5, -0.06), Vector2(1.0, 0.05), Vector2(1.7, 0.0)])
		_wind.append(gust)
		_picture.add_child(gust)
	_line.width = 0.022
	_line.antialiased = true
	_line.default_color = Color("#FFF4DF")
	_string.resize(12)
	_picture.add_child(_line)
	_picture.add_child(_kite)
	resized.connect(_fit)


func _fit() -> void:
	var rim: float = size.x * RIM
	_clip.position = Vector2(rim, rim)
	_clip.size = size - Vector2(rim, rim) * 2.0
	_picture.scale = Vector2.ONE * maxf(_clip.size.x / Cards.WIDE, _clip.size.y / Cards.TALL)
	queue_redraw()


func _draw() -> void:
	draw_style_box(_rim, Rect2(Vector2.ZERO, size))


func show_place(next: int) -> void:
	place = next
	age = 0.0
	if not _scenes.has(next):
		_scenes[next] = Cards.scene(next)
	_back.mesh = _scenes[next]
	_pose()


func tick(dt: float) -> void:
	if place >= 0:
		age += dt
		_pose()


## Where the string is tied: grandfather's hand, or Mira's at the lake.
func _pose() -> void:
	var path: Array = PATHS[place]
	var from: Vector2 = path[0]
	var to: Vector2 = path[1]
	var big: float = path[2]
	var t: float = clampf(age / (TIME - 0.6), 0.0, 1.0)
	var tied: bool = false
	var hand: Vector2 = Vector2.ZERO
	var gust: float = 0.0
	var at: Vector2 = from
	if place == 0:
		hand = Vector2(3.14, 2.03)
		gust = smoothstep(0.22, 0.32, t) * (1.0 - smoothstep(0.62, 0.8, t))
		tied = t < 0.42
		var free: float = maxf(t - 0.42, 0.0) / 0.58
		at = from.lerp(to, free * free * 0.4 + free * 0.6) + Vector2(0, -0.9 * sin(free * PI))
		at += Vector2(0.3, 0.12) * gust * float(tied) + Vector2(sin(age * 21.0), cos(age * 17.0)) * 0.06 * gust
		big *= 1.0 - 0.45 * free
	elif place == 7:
		var down: float = 1.0 - pow(1.0 - clampf(t / 0.7, 0.0, 1.0), 2.0)
		at = from.lerp(to, down) + Vector2(0, 0.5 * sin(down * PI))
		hand = Vector2(2.94, 3.38)
		tied = t > 0.55
		big *= 0.7 + 0.3 * down
	else:
		at = from.lerp(to, t) + Vector2(0, -0.35 * sin(t * PI * 2.0))
		gust = 0.6 * sin(t * PI)
	at += Vector2(0.06 * sin(age * 1.7), 0.09 * sin(age * 2.3))
	_kite.position = at
	_kite.scale = Vector2(big, big)
	_kite.rotation = 0.30 + 0.12 * sin(age * 2.6) + 0.35 * gust
	_line.visible = tied or place != 7
	var low: Vector2 = at + Vector2(0, 0.1) * big
	var end: Vector2 = hand if tied else low + Vector2(-1.5, 1.2) * minf(big * 2.4, 1.0)
	for k: int in _string.size():
		var f: float = float(k) / float(_string.size() - 1)
		var p: Vector2 = low.lerp(end, f)
		p.y += (0.22 if tied else 0.10) * sin(f * PI)
		if not tied:
			p += Vector2(0.0, 0.09 * sin(f * 9.0 - age * 6.0) * f)
		_string[k] = p
	_line.points = _string
	for k: int in _wind.size():
		var run: float = fposmod(age * 0.9 + float(k) * 0.37, 1.0)
		_wind[k].position = Vector2(lerpf(-1.5, 9.0, run), 0.55 + 0.58 * float(k))
		_wind[k].default_color.a = 0.65 * gust * sin(run * PI)
