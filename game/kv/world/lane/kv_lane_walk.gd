class_name KvLaneWalk
extends RefCounted
## Proves by calculation that a body of a given height can use the lane (K-04, chapter 47): where it can stand, where it
## gets to on foot, whether every move over the roofs can be made and whether a hand reaches a mark. No physics, no nodes.
## Limits from chapter 14: climb over 1.2 m, pull up 2.4 m. From lane.py: jump 2.5 m wide, 1.2 m up, 3 m down.

const CELL := 0.2
const X0 := -6.0
const Z0 := -18.0
const NX := 680
const NZ := 180
const STEP := 0.4                      ## a foot gets up or down this far without hands
const OVER := 1.2
const JUMP := 2.5
const FALL := 3.0
const PLANK := 5.0

var tall := 1.7
var plan: KvLanePlan
var _under: Array[PackedInt32Array] = []       ## for each cell: blocks whose top is below its middle
var _near: Array[PackedInt32Array] = []        ## for each cell: blocks a body standing in its middle would touch
var _stand := {}                       ## cell → PackedFloat32Array of heights where the body can stand
var _on_foot := {}                     ## Vector3i(cell x, cell z, height in cm) → true


static func body(plan_: KvLanePlan, tall_: float) -> KvLaneWalk:
	var w := KvLaneWalk.new()
	w.plan = plan_
	w.tall = tall_
	w._sort()
	return w


## Half of the body's width: shoulders are about a quarter of the height, and people turn a little in narrow places.
func half() -> float:
	return tall * 0.115


## How high a hand reaches, standing flat.
func reach_up() -> float:
	return tall * 1.24


func arm() -> float:
	return tall * 0.44


func _sort() -> void:
	_under.resize(NX * NZ)
	_near.resize(NX * NZ)
	var r := half()
	for i in plan.blocks.size():
		var b := plan.blocks[i]
		for wide: float in [0.0, r]:
			var e := -1e-4 if wide == 0.0 else 1e-4   # the ground counts up to its very edge, a wall only when it's touched
			var x0 := maxi(ceili((b.lo.x - wide - X0) / CELL - 0.5 + e), 0)
			var x1 := mini(floori((b.hi.x + wide - X0) / CELL - 0.5 - e), NX - 1)
			var z0 := maxi(ceili((b.lo.z - wide - Z0) / CELL - 0.5 + e), 0)
			var z1 := mini(floori((b.hi.z + wide - Z0) / CELL - 0.5 - e), NZ - 1)
			for x in range(x0, x1 + 1):
				for z in range(z0, z1 + 1):
					if wide == 0.0:
						_under[x * NZ + z].append(i)
					else:
						_near[x * NZ + z].append(i)


static func cell(x: float, z: float) -> int:
	var cx := floori((x - X0) / CELL)
	var cz := floori((z - Z0) / CELL)
	return cx * NZ + cz if cx >= 0 and cx < NX and cz >= 0 and cz < NZ else -1


static func middle(c: int) -> Vector2:
	return Vector2(X0 + (c / NZ + 0.5) * CELL, Z0 + (c % NZ + 0.5) * CELL)


## The heights at which the body can stand in this cell.
func stands(c: int) -> PackedFloat32Array:
	if _stand.has(c):
		return _stand[c]
	var out := PackedFloat32Array()
	var p := middle(c)
	for i in _under[c]:
		var y := plan.blocks[i].top(p.x, p.y)
		var free := true
		for j in _near[c]:
			var b := plan.blocks[j]
			if b.top(p.x, p.y) > y + STEP and b.bottom(p.x, p.y) < y + tall:
				free = false
				break
		if free and not out.has(y):
			out.append(y)
	_stand[c] = out
	return out


## Can the body stand at (or within half a step of) this point?
func can_stand(at: Vector3, slack := 0.3) -> bool:
	for c in _round(at, slack):
		for y in stands(c):
			if absf(y - at.y) <= STEP:
				return true
	return false


