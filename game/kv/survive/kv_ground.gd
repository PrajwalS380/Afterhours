class_name KvGround
extends RefCounted
## What a night is played on (S-14): the lane alone (levels 1 to 5), or the lane with the port quarter (6 to 25). It knows
## the shelters, where people wake, where coats hang, and how to walk from one place to another.
##   var g := KvGround.at_level(6)
##   g.way(from, to)                 # points (x, −z), as everywhere in the survival game

const QUARTER_FROM := 6
## The last shelter from level 6 on (chapter 63)
const LAST := ["boat", "ferry", "ship", "boat", "ship", "ferry", "boat", "ship", "ferry", "boat", "ship", "ferry", "boat", "ship", "ferry", "boat", "ship", "ferry", "boat", "rock"]
const LANE_WAKES := [Vector2(4, 0.8), Vector2(14, -0.8), Vector2(22, 0.7), Vector2(27, -0.8), Vector2(34.6, 0.8), Vector2(41, -0.7), Vector2(46, 3.0), Vector2(50, 0.8), Vector2(74, -0.8), Vector2(81, 0.8), Vector2(92, -0.8), Vector2(99, 0.7)]
const FRONT := 1.3                       ## m from the middle to the house fronts
const LEFT := 0.5                        ## m beside the middle: everyone keeps left

static var GATES: Array = KvLanePeople.GATES + [[78, 96, -1, 87.0], [0, 9, -1, 6.6], [59, 78, -1, 66.8], [89, 90, 1, 96.3]]
static var _kept := {}

var quarter := false
var last := "boat"                      ## tonight's last shelter
var places: Array = []                   ## as KvShelters.PLACES
var wakes: Array = []
var _rock: Array[int] = []               ## the way up at level 25, from the quay to the top
var coats: Array = []                    ## more than KvClothes.HANGS
var streets: Array = []                  ## [a, b, half]
var wide: KvLandWays                     ## the open land of the big island (chapter 70), or none
var _net := AStar2D.new()
var _half := {}                          ## point of the net → how wide the way is there. 0: a door, go through its middle
var _doors := {}                         ## id of a house → points of the net inside its doors


static func at_level(level: int) -> KvGround:
	return of(level >= QUARTER_FROM, LAST[(level - QUARTER_FROM) % LAST.size()] if level >= QUARTER_FROM else "boat", KvShipPlan.tonight(level) if level >= QUARTER_FROM else "lies")


static func of_plan(plan: KvLanePlan) -> KvGround:
	return of(plan.quarter, plan.last, plan.ship)


static func of(quarter_: bool, last_ := "boat", ship_ := "lies") -> KvGround:
	var wide_ := quarter_ and KvGroundPlan.wanted
	var key := [quarter_, last_, ship_ == "lies", wide_]
	if not _kept.has(key):
		var g := KvGround.new()
		g.wide = KvLandWays.the() if wide_ else null
		if wide_:
			KvTowns.weave_soon()
			KvTownFloors.weave_soon()
		g._make(quarter_, last_, ship_ == "lies")
		_kept[key] = g
	return _kept[key]


