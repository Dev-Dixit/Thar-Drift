class_name Shape
extends RefCounted
## Builds flat meshes whose every outline carries its own soft edge. MSAA does
## nothing in the Compatibility renderer, so each outline gets a thin strip
## that fades to transparent. The strip has no width here: UV holds its outward
## direction and the shader pushes it out by about 1.5 screen pixels.
##
## UV also carries two small whole numbers (each times 4): a tag in x (bone
## number, or lamp) and a sway strength in y.

const TAG_LAMP: int = 1
const TAG_GLOW: int = 2
const TAG_EDGE: int = 3
const MITER: float = 1.7

var tag: int = 0
var sway: int = 0
## Optional sway for each point of the next polygon only.
var point_sway: PackedInt32Array = PackedInt32Array()
var _v: PackedVector2Array = PackedVector2Array()
var _c: PackedColorArray = PackedColorArray()
var _n: PackedVector2Array = PackedVector2Array()
var _i: PackedInt32Array = PackedInt32Array()


func is_empty() -> bool:
	return _v.is_empty()


func _vertex(p: Vector2, color: Color, normal: Vector2) -> void:
	_v.append(p)
	_c.append(color)
	_n.append(Vector2(normal.x + 4.0 * float(tag), normal.y + 4.0 * float(sway)))


## A filled polygon. With two colours it is shaded from top to bottom.
func poly(points: PackedVector2Array, color: Color, low: Color = Color.TRANSPARENT) -> void:
	var count: int = points.size()
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(points)
	if tris.is_empty():
		return
	var y0: float = points[0].y
	var y1: float = y0
	var area: float = 0.0
	for k: int in count:
		y0 = minf(y0, points[k].y)
		y1 = maxf(y1, points[k].y)
		area += points[k].cross(points[(k + 1) % count])
	var side: float = 1.0 if area > 0.0 else -1.0
	var shade: bool = low.a > 0.0
	var base: int = _v.size()
	for k: int in count:
		var p: Vector2 = points[k]
		var a: Vector2 = (p - points[(k + count - 1) % count]).normalized().orthogonal() * side
		var b: Vector2 = (points[(k + 1) % count] - p).normalized().orthogonal() * side
		var normal: Vector2 = a + b
		normal = normal / maxf(1.0 + a.dot(b), 0.35)
		normal = normal.limit_length(MITER)
		if point_sway.size() == count:
			sway = point_sway[k]
		var tone: Color = color.lerp(low, (p.y - y0) / maxf(y1 - y0, 0.001)) if shade else color
		_vertex(p, tone, normal * -0.35)
		_vertex(p, Color(tone, 0.0), normal)
	if point_sway.size() == count:
		sway = 0
		point_sway = PackedInt32Array()
	for t: int in tris:
		_i.append(base + t * 2)
	for k: int in count:
		var m: int = (k + 1) % count
		_quad(base + k * 2, base + m * 2, base + m * 2 + 1, base + k * 2 + 1)


func _quad(a: int, b: int, c: int, d: int) -> void:
	_i.append_array(PackedInt32Array([a, b, c, a, c, d]))


func rect(x: float, y: float, w: float, h: float, color: Color, low: Color = Color.TRANSPARENT) -> void:
	poly(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h)]), color, low)


func ellipse(center: Vector2, rx: float, ry: float, color: Color, low: Color = Color.TRANSPARENT, tilt: float = 0.0, steps: int = 20) -> void:
	# Large round shapes need more corners to look round.
	if steps == 20 and maxf(rx, ry) > 0.8:
		steps = 40
	var points: PackedVector2Array = PackedVector2Array()
	for k: int in steps:
		var a: float = TAU * float(k) / float(steps)
		points.append(center + Vector2(cos(a) * rx, sin(a) * ry).rotated(tilt))
	poly(points, color, low)


## A limb: a rounded bar from a to b that can taper.
func limb(a: Vector2, b: Vector2, ra: float, rb: float, color: Color, low: Color = Color.TRANSPARENT) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var turn: float = (b - a).angle()
	for k: int in 7:
		points.append(a + Vector2.from_angle(turn + PI * 0.5 + PI * float(k) / 6.0) * ra)
	for k: int in 7:
		points.append(b + Vector2.from_angle(turn - PI * 0.5 + PI * float(k) / 6.0) * rb)
	poly(points, color, low)


## A curved line of changing width.
func stroke(points: PackedVector2Array, w0: float, w1: float, color: Color) -> void:
	var outline: PackedVector2Array = PackedVector2Array()
	var back: PackedVector2Array = PackedVector2Array()
	var count: int = points.size()
	for k: int in count:
		var dir: Vector2 = (points[mini(k + 1, count - 1)] - points[maxi(k - 1, 0)]).normalized().orthogonal()
		var w: float = lerpf(w0, w1, float(k) / float(count - 1)) * 0.5
		outline.append(points[k] + dir * w)
		back.append(points[k] - dir * w)
	back.reverse()
	outline.append_array(back)
	poly(outline, color)


## A soft light: full colour in the middle, nothing at the rim.
func glow(center: Vector2, radius: float, color: Color, steps: int = 20) -> void:
	var base: int = _v.size()
	_vertex(center, color, Vector2.ZERO)
	for ring: int in 2:
		for k: int in steps:
			var a: float = TAU * float(k) / float(steps)
			_vertex(center + Vector2.from_angle(a) * radius * (0.45 if ring == 0 else 1.0), Color(color, color.a * 0.38 if ring == 0 else 0.0), Vector2.ZERO)
	for k: int in steps:
		var m: int = (k + 1) % steps
		_i.append_array(PackedInt32Array([base, base + 1 + k, base + 1 + m]))
		_quad(base + 1 + k, base + 1 + m, base + 1 + steps + m, base + 1 + steps + k)


## A pointed or rounded arch opening, used for windows, gates and pavilions.
static func arch(x: float, y: float, w: float, h: float, steps: int = 7) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array([Vector2(x + w, y + h), Vector2(x, y + h)])
	var spring: float = y + w * 0.62
	for k: int in steps:
		var t: float = float(k) / float(steps - 1)
		var a: float = t * PI
		var lift: float = pow(sin(a), 0.75) + 0.16 * pow(sin(a), 6.0)
		points.append(Vector2(x + w * 0.5 - cos(a) * w * 0.5, spring - lift * w * 0.55))
	return points


func build(into: ArrayMesh = null) -> ArrayMesh:
	var mesh: ArrayMesh = into if into != null else ArrayMesh.new()
	mesh.clear_surfaces()
	if _v.is_empty():
		return mesh
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _n
	arrays[Mesh.ARRAY_INDEX] = _i
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Keeps an item visible when its shader moves it away from where the mesh is.
static func never_cull(item: CanvasItem) -> void:
	RenderingServer.canvas_item_set_custom_rect(item.get_canvas_item(), true, Rect2(-1.0e6, -1.0e6, 2.0e6, 2.0e6))
