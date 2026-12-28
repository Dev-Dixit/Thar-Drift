class_name Life
extends Node2D
## Small living things beside the track. They do their own thing until she
## comes near, and then they notice her. They stand behind the sand line, never
## close to a danger, and the simulation knows nothing about them.

signal heard(what: String, at: Vector2)

const SLOT: float = 19.0
const POOL: int = 6
const NEVER: float = -1.0
const DAY: Array[Array] = [
	["goats", "lizard", "beetle", "tumbleweed", "gerbils", "dog", "carrier", "butterflies", "eagle", "cat"],
	["dog", "cat", "hens", "children", "washing", "tea", "carrier", "goats", "peacock", "eagle"],
	["peacock", "butterflies", "heron", "hens", "children", "washing", "lizard", "cat", "tea", "butterflies"],
]
const NIGHT: Array[Array] = [
	["fireflies", "gerbils", "goats", "tumbleweed", "dog", "fireflies"],
	["cat", "tea", "dog", "fireflies", "washing", "cat"],
	["fireflies", "heron", "cat", "tea", "fireflies", "peacock"],
]
## How far before the thing she wakes it, in metres.
const SHY: Dictionary = {
	"goats": 9.0, "lizard": 8.0, "beetle": 6.0, "tumbleweed": 40.0, "gerbils": 13.0, "dog": 11.0,
	"carrier": 9.0, "butterflies": 6.0, "eagle": 14.0, "cat": 8.0, "hens": 9.0, "children": 16.0,
	"washing": 1.0, "tea": 8.0, "peacock": 12.0, "heron": 9.0, "fireflies": 5.0,
}
## The small ones are drawn larger than life, or nobody would see them.
const BIG: Dictionary = {"lizard": 1.7, "gerbils": 1.5, "beetle": 1.6, "hens": 1.35, "butterflies": 1.45, "cat": 1.25, "dog": 1.15}
const WIDE: Dictionary = {"washing": 3.6, "goats": 2.6, "children": 2.6, "hens": 1.8, "gerbils": 1.8, "tea": 1.6}
const TALL: Dictionary = {"washing": 1.6, "goats": 1.0, "children": 1.3, "hens": 0.5, "gerbils": 0.4, "tea": 1.2, "carrier": 2.4, "peacock": 1.0, "dog": 0.7, "cat": 0.5, "heron": 1.2, "lizard": 0.1, "beetle": 0.3}

## The one wind of the world, set from outside.
var breeze: float = 0.4
## Only this kind, for the pictures that show each one.
var wanted: String = ""
## Trees and houses: nobody stands in front of them.
var roadside: Roadside
var _nodes: Array[Puppet] = []
var _slots: PackedInt32Array = PackedInt32Array()
var _kind: PackedStringArray = PackedStringArray()
var _home: PackedVector2Array = PackedVector2Array()
var _x: PackedFloat32Array = PackedFloat32Array()
var _woke: PackedFloat32Array = PackedFloat32Array()
var _meshes: Dictionary = {}
var _clock: float = 0.0


func _init() -> void:
	_meshes = {
		"goats": Critters.goats(), "dog": Critters.dog(), "cat": Critters.cat(), "lizard": Critters.lizard(),
		"peacock": Critters.peacock(), "hens": Critters.hens(), "gerbils": Critters.gerbils(), "beetle": Critters.beetle(),
		"butterflies": Critters.butterflies(), "fireflies": Critters.fireflies(), "tumbleweed": Critters.tumbleweed(),
		"eagle": Critters.eagle(), "children": Critters.children(), "carrier": Critters.water_carrier(),
		"tea": Critters.tea_man(), "washing": Critters.washing(), "heron": Critters.heron(),
	}
	for i: int in POOL:
		var p: Puppet = Puppet.new(false)
		p.visible = false
		_nodes.append(p)
		_slots.append(-999999)
		_kind.append("")
		_home.append(Vector2.ZERO)
		_x.append(0.0)
		_woke.append(NEVER)
		add_child(p)


func forget() -> void:
	_slots.fill(-999999)
	for p: Puppet in _nodes:
		p.visible = false