func _make(quarter_: bool, last_: String, ship := true) -> void:
	quarter = quarter_
	last = last_
	places = KvShelters.PLACES.duplicate()
	wakes = LANE_WAKES.duplicate()
	if not quarter:
		return
	var shut_: String = KvPortHall.SITES[last].house if KvPortHall.SITES.has(last) else ""      # nobody is in there before the storm
	var open := func(id: String) -> bool: return id != shut_ and (ship or id != "ship")          # before level 8 the ship is no shelter (K-39)
	places.append_array(KvQuarterPlan.shelters().filter(func(p: Array) -> bool: return open.call(p[0])))
	var d := KvQuarterPlan.data()
	var more: Array = d.wakes.map(func(p: Array) -> Vector2: return Vector2(p[0], -p[1]))
	for i in LANE_WAKES.size():                   # one of the lane after five of the quarter: whoever is first is spread too
		more.insert(mini(i * 6, more.size()), wakes[i])
	wakes = more
	coats = d.coats.filter(func(c: Array) -> bool: return KvQuarterPlan.inside(c[1], c[2]).get("id", "") == "" or open.call(KvQuarterPlan.inside(c[1], c[2]).id)).map(func(c: Array) -> Array: return [c[0], float(c[1]), -float(c[2]), 1.5])
	if wide:                                      # every other one wakes out on the land
		var land := KvLandFinds.the()
		for i in land.wakes.size():
			wakes.insert(mini(i * 2 + 1, wakes.size()), land.wakes[i])
		coats.append_array(land.coats)
		places.append_array(KvTowns.shelters())
	for s: Dictionary in d.streets:
		streets.append([Vector2(s.a[0], -s.a[1]), Vector2(s.b[0], -s.b[1]), float(s.half)])
	_weave(shut_)


## Every crossing and every door becomes a point.
func _weave(shut_: String) -> void:
	var on := []
	for s: Array in streets:
		on.append([s[0], s[1]])
	for i in streets.size():
		for j in range(i + 1, streets.size()):
			var x: Variant = _meet(streets[i], streets[j])
			if x != null:
				on[i].append(x)
				on[j].append(x)
	for h: Dictionary in KvQuarterPlan.insides():
		_doors[h.id] = []
		for q: Array in h.doors:
			var a := KvQuarterPlan.door(h, q, -0.7)
			var b := KvQuarterPlan.door(h, q, 0.9)
			var within := _point(Vector2(a.x, -a.y), 0.0)
			var before := _point(Vector2(b.x, -b.y), 0.0)
			_net.connect_points(within, before)
			_doors[h.id].append(within)
			var n := nearest(Vector2(b.x, -b.y))
			on[n[0]].append(n[1])
			_net.connect_points(before, _point(n[1], streets[n[0]][2]))
		for i: int in _doors[h.id]:
			for j: int in _doors[h.id]:
				if i < j and h.id != shut_:
					_net.connect_points(i, j)
	for i in streets.size():
		var a: Vector2 = streets[i][0]
		on[i].sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.distance_squared_to(a) < q.distance_squared_to(a))
		for k in range(1, on[i].size()):
			var p := _point(on[i][k - 1], streets[i][2])
			var q := _point(on[i][k], streets[i][2])
			if p != q:
				_net.connect_points(p, q)
	if last == "rock":                           # level 25: up over the broken quay, and round and round
		var up := KvRockPlan.way()
		var quay := nearest(up[0])
		var beside := _around(quay[0], quay[1])
		var before := _point(quay[1], 1.0)
		for q: int in beside:
			_net.connect_points(before, q)
		for p in up:
			var i := _point(p, 0.0)
			_rock.append(i)
			_net.connect_points(before, i)
			before = i


func _point(p: Vector2, half: float) -> int:
	for i: int in _half:
		if _net.get_point_position(i).distance_squared_to(p) < 0.01:
			_half[i] = minf(_half[i], half)
			return i
	var n := _half.size()
	_net.add_point(n, p)
	_half[n] = half
	return n


## Where two streets cross, or null. They run along x or along z.
static func _meet(s: Array, t: Array) -> Variant:
	var flat := absf(s[0].y - s[1].y) < 0.01
	if flat == (absf(t[0].y - t[1].y) < 0.01):
		return null
	var h := s if flat else t
	var v := t if flat else s
	var p := Vector2(v[0].x, h[0].y)
	var in_h: bool = p.x >= minf(h[0].x, h[1].x) - 0.1 and p.x <= maxf(h[0].x, h[1].x) + 0.1
	var in_v: bool = p.y >= minf(v[0].y, v[1].y) - 0.1 and p.y <= maxf(v[0].y, v[1].y) + 0.1
	return p if in_h and in_v else null


