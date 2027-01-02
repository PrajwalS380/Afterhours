class_name KvHiding
extends RefCounted
## Where somebody who fights with a gun gets behind something (O-4, D-1937): low things that hide a crouched person, and over
## which one shoots standing; and edges of walls, from which one steps out to shoot and back again.
## Made once a night from the plan; the eyes of the real world have the last word.

const LOW := 0.75                        ## m a thing must be high, and
const HIGH := 1.42                       ## not higher, or nobody shoots over it
const OFF := 0.48                        ## m from it to the middle of who hides
const CELL := 8.0
const SHOULDERS := 0.24                  ## m from the middle to each
const TRIES := 14                        ## of the nearest places the eyes look at

const BACK := 0.38                       ## m behind the edge of a wall, and
const OUT := 0.42                        ## beside it, to shoot

var _by_cell := {}                       ## Vector2i → [[Rect2, y]]
var _edges := {}                         ## Vector2i → [[at, out, y]]: a corner of something high, and one of the two ways out


var moving := Callable()                 ## → [[Rect2, y]] of low things on ground that moves (the rock of level 25)


func _init(plan: KvLanePlan) -> void:
	for b: KvLanePlan.Block in plan.blocks:
		var r := Rect2(b.lo.x, b.lo.z, b.hi.x - b.lo.x, b.hi.z - b.lo.z)
		if b.lo.y - plan.level(r.get_center().x, r.get_center().y) < 0.35 or r.size.x > 3.0 or r.size.y > 3.0:
			_edges_of(plan, b, r)
		if r.size.x > 12.0 or r.size.y > 12.0 or maxf(r.size.x, r.size.y) < 0.7:
			continue
		var y := plan.level(r.get_center().x, r.get_center().y)
		var high := b.hi.y - y
		if high < LOW or high > HIGH or b.lo.y - y > 0.35:
			continue
		var key := Vector2i((r.get_center() / CELL).floor())
		if not _by_cell.has(key):
			_by_cell[key] = []
		_by_cell[key].append([r, y])


## What is no block of the plan (the island's stones, salt, boats, logs): [[Rect2 as big as it is at a crouched head, y of its ground, height]].
## It goes into the same cells, so asking costs as little as before.
func also(list: Array) -> void:
	for t: Array in list:
		var r: Rect2 = t[0]
		if t[2] >= LOW and t[2] <= HIGH:
			var key := Vector2i((r.get_center() / CELL).floor())
			if not _by_cell.has(key):
				_by_cell[key] = []
			_by_cell[key].append([r, t[1]])
		elif t[2] >= 1.7:
			for x: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					_edge(r.get_center() + r.size * 0.5 * Vector2(x, z), x, z, t[1])


func _edge(c: Vector2, x: float, z: float, y: float) -> void:
	var key := Vector2i((c / CELL).floor())
	if not _edges.has(key):
		_edges[key] = []
	_edges[key].append([c, Vector2(x, 0), Vector2(0, z), y])
	_edges[key].append([c, Vector2(0, z), Vector2(x, 0), y])


func _edges_of(plan: KvLanePlan, b: KvLanePlan.Block, r: Rect2) -> void:
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var c := r.get_center() + r.size * 0.5 * Vector2(x, z)
			var y := plan.level(c.x + x * 0.4, c.y + z * 0.4)
			if b.lo.y - y > 0.35 or b.hi.y - y < 1.7:
				continue
			_edge(c, x, z, y)


## The best place to hide from a head at `eye`, not more than `most` m from `me`: [where, from where to shoot, by way of]. []: none.
func near(space: PhysicsDirectSpaceState3D, me: Vector3, eye: Vector3, most: float) -> Array:
	var list := []
	var mid := Vector2i((Vector2(me.x, me.z) / CELL).floor())
	var reach := ceili((most + 2.0) / CELL)
	for cx in range(mid.x - reach, mid.x + reach + 1):
		for cz in range(mid.y - reach, mid.y + reach + 1):
			for t: Array in _by_cell.get(Vector2i(cx, cz), []):
				_beside(list, t, me, eye, most)
			for e: Array in _edges.get(Vector2i(cx, cz), []):
				if absf(e[3] - me.y) > 0.8:
					continue
				var out: Vector2 = e[1]                      # out of the wall's shadow
				var off: Vector2 = e[2]                      # away from its face: the wall is between them and the gun
				var p: Vector2 = e[0] - out * BACK + off * OFF
				if off.dot((Vector2(eye.x, eye.z) - p).normalized()) > -0.25:
					continue
				var at := Vector3(p.x, e[3], p.y)
				var far := at.distance_to(me)
				if far < most:
					list.append([far + 0.7 + maxf(me.distance_to(eye) - at.distance_to(eye), 0.0) * 0.8, at, at + Vector3(out.x, 0, out.y) * (BACK + OUT)])
	if moving.is_valid():
		for t: Array in moving.call():
			_beside(list, t, me, eye, most)
	list.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for o: Array in list.slice(0, TRIES):
		var tall: bool = o.size() > 2
		var peek: Vector3 = o[-1]
		if not hides(space, o[1], eye, tall) or not _over(space, peek, eye) or tall and not _free(space, o[1], peek):
			continue
		if _free(space, me, o[1]):
			return [o[1], peek, me]
		for via: Vector3 in [Vector3(o[1].x, o[1].y, me.z), Vector3(me.x, me.y, o[1].z)]:      # round the corner of the thing
			if _free(space, me, via) and _free(space, via, o[1]):
				return [o[1], peek, via]
	return []


