class_name Palette
extends RefCounted
## Blends the colours of the day in OKLab, never in plain RGB, so a blend of
## orange and blue stays clean instead of turning grey.

const PATH: String = "res://content/palettes.json"
const KEYS: PackedStringArray = ["top", "horizon", "far", "mid", "near", "sun", "light", "rider"]
const TOP: int = 0
const HORIZON: int = 1
const FAR: int = 2
const MID: int = 3
const NEAR: int = 4
const SUN: int = 5
const LIGHT: int = 6
const RIDER: int = 7

const DUST: Color = Color("#D8A567")
const FORT: Color = Color("#A84E3A")
const GARDEN: Color = Color("#5E7F62")

var colors: PackedColorArray = PackedColorArray()
var lift: float = 0.0
var lamp: float = 0.0
var stars: float = 0.0
var _at: PackedFloat64Array = PackedFloat64Array()
var _labs: Array[PackedVector3Array] = []
var _extra: PackedVector3Array = PackedVector3Array()
var _dust: Vector3 = to_lab(DUST)
var _fort: Vector3 = to_lab(FORT)
var _garden: Vector3 = to_lab(GARDEN)


func _init() -> void:
	colors.resize(KEYS.size())
	for entry: Dictionary in Content.read(PATH)["times"]:
		var row: PackedVector3Array = PackedVector3Array()
		for key: String in KEYS:
			row.append(to_lab(Color(String(entry[key]))))
		_labs.append(row)
		_at.append(entry["at"])
		_extra.append(Vector3(entry["lift"], entry["lamp"], entry["stars"]))


## Updates every colour for this moment.
func update(day_time: float, storm: float, rain: float, fort: float, garden: float) -> void:
	var count: int = _at.size()
	var i: int = count - 1
	while i >= 0 and _at[i] > day_time:
		i -= 1
	var a: int = i if i >= 0 else count - 1
	var b: int = (a + 1) % count
	var from: float = _at[a]
	var length: float = fposmod(_at[b] - from, 1.0)
	var t: float = clampf(fposmod(day_time - from, 1.0) / maxf(length, 0.0001), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var extra: Vector3 = _extra[a].lerp(_extra[b], t)
	lift = extra.x
	lamp = extra.y
	stars = extra.z * (1.0 - storm) * (1.0 - 0.8 * rain)
	var light: Vector3 = _labs[a][LIGHT].lerp(_labs[b][LIGHT], t)
	for k: int in KEYS.size():
		var lab: Vector3 = _labs[a][k].lerp(_labs[b][k], t)
		if k == MID or k == FAR:
			lab = _towards(lab, _fort, fort * 0.16)
			lab = _towards(lab, _garden, garden * 0.22)
		if k == NEAR:
			lab = _towards(lab, _fort, fort * 0.12)
			lab = _towards(lab, _garden, garden * 0.10)
		if storm > 0.0 and k <= NEAR:
			var dust: Vector3 = _dust
			dust.x *= lerpf(0.42, 1.0, light.x)
			lab = lab.lerp(dust, storm * (0.62 if k <= HORIZON else 0.42 if k <= MID else 0.08))
		if rain > 0.0 and k <= NEAR:
			# Rain clouds are cool blue, never brown.
			lab.y = lerpf(lab.y, 0.004, 0.55 * rain)
			lab.z = lerpf(lab.z, -0.038, 0.66 * rain)
			lab.x *= 1.0 - 0.10 * rain
		colors[k] = from_lab(lab)


## Moves only the hue and saturation, keeping the lightness of the time of day.
static func _towards(lab: Vector3, goal: Vector3, amount: float) -> Vector3:
	return Vector3(lab.x, lerpf(lab.y, goal.y, amount), lerpf(lab.z, goal.z, amount))


static func to_lab(c: Color) -> Vector3:
	var l: Color = c.srgb_to_linear()
	var x: float = pow(0.4122214708 * l.r + 0.5363325363 * l.g + 0.0514459929 * l.b, 1.0 / 3.0)
	var y: float = pow(0.2119034982 * l.r + 0.6806995451 * l.g + 0.1073969566 * l.b, 1.0 / 3.0)
	var z: float = pow(0.0883024619 * l.r + 0.2817188376 * l.g + 0.6299787005 * l.b, 1.0 / 3.0)
	return Vector3(
		0.2104542553 * x + 0.7936177850 * y - 0.0040720468 * z,
		1.9779984951 * x - 2.4285922050 * y + 0.4505937099 * z,
		0.0259040371 * x + 0.7827717662 * y - 0.8086757660 * z)


static func from_lab(v: Vector3) -> Color:
	var x: float = v.x + 0.3963377774 * v.y + 0.2158037573 * v.z
	var y: float = v.x - 0.1055613458 * v.y - 0.0638541728 * v.z
	var z: float = v.x - 0.0894841775 * v.y - 1.2914855480 * v.z
	x = x * x * x
	y = y * y * y
	z = z * z * z
	return Color(
		maxf(4.0767416621 * x - 3.3077115913 * y + 0.2309699292 * z, 0.0),
		maxf(-1.2684380046 * x + 2.6097574011 * y - 0.3413193965 * z, 0.0),
		maxf(-0.0041960863 * x - 0.7034186147 * y + 1.7076147010 * z, 0.0)).linear_to_srgb()


static func blend(a: Color, b: Color, t: float) -> Color:
	return from_lab(to_lab(a).lerp(to_lab(b), t))