## [number of the nearest street, the point on it]
func nearest(p: Vector2) -> Array:
	var best := [0, Vector2.ZERO]
	var least := INF
	for i in streets.size():
		var on := Geometry2D.get_closest_point_to_segment(p, streets[i][0], streets[i][1])
		var d := on.distance_to(p) - float(streets[i][2]) * 0.5
		if d < least:
			least = d
			best = [i, on]
	return best


## The way from one place to another, both ends included.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	if wide:
		var over := _over_land(from, to)
		if not over.is_empty():
			return over
	var before := _before_hall(from)
	if before != from and not (to.x > 78.0 and to.x < 96.0 and to.y < -3.8 and to.y > -15.6):
		var on := way(before, to)
		on.insert(0, from)
		return on
	if not quarter or _in_lane(from) and _in_lane(to):
		return _round_things(from, to)
	var a := _onto(from)
	var b := _onto(to)
	if a.key == b.key and a.key != "":
		return PackedVector2Array([from, to])
	var start := 1000
	var end := 1001
	_net.add_point(start, a.p)
	_net.add_point(end, b.p)
	for i: int in a.next:
		_net.connect_points(start, i)
	for i: int in b.next:
		_net.connect_points(end, i)
	if a.street >= 0 and a.street == b.street:
		_net.connect_points(start, end)
	var ids := _net.get_id_path(start, end)
	var raw := PackedVector2Array(a.first)
	var wide := PackedFloat32Array()
	for q: Vector2 in a.first:
		wide.append(0.0)
	for i in ids:
		raw.append(_net.get_point_position(i))
		wide.append(float(_half.get(i, a.half if i == start else b.half)))
	_net.remove_point(start)
	_net.remove_point(end)
	b.first.reverse()
	for q: Vector2 in b.first:
		raw.append(q)
		wide.append(0.0)
	if ids.is_empty():
		return PackedVector2Array([from, to])
	return _beside(raw, wide)


# A long way is made of legs: out of a street with houses, over the land, into the next street. One leg costs up to 5 ms, a whole
# way three times that, and sometimes a dozen people look for one in the same tick. Whoever asks with a book to keep legs in gets
# its way in parts, and always the same way as when it is looked for at once. A tick has METRES for everybody together: counted,
# not timed, so that a night with the same seed stays the same night.
const METRES := 50.0
const COSTS := {"land": 0.1, "rooms": 2.0}        ## a metre of these; one of a street with houses is 1
static var _tick := -1
static var _left := METRES
var _book: Variant = null
var _late := false


## Runs `search`, which calls way() as often as it likes. False: throw away what it found, and ask again in the next tick with the
## same book and from the same place.
func in_parts(book: Dictionary, search: Callable) -> bool:
	_book = book
	_late = false
	search.call()
	_book = null
	return not _late


func _leg(of: Variant, from: Vector2, to: Vector2) -> PackedVector2Array:
	if _book == null:
		return _search(of, from, to)
	var key := [of.id if of is Dictionary else of, from, to]
	if _book.has(key):
		return _book[key].duplicate()        # whoever gets it adds the next leg to it
	if _tick != Engine.get_physics_frames():
		_tick = Engine.get_physics_frames()
		_left = METRES
	var far: float = from.distance_to(to) * (1.0 if of is Dictionary else COSTS[of])
	if _late or far > _left and _left < METRES:      # the first of a tick may be as long as it likes
		_late = true
		return PackedVector2Array()
	_left -= far
	_book[key] = _search(of, from, to)
	return _book[key].duplicate()


func _search(of: Variant, from: Vector2, to: Vector2) -> PackedVector2Array:
	if of is Dictionary:
		return KvTowns.way(of, from, to)
	return wide.way(from, to) if of == "land" else KvRooms.way(from, to)