func update(dt: float, terrain: Terrain, rider: RiderSim, at: Vector2, left: float, right: float, night: float) -> void:
	_clock += dt
	var first: int = floori((left - 6.0) / SLOT)
	for n: int in range(first, first + POOL):
		var i: int = posmod(n, POOL)
		if _slots[i] == n or float(n + 1) * SLOT + 9.0 > float(terrain.generated_to):
			continue
		if n >= 1 and not roadside.knows((float(n) + 0.5) * SLOT):
			continue
		_slots[i] = n
		_settle(terrain, i, n, night)
		break
	for i: int in POOL:
		var p: Puppet = _nodes[i]
		if not p.visible or _slots[i] < -99999:
			continue
		if _x[i] < left - 5.0 or _x[i] > right + 5.0:
			continue
		if _woke[i] == NEVER and at.x > _x[i] - maxf(float(SHY[_kind[i]]), rider.vx * 0.85) and rider.state != RiderSim.State.SIT:
			_woke[i] = 0.0
			heard.emit(_kind[i], Vector2(_x[i], at.y))
		elif _woke[i] >= 0.0:
			_woke[i] += dt
		_pose(i, dt, terrain, rider, at)
		p.push()


## Where one stands that she just reached, or far away. For the pictures.
func awake(at_least: float) -> Vector2:
	for i: int in POOL:
		if _nodes[i].visible and _woke[i] >= at_least and _woke[i] < at_least + 0.15:
			return _nodes[i].position
	return Vector2(-1.0e6, 0.0)


func cast(shadows: Shadows) -> void:
	for i: int in POOL:
		if _nodes[i].visible and TALL.has(_kind[i]):
			shadows.standing(_x[i], float(WIDE.get(_kind[i], 0.9)) * _nodes[i].scale.x, float(TALL[_kind[i]]) * _nodes[i].scale.x, Shadows.Look.BLOB, 0.7)
		elif _nodes[i].visible and _kind[i] == "eagle":
			shadows.flying(_x[i], 4.0, 2.0, 0.2, 0.8)


func _settle(terrain: Terrain, i: int, n: int, night: float) -> void:
	var roll: int = absi(hash(Vector3i(terrain.seed_value, n, 77)))
	var x: float = (float(n) + 0.2 + 0.6 * float((roll >> 8) % 100) / 100.0) * SLOT
	var region: int = terrain.region_at(x)
	var kinds: Array = NIGHT[region] if night > 0.6 else DAY[region]
	# Going through the list in order spreads them out: no kind comes twice in a row.
	var kind: String = kinds[posmod(n + terrain.seed_value, kinds.size())]
	if wanted != "":
		kind = wanted
	var wide: float = float(WIDE.get(kind, 1.2))
	var free: bool = false
	for k: int in 5:
		var spot: float = (float(n) + 0.5) * SLOT + fposmod(x - float(n) * SLOT + 4.1 * float(k), SLOT) * 0.8 - 0.4 * SLOT
		if spot > 20.0 and not roadside.stands_at(spot, wide) and _is_free(terrain, spot, wide):
			x = spot
			free = true
			break
	_nodes[i].visible = free and (roll >> 3) % 10 < 8
	if not _nodes[i].visible:
		return
	_kind[i] = kind
	_x[i] = x
	_home[i] = Vector2(x, terrain.y_at(x))
	_woke[i] = NEVER
	_nodes[i].mesh = _meshes[kind]
	_nodes[i].rotation = 0.0
	_nodes[i].scale = Vector2.ONE * float(BIG.get(kind, 1.0))
	_nodes[i].set_lift(1.0 if kind == "fireflies" else 0.0)
	for k: int in Puppet.MAX_BONES:
		_nodes[i].set_bone(k, Vector2.ZERO, 0.0)


## Far enough from every danger, and not in the way of a big moment.
func _is_free(terrain: Terrain, x: float, wide: float) -> bool:
	for e: Element in terrain.elements:
		if e.kind == Element.Kind.FLOWERS or e.kind == Element.Kind.DUEL or e.kind == Element.Kind.RIVAL or e.kind == Element.Kind.ROPE:
			continue
		if e.kind == Element.Kind.MOMENT:
			if e.variant != MomentSim.STORM and e.variant != MomentSim.FESTIVAL and x > e.x0 - wide - 3.0 and x < e.x1 + wide + 3.0:
				return false
			continue
		var before: float = wide + (9.0 if e.is_hazard() else 1.0)
		var after: float = wide + (5.0 if e.is_hazard() else 1.0)
		if x > e.x0 - before and x < e.x1 + after:
			return false
	return true


