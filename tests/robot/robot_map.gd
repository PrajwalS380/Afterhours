class_name RobotMap
extends RefCounted
## Where one could walk, measured with rays in the real world of blocks, not taken from any plan (AD-1). So a place that
## the plan promises and nobody can reach is found too.
##   var m := RobotMap.new(); m.measure(body, [start], area)
##   m.way(from, to)               # points of the feet, or empty
##   m.doorways(), m.stairs(), m.rooms()

const STEP := 0.25                       ## m between two places
const FLOOR := 0.5                       ## m: what lies further apart than this is another floor
const RISE := 0.30                       ## m one place may be higher than the one beside it
const DROP := 0.90                       ## m one steps down without jumping (KvWays.KEEP)
const EVEN := 0.13                       ## m: a higher edge than this stops a walking body; a ramp has none
const WIDE := 0.40                       ## m: over so narrow a gap the body goes on
const TALL := 1.72
const EDGE := 0.15                       ## how much longer a place counts for each side where one can't step: people walk in the middle of a stair, not on its rim

var body: PlayerBody
var net := AStar3D.new()
var ids := {}                            ## Vector3i → number in the net
var roof := {}                           ## number → m to what is overhead (INF: the sky)
var low := {}                            ## m², x and z → the lowest floor there
var area := AABB()
var _space: PhysicsDirectSpaceState3D
var _q := PhysicsRayQueryParameters3D.new()
var _fit := PhysicsShapeQueryParameters3D.new()


func key(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / STEP), roundi(p.y / FLOOR), roundi(p.z / STEP))


func measure(b: PlayerBody, starts: Array, where: AABB, most := 400000) -> void:
	body = b
	area = where
	_space = b.get_world_3d().direct_space_state
	_q.collision_mask = 1
	_q.exclude = [b.get_rid()]
	var c := CapsuleShape3D.new()
	c.radius = b.radius() - 0.02
	c.height = TALL
	_fit.shape = c
	_fit.collision_mask = 1
	_fit.exclude = [b.get_rid()]
	var line := PackedInt64Array()
	for s: Vector3 in starts:
		var y := _under(s + Vector3.UP * 0.6, 2.0)
		if y == -INF:
			continue
		var i := _add(Vector3(roundf(s.x / STEP) * STEP, y, roundf(s.z / STEP) * STEP))
		if i >= 0:
			line.append(i)
	var k := 0
	while k < line.size() and line.size() < most:
		var i := line[k]
		k += 1
		var p := net.get_point_position(i)
		var open := {}
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			if d.x != 0.0 and d.y != 0.0 and not (open.has(Vector2(d.x, 0)) and open.has(Vector2(0, d.y))):
				continue
			var q := p + Vector3(d.x, 0, d.y) * STEP
			if not area.has_point(q):
				continue
			var y := _under(Vector3(q.x, p.y + RISE + 0.05, q.z), RISE + 0.05 + DROP)
			if y != -INF and y < p.y - 0.12:
				y = _over(Vector3(q.x, p.y, q.z), y)
			if y == -INF or y > p.y + RISE or not _even(p, Vector3(q.x, y, q.z)):
				continue
			q.y = y
			var had := net.get_point_count()
			var j := _add(q)
			if j < 0:
				continue
			open[d] = true
			if net.get_point_count() > had:
				line.append(j)
			net.connect_points(i, j, false)            # the way back is asked when its turn comes: one may step down and not up again
		net.set_point_weight_scale(i, 1.0 + EDGE * (8 - open.size()))


func _add(p: Vector3) -> int:
	var k := key(p)
	if ids.has(k):
		return ids[k]
	_fit.transform.origin = p + Vector3(0, 0.13 + TALL * 0.5, 0)
	if not _space.intersect_shape(_fit, 1).is_empty():
		ids[k] = -1
		return -1
	var i := net.get_point_count()
	net.add_point(i, p)
	ids[k] = i
	var c := Vector2i(roundi(p.x), roundi(p.z))
	low[c] = minf(low.get(c, INF), p.y)
	_q.from = p + Vector3(0, 1.0, 0)
	_q.to = p + Vector3(0, 12.0, 0)
	var h := _space.intersect_ray(_q)
	roof[i] = INF if h.is_empty() else (h.position as Vector3).y - p.y
	return i