func _round(at: Vector3, slack: float) -> PackedInt32Array:
	var out := PackedInt32Array()
	var n := ceili(slack / CELL)
	for dx in range(-n, n + 1):
		for dz in range(-n, n + 1):
			var c := cell(at.x + dx * CELL, at.z + dz * CELL)
			if c >= 0 and Vector2(dx, dz).length() * CELL <= slack + 0.01:
				out.append(c)
	return out


## Walks from here to everywhere it can get without using its hands. Adds to what was reached before.
func walk_from(at: Vector3) -> int:
	var open: Array[Vector3i] = []
	for c in _round(at, 0.3):
		for y in stands(c):
			if absf(y - at.y) <= STEP:
				_visit(open, c, y)
	var i := 0
	while i < open.size():
		var here := open[i]
		i += 1
		var c := here.x * NZ + here.y
		var y := here.z / 100.0
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var x := here.x + d.x
			var z := here.y + d.y
			if x < 0 or z < 0 or x >= NX or z >= NZ:
				continue
			for up in stands(x * NZ + z):
				if absf(up - y) <= STEP + 0.005:
					_visit(open, x * NZ + z, up)
	return open.size()


func _visit(open: Array[Vector3i], c: int, y: float) -> void:
	var k := Vector3i(c / NZ, c % NZ, roundi(y * 100.0))
	if not _on_foot.has(k):
		_on_foot[k] = true
		open.append(k)


## Has the walk come here?
func been(at: Vector3, slack := 0.3) -> bool:
	for c in _round(at, slack):
		for y in stands(c):
			if absf(y - at.y) <= STEP and _on_foot.has(Vector3i(c / NZ, c % NZ, roundi(y * 100.0))):
				return true
	return false


## Checks one move of the way over the roofs. "" when the body can make it, otherwise the reason.
func move(m: Dictionary) -> String:
	if not can_stand(m.from):
		return "no place to stand before it"
	if not can_stand(m.to, 0.3) and m.how != "ledge":
		return "no place to stand after it"
	var up: float = m.to.y - m.from.y
	match m.how:
		"jump":
			if m.gap > JUMP:
				return "%.1f m wide" % m.gap
			if up > OVER or up < -FALL:
				return "%+.1f m high" % up
		"climb over":
			if m.sill > OVER:
				return "the sill is %.1f m high" % m.sill
			if m.gap > arm():
				return "%.1f m to the side" % m.gap
		"ledge":
			if m.wide < 0.25:
				return "%.2f m wide" % m.wide
		"plank":
			if m.gap > PLANK or absf(up) > 0.6:
				return "%.1f m wide, %+.1f m" % [m.gap, up]
		"pipe", "ladder":
			var a: Vector3 = m.hold.a
			var b: Vector3 = m.hold.b
			var low: Vector3 = m.from if up > 0 else m.to
			var high: Vector3 = m.to if up > 0 else m.from
			if a.y - low.y > reach_up():
				return "the hold starts %.1f m up" % (a.y - low.y)
			if Vector2(a.x - low.x, a.z - low.z).length() > arm():
				return "the hold is %.1f m away below" % Vector2(a.x - low.x, a.z - low.z).length()
			if high.y - b.y > OVER:
				return "the hold ends %.1f m too low" % (high.y - b.y)
			if Vector2(b.x - high.x, b.z - high.z).length() > arm() + half():
				return "the hold is %.1f m away above" % Vector2(b.x - high.x, b.z - high.z).length()
		"walk":
			return "" if been(m.to) else "no way there on foot"
	return ""


## Can a hand reach this point from a place the body has been to?
func touches(at: Vector3, far := 0.0) -> bool:
	var r := (far if far > 0.0 else arm()) + half()
	for c in _round(at, r):
		for y in stands(c):
			if at.y >= y - 0.35 and at.y <= y + reach_up() and _on_foot.has(Vector3i(c / NZ, c % NZ, roundi(y * 100.0))):
				return true
	return false


func reached() -> int:
	return _on_foot.size()