func _stand(i: int, terrain: Terrain, tilt: float) -> void:
	_nodes[i].position = Vector2(_x[i], terrain.y_at(_x[i]) + 0.05)
	_nodes[i].rotation = atan(terrain.slope_at(_x[i])) * tilt


## How far below the middle the sand is at this place of a group, in its own
## turned and scaled measure. So everyone in it stands on the ground.
func _sand(i: int, terrain: Terrain, x: float) -> float:
	var p: Puppet = _nodes[i]
	var spot: Vector2 = p.position + Vector2(x * p.scale.x, 0.0).rotated(p.rotation)
	return (terrain.y_at(spot.x) + 0.05 - spot.y) / p.scale.y


## Runs along the ground, but never into a gap.
func _run(i: int, terrain: Terrain, by: float) -> bool:
	var to: float = _x[i] + by
	if terrain.ravine_at(to + 1.5) != null or to + 3.0 > float(terrain.generated_to) or terrain.bridge_at(to + 1.5) != null:
		return false
	_x[i] = to
	return true


func _pose(i: int, dt: float, terrain: Terrain, rider: RiderSim, at: Vector2) -> void:
	var p: Puppet = _nodes[i]
	var t: float = _woke[i]
	var c: float = _clock + float(_slots[i]) * 1.7
	# Where her head is, seen from here: they follow her with their eyes.
	var look: Vector2 = at + Vector2(0, -1.4) - Vector2(_x[i], _home[i].y - 0.9)
	match _kind[i]:
		"goats":
			_goats(p, i, terrain, t, c, look)
		"dog":
			_dog(p, i, dt, terrain, rider, t, c, look)
		"cat":
			_stand(i, terrain, 0.3)
			var arch: float = clampf(t * 5.0, 0.0, 1.0) * (1.0 - smoothstep(1.4, 2.0, t)) if t >= 0.0 else 0.0
			p.set_bone(Critters.Beast.BODY, Vector2(0, -0.06 * arch), -0.10 * arch, 1.0 + 0.12 * arch)
			p.set_bone(Critters.Beast.HEAD, Vector2(0.10, -0.44 - 0.12 * arch), clampf(look.angle() if look.x > 0.0 else 0.0, -0.6, 0.3) + 0.06 * sin(c * 0.8))
			p.set_bone(Critters.Beast.TAIL, Vector2(-0.20, -0.06), 0.25 * sin(c * 1.6) + 0.9 * arch, 1.0 + 0.5 * arch)
		"lizard":
			_stand(i, terrain, 1.0)
			var dash: float = 0.0
			if t >= 0.0 and t < 0.9:
				dash = 1.0
				_run(i, terrain, dt * 7.0)
			elif t >= 0.9:
				# Down into the sand, head first.
				p.position.y += minf((t - 0.9) * 0.9, 0.5)
				p.rotation += minf((t - 0.9) * 2.4, 0.9)
			var wag: float = sin(c * (40.0 if dash > 0.0 else 1.5)) * (0.35 if dash > 0.0 else 0.10)
			p.set_bone(Critters.Beast.BODY, Vector2(0, -0.13), wag * 0.25)
			p.set_bone(Critters.Beast.HEAD, Vector2(0.20, -0.14), -0.25 + 0.2 * maxf(sin(c * 2.0), 0.0) * (1.0 - dash))
			p.set_bone(Critters.Beast.TAIL, Vector2(-0.20, -0.12), -wag)
			for k: int in 4:
				p.set_bone(Critters.Beast.LEG_A + k, Vector2(-0.13 + 0.09 * float(k), -0.11), sin(c * 38.0 + float(k) * 1.9) * 0.8 * dash)
		"peacock":
			_stand(i, terrain, 0.3)
			var fan: float = 0.0 if t < 0.0 else smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(4.0, 4.6, t))
			p.set_bone(Critters.Beast.TAIL, Vector2(-0.10, -0.44), -0.55 * (1.0 - fan) + 0.05 * sin(c * 22.0) * fan, 0.30 + 0.78 * fan)
			_beast(p, 0, Vector2(0, -0.46), 0.05 * sin(c), Vector2(0.20, -0.62), 0.08 * sin(c * 1.3) - 0.14 * fan, 0.0, 0.0, 2)
			for k: int in 2:
				p.set_bone(Critters.Beast.LEG_A + k, Vector2(-0.05 + 0.13 * float(k), -0.36), 0.0)
		"heron":
			_stand(i, terrain, 0.2)
			var up: float = maxf(t, 0.0)
			var beat: float = sin(up * 11.0)
			p.position += Vector2(up * 2.4 + up * up * 1.1, -up * 1.1 - up * up * 1.5 - 0.1 * beat * minf(up * 3.0, 1.0))
			var flap: float = minf(up * 6.0, 1.0)
			p.set_bone(Critters.Beast.BODY, Vector2(0, -0.70), -0.15 * flap)
			p.set_bone(Critters.Beast.HEAD, Vector2(0.20, -0.80), 0.12 * sin(c * 0.7) + 0.5 * flap)
			p.set_bone(Critters.Beast.TAIL, Vector2(-0.02, -0.76), (-1.35 * (1.0 - flap)) + 0.95 * beat * flap, 0.62 + 0.55 * flap)
			for k: int in 2:
				p.set_bone(Critters.Beast.LEG_A + k, Vector2(-0.06 + 0.10 * float(k), -0.60), 1.35 * flap)
			p.visible = up < 6.0
		"hens":
			_hens(p, i, dt, terrain, t, c)
		"gerbils":
			_stand(i, terrain, 1.0)
			for k: int in 3:
				# One after the other, and one always looks again.
				var gone: float = smoothstep(0.10 * float(k), 0.10 * float(k) + 0.16, t) if t >= 0.0 else 0.0
				if t > 1.2 + 0.3 * float(k):
					gone = 1.0 - 0.45 * smoothstep(1.2 + 0.3 * float(k), 1.6 + 0.3 * float(k), t)
				var bob: float = 0.05 * maxf(sin(c * 1.7 + float(k) * 2.0), 0.0)
				p.set_bone(k, Vector2(-0.85 + 0.80 * float(k), _sand(i, terrain, -0.85 + 0.80 * float(k)) - 0.10 - bob + 0.62 * gone), 0.10 * sin(c * 0.9 + float(k)), [1.0, 1.15, 0.85][k])
		"beetle":
			_stand(i, terrain, 1.0)
			var push: float = 0.35 if t < 0.0 else 1.6
			_run(i, terrain, -dt * push)
			var roll: float = _x[i] / (0.19 * float(BIG["beetle"]))
			p.set_bone(0, Vector2(-0.20, -0.20), roll)
			p.set_bone(1, Vector2(0.12, -0.17), 0.30 + 0.05 * sin(c * 9.0))
			for k: int in 3:
				p.set_bone(2 + k, Vector2(0.02 + 0.09 * float(k), -0.12), 0.5 * sin(c * 9.0 * (1.0 + push) + float(k) * 2.0))
		"butterflies":
			p.position = _home[i]
			p.rotation = 0.0
			var off: float = maxf(t, 0.0)
			for k: int in 6:
				var turn: float = c * (0.9 + 0.13 * float(k)) + float(k) * 1.05
				var spot: Vector2 = Vector2(cos(turn) * (0.7 + 0.15 * float(k)) - breeze * off * 0.9, -0.9 - 0.35 * sin(turn * 1.7) - 0.12 * float(k))
				spot += Vector2(cos(float(k) * 2.4), -0.9 - 0.2 * float(k)) * off * 1.2
				var beat: float = absf(sin(c * 13.0 + float(k)))
				p.set_bone(k * 2, spot, -0.5 - beat, 0.8)
				p.set_bone(k * 2 + 1, spot, 0.25 + beat * 0.7, 0.8)
		"fireflies":
			p.position = _home[i]
			var off: float = maxf(t, 0.0)
			var spread: float = 1.0 + 1.6 * smoothstep(0.0, 0.8, off)
			for k: int in 14:
				var f: float = float(k)
				var spot: Vector2 = Vector2(sin(c * 0.5 + f * 2.1) * 2.4 + sin(c * 0.23 + f) * 1.1, -1.0 + 0.7 * sin(c * 0.7 + f * 1.3)) * spread
				p.set_bone(k, spot + Vector2(0, -0.4), 0.0, 0.25 + 0.75 * pow(0.5 + 0.5 * sin(c * 1.9 + f * 1.9), 2.0))
		"tumbleweed":
			var roll: float = (1.6 + 5.0 * breeze) * dt
			if t >= 0.0:
				_run(i, terrain, -roll)
			var hop: float = absf(sin(_x[i] * 0.9)) * 0.55 * (0.3 + breeze)
			p.position = Vector2(_x[i], terrain.y_at(_x[i]) + 0.05)
			p.set_bone(0, Vector2(0, -0.42 - hop), _x[i] / 0.42)
		"eagle":
			var turn: float = c * 0.55
			_x[i] = _home[i].x + cos(turn) * 6.0 + maxf(t, 0.0) * 3.0
			p.position = Vector2(_x[i], _home[i].y - 7.2 - sin(turn * 0.7))
			p.scale.x = 1.0 if sin(turn) < 0.0 else -1.0
			var glide: float = 0.12 * sin(c * 1.1)
			p.set_bone(0, Vector2.ZERO, 0.05 * sin(turn))
			p.set_bone(1, Vector2(0.02, -0.02), 0.62 + glide)
			p.set_bone(2, Vector2(0.0, 0.0), -0.38 - glide)
		"children":
			_children(p, i, dt, terrain, rider, t, c)
		"carrier":
			_carrier(p, i, dt, terrain, t, c, look)
		"tea":
			_stand(i, terrain, 0.4)
			var cheer: float = smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(2.2, 2.8, t)) if t >= 0.0 else 0.0
			p.set_bone(Critters.Folk.BODY, Vector2.ZERO, 0.02 * sin(c * 1.2))
			p.set_bone(Critters.Folk.HEAD, Vector2(-0.02, -1.0), clampf(look.angle() if look.x > 0.0 else -0.2, -0.45, 0.2) * cheer + 0.05 * sin(c * 0.7))
			var sip: float = maxf(sin(c * 0.6), 0.0) * (1.0 - cheer)
			p.set_bone(Critters.Folk.ARM_F, Vector2(0.0, -0.84), -1.05 - 0.55 * sip - 1.35 * cheer - 0.10 * sin(c * 9.0) * cheer)
			p.set_bone(7, Vector2.ZERO, 0.0)
		"washing":
			_stand(i, terrain, 0.35)
			var gust: float = 1.4 * exp(-t * 1.3) if t >= 0.0 else 0.0
			for k: int in 6:
				var f: float = float(k)
				var x: float = -2.15 + 0.86 * f
				p.set_bone(1 + k, Vector2(x, -2.40 + 0.17 * (1.0 - x * x / 7.3)), (0.10 + 0.16 * breeze) * sin(c * 2.3 + f * 0.8) + 0.18 * breeze - gust * (0.45 + 0.35 * sin(t * 9.0 - f * 0.9)))