## When one end or both lie on open land. Empty: neither.
func _over_land(from: Vector2, to: Vector2) -> PackedVector2Array:
	var steps: Array = KvLandWays.JOINS[0]
	if from.x > steps[0].x + 0.5 and from.x < steps[1].x and absf(from.y) < 1.8 and not KvLandWays.on_land(from):      # on the long steps already
		var up := KvLandWays.on_land(to)
		var on := way(steps[1] if up else steps[0], to)
		on.insert(0, from)
		return on
	var from_ := KvTowns.of(from.x, -from.y)           # through a street's own ground, and the land between
	var to_ := KvTowns.of(to.x, -to.y)
	if not from_.is_empty() or not to_.is_empty():
		if from_ == to_:
			return _leg(from_, from, to)
		var out_at := from if from_.is_empty() else KvTowns.gate(from_, from, to)
		var in_at := to if to_.is_empty() else KvTowns.gate(to_, to, from)
		if out_at == Vector2.INF or in_at == Vector2.INF:
			return PackedVector2Array([from, to])
		var on := PackedVector2Array() if from_.is_empty() else _leg(from_, from, out_at)
		on.append_array(way(out_at, in_at))
		if not to_.is_empty():
			on.append_array(_leg(to_, in_at, to))
		return on
	var a := KvLandWays.on_land(from)
	var b := KvLandWays.on_land(to)
	if not a and not b:
		return PackedVector2Array()
	if a and b:
		var on := _leg("land", from, to)
		return on if not on.is_empty() else PackedVector2Array([from, to])
	var land := from if a else to
	var street := to if a else from
	var best: Array = steps
	var least := INF
	for j: Array in KvLandWays.JOINS:
		var d := land.distance_to(j[1]) + street.distance_to(j[0]) + (12.0 if j == steps else 0.0)      # they are steep
		if d < least:
			least = d
			best = j
	var out := _leg("land", from, best[1]) if a else way(from, best[0])
	out.append_array(way(best[0], to) if a else _leg("land", best[1], to))
	return out


## In a doorway at the side of the boat hall one is outside: those doors are shut before the storm. Gives a place in front of it.
static func _before_hall(p: Vector2) -> Vector2:
	if p.y < -5.9 and p.y > -8.5:
		if p.x > 95.4 and p.x <= 96.3:
			return Vector2(97.2, -7.2)
		if p.x >= 77.7 and p.x < 78.6:
			return Vector2(76.9, -7.2)
	return p


## In the lane: out of a room round its things and by its door, along the street, and in again the same way.
func _round_things(from: Vector2, to: Vector2) -> PackedVector2Array:
	var p := KvResident.path(from, to, GATES)
	var a := absf(from.y) > FRONT
	var b := absf(to.y) > FRONT
	if not a and not b:
		return p
	if p.size() < 4 or a and b and signf(from.y) == signf(to.y) and from.distance_to(to) < 6.0:      # the same room, or next door
		var short := _leg("rooms", from, to)
		return p if short.size() < 2 else short
	var street := range(p.size()).filter(func(i: int) -> bool: return absf(p[i].y) < FRONT)
	if street.is_empty():
		return p
	var i0: int = street[0]
	var i1: int = street[-1]
	var out := p.slice(0, i0 + 1)
	if a:
		var w := _leg("rooms", from, p[i0])
		if w.size() > 1:
			out = w
	out.append_array(p.slice(i0 + 1, i1 + 1))
	var last_ := p.slice(i1 + 1)
	if b:
		var w := _leg("rooms", p[i1], to)
		if w.size() > 1:
			last_ = w.slice(1)
	out.append_array(last_)
	return out


func _in_lane(p: Vector2) -> bool:
	return p.y > -13.0