func _under(p: Vector3, deep: float) -> float:
	_q.from = p
	_q.to = p - Vector3(0, deep, 0)
	var h := _space.intersect_ray(_q)
	return -INF if h.is_empty() or (h.normal as Vector3).y < 0.7 else (h.position as Vector3).y


## A body doesn't fall into a gutter that is narrower than itself: it lies on both edges. → the height there, or `y`.
func _over(p: Vector3, y: float) -> float:
	for d: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
		for a: float in [0.2, 0.1, 0.3]:
			var one := _under(p - d * a + Vector3.UP * 0.2, 0.34)
			if one == -INF:
				continue
			var two := _under(p + d * (WIDE - a) + Vector3.UP * 0.2, 0.34)
			if two != -INF:
				return maxf(y, minf(one, two) - 0.02)
	return y


## Between two places the ground may rise, but not in one edge.
func _even(p: Vector3, q: Vector3) -> bool:
	if q.y - p.y <= EVEN:
		return true
	var last := p.y
	for k: float in [0.2, 0.4, 0.6, 0.8, 1.0]:
		var at := p.lerp(q, k)
		var y := _under(Vector3(at.x, q.y + 0.25, at.z), 0.9)
		if y == -INF or y - last > EVEN:
			return false
		last = y
	return true


## The lowest floor within a step of here. INF: nobody has looked there.
func lowest(p: Vector3) -> float:
	var out := INF
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			out = minf(out, low.get(Vector2i(roundi(p.x) + x, roundi(p.z) + z), INF))
	return out


## The place nearest to this one on the same floor. -1: none within `far` m.
func near(p: Vector3, far := 1.5) -> int:
	var best := -1
	var least := far
	var c := key(p)
	var n := ceili(far / STEP)
	for x in range(-n, n + 1):
		for z in range(-n, n + 1):
			for y in range(-2, 3):
				var i: int = ids.get(c + Vector3i(x, y, z), -1)
				if i >= 0 and not net.is_point_disabled(i):
					var q := net.get_point_position(i)
					var d := Vector2(q.x - p.x, q.z - p.z).length() + 2.0 * absf(q.y - p.y)
					if d < least:
						least = d
						best = i
	return best


## The way on foot: only the points where one turns. Empty: one cannot get there.
func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var a := near(from)
	var b := near(to)
	if a < 0 or b < 0:
		return PackedVector3Array()
	return straighten(net.get_point_path(a, b))


## It didn't get on here though the net says so: for the rest of this way these places don't count.
func shut(at: Vector3, far := 0.45) -> Array:
	var out := []
	for i in net.get_point_ids():
		if not net.is_point_disabled(i):
			var q := net.get_point_position(i)
			if Vector2(q.x - at.x, q.z - at.z).length() < far and absf(q.y - at.y) < 0.8:
				net.set_point_disabled(i)
				out.append(i)
	return out


func open(some: Array) -> void:
	for i: int in some:
		net.set_point_disabled(i, false)


func straighten(raw: PackedVector3Array) -> PackedVector3Array:
	if raw.size() < 3:
		return raw
	var out := PackedVector3Array()
	var i := 0
	while i < raw.size() - 1:
		var j := mini(i + 20, raw.size() - 1)
		while j > i + 1 and not _free(raw[i], raw[j]):
			j -= 1
		out.append(raw[j])
		i = j
	return out


## Can one go straight, with a hand's breadth on both sides?
func _free(a: Vector3, b: Vector3) -> bool:
	var n := ceili(Vector2(b.x - a.x, b.z - a.z).length() / (STEP * 0.5))
	var side := (b - a).cross(Vector3.UP).normalized() * 0.12
	var y := a.y
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var here := _at(p, y)
		if here < 0 or _at(p + side, y) < 0 or _at(p - side, y) < 0:
			return false
		var q := net.get_point_position(here)
		if absf(q.y - y) > RISE:
			return false
		for m: Vector3 in [side * 2.0, side * -2.0]:      # nobody walks with one foot on the flight beside it
			var beside := _at(p + m, y)
			if beside >= 0 and absf(net.get_point_position(beside).y - q.y) > 0.2:
				return false
		y = q.y
	return absf(y - b.y) < 0.2               # and it isn't the flight above or below