func _beast(p: Puppet, base: int, body: Vector2, tilt: float, head: Vector2, nod: float, phase: float, stride: float, legs: int, k: float = 1.0) -> void:
	p.set_bone(base + Critters.Beast.BODY, body, tilt)
	p.set_bone(base + Critters.Beast.HEAD, head, nod)
	if legs == 4:
		for leg: int in 4:
			var front: bool = leg >= 2
			var x: float = (0.27 if front else -0.29) + (0.05 if leg % 2 == 0 else 0.0)
			p.set_bone(base + Critters.Beast.LEG_A + leg, body + Vector2(x, 0.09).rotated(tilt) * k, stride * sin(phase + float(leg) * PI * (0.5 if stride > 0.5 else 1.0)))


func _goats(p: Puppet, i: int, terrain: Terrain, t: float, c: float, look: Vector2) -> void:
	_stand(i, terrain, 0.0)
	for g: int in 3:
		var k: float = [1.0, 0.92, 0.62][g]
		var late: float = t - 0.13 * float(g)
		var hop: float = 0.0
		var away: float = 0.0
		if late > 0.0:
			# A stiff-legged jump to the side, a second small one, then a stare.
			hop = maxf(sin(minf(late / 0.42, 1.0) * PI), 0.0) * (0.95 + 0.25 * float(g))
			if late > 0.42:
				hop = maxf(sin(clampf((late - 0.42) / 0.26, 0.0, 1.0) * PI), 0.0) * 0.30
			away = 0.55 * smoothstep(0.0, 0.68, late) * (1.0 if g != 1 else -1.0)
		var x: float = -1.05 + 1.15 * float(g) + away
		var y: float = terrain.y_at(_x[i] + x) - terrain.y_at(_x[i])
		var graze: float = smoothstep(-0.2, 0.5, sin(c * 0.55 + float(g) * 2.1)) if t < 0.0 else 0.0
		var body: Vector2 = Vector2(x, y - 0.55 * k - hop)
		var tilt: float = atan(terrain.slope_at(_x[i] + x)) * 0.6 - 0.35 * minf(hop, 1.0) * (1.0 if late < 0.2 else -0.6)
		var nod: float = 1.05 * graze + 0.05 * sin(c * 7.0 + float(g)) * graze
		if t >= 0.0:
			nod = clampf(look.angle(), -0.7, 0.25) if look.x > 0.0 else -0.35
		_beast(p, g * Critters.Beast.SPAN, body, tilt, body + Vector2(0.40, -0.14 + 0.05 * graze) * k, nod, c * 3.0, 0.9 * minf(hop * 1.5, 1.0), 4, k)
		p.set_bone(g * Critters.Beast.SPAN + Critters.Beast.TAIL, body + Vector2(-0.43, -0.10) * k, 0.5 * sin(c * 11.0 + float(g)) * (0.3 + hop))