## How a place joins the net: {p: point on it, next: points of the net it touches, first: steps before that, street, half, key}
func _onto(p: Vector2) -> Dictionary:
	if _in_lane(p):
		var g := KvResident._gate(p, GATES)
		if not g.is_empty():
			var on := Vector2(clampf(g[3], 1.0, 102.0), 0.0)
			var out := _leg("rooms", p, on)
			return {"p": on, "next": _around(0, on), "first": Array(out) if out.size() > 1 else [p, Vector2(g[3], KvResident.INSIDE * g[2])], "street": 0, "half": 1.6, "key": str(g[0]) + str(g[2])}
	elif not _rock.is_empty() and p.x < KvRockPlan.HINGE + 1.0 and (KvRockPlan.on_it(p.x, -p.y) or KvRockPlan.on_slab(p.x, -p.y)):
		var near := _rock[0]
		for i in _rock:
			if _net.get_point_position(i).distance_to(p) < _net.get_point_position(near).distance_to(p):
				near = i
		return {"p": _net.get_point_position(near), "next": [near], "first": [p], "street": -1, "half": 0.0, "key": ""}
	else:
		for h: Dictionary in KvQuarterPlan.insides():
			if p.x > h.x0 and p.x < h.x1 and -p.y > h.z0 and -p.y < h.z1:
				return {"p": p, "next": _doors[h.id], "first": [], "street": -1, "half": 0.0, "key": h.id}
	var n := nearest(p)
	return {"p": n[1], "next": _around(n[0], n[1]), "first": [p], "street": n[0], "half": streets[n[0]][2], "key": ""}


## The points of the net before and after this one on its street.
func _around(street: int, on: Vector2) -> Array:
	var a: Vector2 = streets[street][0]
	var way_ := (streets[street][1] - a).normalized() as Vector2
	var t := (on - a).dot(way_)
	var before := -1
	var after := -1
	var tb := -INF
	var ta := INF
	for i: int in _half:
		var q := _net.get_point_position(i) - a
		if absf(q.cross(way_)) > 0.12 or q.dot(way_) < -0.1 or q.dot(way_) > a.distance_to(streets[street][1]) + 0.1 or _half[i] == 0.0:
			continue
		var s := q.dot(way_)
		if s <= t and s > tb:
			tb = s
			before = i
		if s >= t and s < ta:
			ta = s
			after = i
	return [before, after].filter(func(i: int) -> bool: return i >= 0)


## The same way, a little left of the middle where there is room, without needless points.
static func _beside(raw: PackedVector2Array, wide: PackedFloat32Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	var w := PackedFloat32Array()
	for i in raw.size():
		if p.is_empty() or raw[i].distance_to(p[-1]) > 0.05:
			p.append(raw[i])
			w.append(wide[i])
	var out := PackedVector2Array([p[0]])
	for i in range(1, p.size() - 1):
		var a := (p[i] - p[i - 1]).normalized()
		var b := (p[i + 1] - p[i]).normalized()
		if a.dot(b) > 0.999 and w[i] > 0.0 and i + 1 < p.size() - 1:
			continue
		var side := minf(LEFT, maxf(w[i] - 0.45, 0.0) * 0.5)
		var la := Vector2(-a.y, a.x)
		var lb := Vector2(-b.y, b.x)
		out.append(p[i] + (la if a.dot(b) > 0.9 or a.dot(b) < -0.9 else la + lb) * side)
	if p.size() > 1:
		out.append(p[-1])
	return out


## Somewhere else to go when there is no shelter: along the ways, not too far.
func stray(from: Vector2, rng: RandomNumberGenerator) -> Vector2:
	if wide and KvLandWays.on_land(from):
		return wide.stray(from, rng)
	if not quarter:
		return Vector2(clampf(from.x + rng.randf_range(-22, 22), 4, 98), rng.randf_range(-0.9, 0.9))
	var near := wakes.filter(func(p: Vector2) -> bool: return p.distance_to(from) < 45.0 and p.distance_to(from) > 8.0)
	return near[rng.randi() % near.size()] if not near.is_empty() else wakes[rng.randi() % wakes.size()]