func _at(p: Vector3, y: float) -> int:
	var c := key(Vector3(p.x, y, p.z))
	for k: int in [0, 1, -1]:
		var i: int = ids.get(c + Vector3i(0, k, 0), -1)
		if i >= 0 and not net.is_point_disabled(i) and absf(net.get_point_position(i).y - y) <= RISE + 0.1:
			return i
	return -1


func all() -> Array:
	return range(net.get_point_count())


func _hit(from: Vector3, along: Vector3) -> float:
	_q.from = from
	_q.to = from + along
	var h := _space.intersect_ray(_q)
	return INF if h.is_empty() else from.distance_to(h.position)


## Every doorway one can go through: [the place in it, the way through]. A lintel overhead that is no deeper than a wall,
## and a jamb on both sides.
func doorways() -> Array:
	var out := []
	for i: int in all():
		if roof[i] < 1.85 or roof[i] > 2.9:
			continue
		var p := net.get_point_position(i)
		for w: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1)]:
			var side := w.cross(Vector3.UP)
			var a := _hit(p + Vector3(0, 1.1, 0), side * 1.5)
			var b := _hit(p + Vector3(0, 1.1, 0), -side * 1.5)
			if a + b > 1.9 or absf(a - b) > 0.36:
				continue
			var higher := 0                                # before and behind it is more air overhead
			var wider := 0
			for s: float in [-0.7, 0.7]:
				var j := _at(p + w * s, p.y)
				if j >= 0:
					higher += int(roof[j] > roof[i] + 0.12)
					wider += int(_hit(p + w * s + Vector3(0, 1.1, 0), side * 1.5) + _hit(p + w * s + Vector3(0, 1.1, 0), -side * 1.5) > a + b + 0.15)
			if higher == 2 and wider >= 1 and not out.any(func(q: Array) -> bool: return (q[0] as Vector3).distance_to(p) < 0.9):
				out.append([p, w])
	return out


## Every stair or ramp one can walk: [its foot, its head].
func stairs() -> Array:
	var lean := {}
	for i: int in all():
		var p := net.get_point_position(i)
		for j in net.get_point_connections(i):
			var q := net.get_point_position(j)
			if net.are_points_connected(j, i, false) and absf(q.y - p.y) > 0.10 and absf(q.y - p.y) < RISE + 0.01:
				lean[i] = true
				lean[j] = true
	var out := []
	while not lean.is_empty():
		var first: int = lean.keys()[0]
		lean.erase(first)
		var line := [first]
		var low := first
		var high := first
		while not line.is_empty():
			var i: int = line.pop_back()
			low = i if net.get_point_position(i).y < net.get_point_position(low).y else low
			high = i if net.get_point_position(i).y > net.get_point_position(high).y else high
			for j in net.get_point_connections(i):
				if lean.erase(j):
					line.append(j)
		if net.get_point_position(high).y - net.get_point_position(low).y > 1.0:
			out.append([net.get_point_position(low), net.get_point_position(high)])
	return out


## Places below a roof, never closer together than `apart`: whoever has stood on all of them has seen every room.
func rooms(apart := 2.6) -> Array:
	var out := []
	var met := {}
	for i: int in all():
		if roof[i] > 5.5:
			continue
		var p := net.get_point_position(i)
		var c := Vector3i((p / Vector3(apart, 2.0, apart)).floor())
		var free := true
		for x in [-1, 0, 1]:
			for y in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					for q: Vector3 in met.get(c + Vector3i(x, y, z), []):
						free = free and q.distance_to(p) >= apart
		if free and _middle(p):
			met.get_or_add(c, []).append(p)
			out.append(p)
	return out


func _middle(p: Vector3) -> bool:
	for w: Vector3 in [Vector3(0.3, 0, 0), Vector3(-0.3, 0, 0), Vector3(0, 0, 0.3), Vector3(0, 0, -0.3)]:
		if _at(p + w, p.y) < 0:
			return false
	return true