func _dog(p: Puppet, i: int, dt: float, terrain: Terrain, rider: RiderSim, t: float, c: float, look: Vector2) -> void:
	# Asleep with one ear up, then he races her, gives up, sits and wags.
	var run: float = 0.0
	if t >= 0.0 and t < 3.6:
		run = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(2.9, 3.6, t))
		if not _run(i, terrain, dt * run * clampf(rider.vx * 0.80, 6.0, 15.5)):
			_woke[i] = 3.6
	_stand(i, terrain, 0.9)
	var bound: float = c * 17.0
	var sit: float = 1.0 - run
	var body: Vector2 = Vector2(0, lerpf(-0.44, -0.40, sit) - 0.16 * absf(sin(bound * 0.5)) * run)
	var tilt: float = 0.16 * sin(bound) * run - (0.42 * sit if t > 3.0 else 0.0)
	var nod: float = 0.05 * sin(c * 1.4)
	if t > 3.0:
		nod = clampf(look.angle(), -0.6, 0.3) + 0.3
	_beast(p, 0, body, tilt, body + Vector2(0.34, -0.12).rotated(tilt), nod - 0.12 * run, bound, 0.95 * run, 4)
	if t > 3.0:
		for leg: int in 2:
			p.set_bone(Critters.Beast.LEG_A + leg, body + Vector2(-0.24, 0.12), lerpf(0.0, -1.25, sit))
	p.set_bone(Critters.Beast.TAIL, body + Vector2(-0.36, -0.08).rotated(tilt), (0.6 if t >= 0.0 else 0.08) * sin(c * (15.0 if t >= 0.0 else 2.0)))