## Behind a low thing, seen from the gun: where the line through its middle comes out of it, and, on a long one, the place nearest to
## me too. Both shoulders have to lie in its shadow (D-2030; four fixed places beside it often weren't behind it at all).
func _beside(list: Array, t: Array, me: Vector3, eye: Vector3, most: float) -> void:
	if absf(t[1] - me.y) > 0.8:
		return
	var r: Rect2 = t[0]
	var from := Vector2(eye.x, eye.z)
	var round_ := r.grow(OFF)
	if round_.has_point(from):
		return
	var c := r.get_center()
	var through := [c]
	if maxf(r.size.x, r.size.y) > 1.6:
		var m := Vector2(me.x, me.z)
		var thin := r.grow_individual(-minf(0.45, r.size.x * 0.5), -minf(0.45, r.size.y * 0.5), -minf(0.45, r.size.x * 0.5), -minf(0.45, r.size.y * 0.5))
		through.append(m.clamp(thin.position, thin.end))
	for q: Vector2 in through:
		var way := (q - from).normalized()
		var p := q + way * _out_of(round_, q, way)
		var side := way.orthogonal() * SHOULDERS
		if not (_crosses(r, from, p + side) and _crosses(r, from, p - side)):
			continue
		var at := Vector3(p.x, t[1], p.y)
		var far := at.distance_to(me)
		if far < most:
			list.append([far + maxf(me.distance_to(eye) - at.distance_to(eye), 0.0) * 0.8, at])      # rather not towards the gun


## m from a place inside to the edge, that way.
static func _out_of(r: Rect2, q: Vector2, way: Vector2) -> float:
	var x := INF if absf(way.x) < 0.001 else ((r.end.x if way.x > 0.0 else r.position.x) - q.x) / way.x
	var z := INF if absf(way.y) < 0.001 else ((r.end.y if way.y > 0.0 else r.position.y) - q.y) / way.y
	return minf(x, z)


static func _crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var lo := 0.0
	var hi := 1.0
	for k in 2:
		if absf(d[k]) < 0.0001:
			if a[k] < r.position[k] or a[k] > r.end[k]:
				return false
			continue
		var one := (r.position[k] - a[k]) / d[k]
		var two := (r.end[k] - a[k]) / d[k]
		lo = maxf(lo, minf(one, two))
		hi = minf(hi, maxf(one, two))
	return lo <= hi


## Is somebody who crouches (or stands) at `at` out of sight from there, with both shoulders?
static func hides(space: PhysicsDirectSpaceState3D, at: Vector3, eye: Vector3, stands := false) -> bool:
	var side := (at - eye).cross(Vector3.UP).normalized() * 0.2
	for s: float in [-1.0, 0.0, 1.0]:
		var p := at + Vector3.UP * (1.45 if stands else 0.65) + side * s
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, p, 1)).is_empty():
			return false
	return true


static func _over(space: PhysicsDirectSpaceState3D, at: Vector3, eye: Vector3) -> bool:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.5, eye, 1)).is_empty()


## A straight way there, with a floor.
static func _free(space: PhysicsDirectSpaceState3D, me: Vector3, at: Vector3) -> bool:
	var way := at - me
	if way.length() < 0.3:
		return true
	var wide := way.cross(Vector3.UP).normalized() * 0.30
	for h: float in [0.4, 1.2]:
		for s: float in [-1.0, 1.0]:
			var ray := PhysicsRayQueryParameters3D.create(me + Vector3.UP * h + wide * s, at + Vector3.UP * h + wide * s, 1)
			ray.hit_from_inside = true
			if not space.intersect_ray(ray).is_empty():
				return false
	for k in 4:
		var q := me.lerp(at, (k + 1) / 4.0) + Vector3.UP * 0.6
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(q, q + Vector3.DOWN * 1.2, 1)).is_empty():
			return false
	return true