func _hens(p: Puppet, i: int, dt: float, terrain: Terrain, t: float, c: float) -> void:
	var hurry: float = 0.0
	if t >= 0.0 and t < 1.6:
		hurry = 1.0
		_run(i, terrain, dt * 3.2)
	_stand(i, terrain, 0.9)
	var peck: float = maxf(sin(c * 1.9), 0.0) * (1.0 - hurry)
	var step: float = c * 21.0
	var up: float = 0.10 * absf(sin(step)) * hurry + (0.5 * sin(minf(t / 0.4, 1.0) * PI) if t >= 0.0 else 0.0)
	p.set_bone(0, Vector2(0.2, -up), 0.10 * sin(step) * hurry)
	p.set_bone(1, Vector2(0.33, -0.32 - up), 1.5 * peck * peck - 0.2 * hurry)
	for k: int in 4:
		var f: float = float(k)
		var hop: float = 0.12 * absf(sin(c * 5.0 + f * 1.7)) * (0.25 + hurry)
		var x: float = -0.45 - 0.33 * f + 0.15 * sin(c * 0.8 + f * 2.0)
		p.set_bone(2 + k, Vector2(x, _sand(i, terrain, x) + 0.04 - hop), 0.35 * maxf(sin(c * 3.0 + f * 1.4), 0.0) * (1.0 - hurry))


func _children(p: Puppet, i: int, dt: float, terrain: Terrain, rider: RiderSim, t: float, c: float) -> void:
	# They wave with both arms and run along for a while.
	var run: float = 0.0
	if t > 0.7 and t < 4.0:
		run = smoothstep(0.7, 1.1, t) * (1.0 - smoothstep(3.4, 4.0, t))
		if not _run(i, terrain, dt * run * clampf(rider.vx * 0.42, 3.0, 7.0)):
			_woke[i] = 4.0
	_stand(i, terrain, 0.0)
	for n: int in 3:
		var k: float = [0.92, 0.80, 0.68][n]
		var base: int = n * Critters.Folk.SPAN
		var x: float = -1.0 + 0.95 * float(n) + (0.25 * sin(c * 0.6 + float(n)) if run == 0.0 else 0.0)
		var y: float = terrain.y_at(_x[i] + x) - terrain.y_at(_x[i])
		var pace: float = c * 13.0 + float(n) * 2.0
		var joy: float = 1.0 if t >= 0.0 else 0.0
		var jump: float = joy * (1.0 - run) * 0.32 * absf(sin(c * 6.0 + float(n) * 1.1)) * (1.0 - smoothstep(5.0, 6.5, t))
		var hip: Vector2 = Vector2(x, y - 0.47 * k - jump - 0.07 * absf(sin(pace)) * run)
		p.set_bone(base + Critters.Folk.BODY, hip, 0.16 * run)
		p.set_bone(base + Critters.Folk.HEAD, hip + Vector2(0.03 + 0.08 * run, -0.52) * k, -0.18 * joy + 0.06 * sin(c * 3.0 + float(n)))
		for side: int in 2:
			p.set_bone(base + Critters.Folk.LEG_B + side, hip + Vector2(-0.09 + 0.17 * float(side), 0.02) * k, 0.85 * sin(pace + PI * float(side)) * run)
			var wave: float = (-2.75 if side == 0 else -2.45) + 0.40 * sin(c * 12.0 + float(n + side))
			var calm: float = 0.15 * sin(c * 1.4 + float(n + side))
			p.set_bone(base + Critters.Folk.ARM_B + side, hip + Vector2(-0.11 + 0.22 * float(side), -0.45) * k, lerpf(calm, wave, joy * (1.0 - smoothstep(5.0, 6.0, t))))


func _carrier(p: Puppet, i: int, dt: float, terrain: Terrain, t: float, c: float, look: Vector2) -> void:
	# She walks on calmly. When someone rushes by, the pots sway, she holds them.
	var walk: float = 1.0 if t < 0.0 or t > 1.9 else 0.0
	if not _run(i, terrain, dt * walk * 0.9):
		walk = 0.0
	_stand(i, terrain, 0.0)
	var pace: float = c * 4.4
	var alarm: float = smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(1.4, 1.9, t)) if t >= 0.0 else 0.0
	var hip: Vector2 = Vector2(0, -0.65 - 0.025 * absf(sin(pace)) * walk)
	p.set_bone(Critters.Folk.BODY, hip, 0.02 * sin(pace))
	var head: Vector2 = hip + Vector2(0.02, -0.72)
	p.set_bone(Critters.Folk.HEAD, head, (clampf(look.angle(), -0.3, 0.2) if look.x > 0.0 else 0.0) * alarm)
	p.set_bone(Critters.Folk.SPAN, head + Vector2(0.0, -0.50), 0.02 * sin(pace) + 0.20 * sin(t * 13.0) * alarm)
	for side: int in 2:
		p.set_bone(Critters.Folk.LEG_B + side, hip + Vector2(-0.12 + 0.22 * float(side), 0.0), 0.45 * sin(pace + PI * float(side)) * walk)
	p.set_bone(Critters.Folk.ARM_B, hip + Vector2(-0.14, -0.62), lerpf(-2.65, -2.85, alarm))
	p.set_bone(Critters.Folk.ARM_F, hip + Vector2(0.14, -0.62), lerpf(0.45 * sin(pace), -2.70 + 0.2 * sin(t * 13.0), alarm))
