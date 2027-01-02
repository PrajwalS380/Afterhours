class_name KvTowns
extends RefCounted
## The streets of the big island with houses to fight in (chapters 70, 71). K-55's street and K-56's, set down where sites.json
## says. This is the plan part, the same on phone and server: blocks, shelters and the ways of computer players on
## the ground floor. KvStreet draws them.
##   KvTowns.all()                   # [{id, kind, at: Transform3D from the street to the island, rect}]
##   KvTowns.way(town, from, to)     # points (x, −z), as everywhere in the survival game

const FILE := "res://game/kv/world/island/sites.json"
const UP := 0.05                         ## m that its paving lies over the ground
## The kinds of streets, in the order of KvStreet.STREETS. middle and half: its level ground, in its own metres. rows: the closed
## houses beside the two, x0, x1, z0, z1, high. paved: x from and to, or slabs: x0, x1, z0, z1. houses: the letter each has in names like "T1M".
## floors: how high each floor of a house lies. rooms: [house, what kind of shelter, how many it holds, where they stand]
const KINDS := [
	{"middle": Vector3(8.5, 0, 3.75), "half": Vector2(31, 25), "paved": [-20.0, 36.0], "houses": {"M": "merchant", "W": "works"}, "floors": {"M": [0.0, 4.0, 8.0], "W": [0.0, 4.0]},
		"rows": [[18.0, 24.0, -9.4, -0.1, 9.2], [24.0, 33.0, -9.0, 0.0, 12.0], [-10.6, -3.6, -9.4, -0.1, 13.2], [-19.0, -10.6, -9.0, 0.0, 9.3],
			[21.2, 28.0, 7.5, 17.0, 12.9], [28.0, 36.0, 7.5, 16.5, 9.1], [-9.6, -3.2, 7.5, 17.0, 9.4], [-18.0, -9.6, 7.5, 16.5, 12.4]],
		"rooms": [["M", "strong", 8, Vector2(3.2, -3.0)], ["W", "strong", 8, Vector2(3.6, 11.0)]]},
	{"middle": Vector3(16, 0, 8), "half": Vector2(36, 26), "paved": [-16.0, 48.0], "houses": {"C": "chawl", "G": "godown"}, "floors": {"C": [0.0, 3.6, 7.2], "G": [0.0, 4.4]},
		"rows": [[36.2, 46.0, -9.0, 0.0, 12.6], [-14.0, -4.0, -9.0, 0.0, 9.8], [38.4, 47.5, 7.5, 16.5, 9.6], [-15.5, -6.2, 7.5, 16.5, 12.9]],
		"rooms": [["C", "strong", 10, Vector2(26.5, -10.1)], ["G", "strong", 12, Vector2(15.7, 27.4)]]},
	{"middle": Vector3(18, 0, -11), "half": Vector2(28, 17), "slabs": [[-7.5, 0.0, -26.5, 3.0], [40.0, 42.0, -26.5, 3.0], [0.0, 40.0, -26.5, -24.0], [0.0, 40.0, 0.0, 3.0]], "houses": {"S": "tram_shed"}, "floors": {"S": [0.0, 4.4]},      # one house alone, its tracks come in from the west
		"rows": [], "rooms": [["S", "strong", 12, Vector2(18.4, -21.2)]]},
	{"middle": Vector3(15, 0, -22), "half": Vector2(17.5, 26), "slabs": [[-2.5, 32.5, 0.0, 3.8], [-2.5, 0.0, -46.5, 0.0], [30.0, 32.5, -46.5, 0.0], [0.0, 30.0, -46.5, -44.0]], "houses": {"K": "cinema"}, "floors": {"K": [0.0, 4.6]},      # alone too, its front to the south
		"rows": [], "rooms": [["K", "strong", 14, Vector2(15.0, -23.1)]]},
	{"middle": Vector3(22, 0, -11.5), "half": Vector2(25, 16), "slabs": [[-2.5, 46.5, 0.0, 2.5], [-2.5, 0.0, -26.5, 0.0], [44.0, 46.5, -26.5, 0.0], [0.0, 44.0, -26.5, -24.0], [14.0, 44.0, -11.2, 0.0]], "houses": {"L": "school"}, "floors": {"L": [0.0, 4.4]},      # alone at the edge of a town, its playground to the south
		"rows": [], "rooms": [["L", "strong", 14, Vector2(26.8, -18.4)]]}]
## What a block of the two houses is for steps and bullets
const NAMES := {"wall": "house wall", "floor": "stone floor", "roof": "stone roof"}
const STUFFS := {"wood": "furniture", "steel": "iron thing", "cloth": "cloth thing", "stone": "stone thing", "brick": "house wall"}
const IRON := {"step": "iron step", "landing": "iron landing", "floor": "iron landing", "roof": "awning", "canopy": "awning", "crane walk": "iron landing"}
const CELL := 0.25                       ## m: beside the boat only 0.8 m are free
const WIDTH := 0.33                      ## m: half a person with a little room

static var _all: Array = []
static var _nets := {}                   ## kind → AStarGrid2D
static var _boxes := {}                  ## kind → …
static var _low := {}                    ## kind → [what stands in the way of a body, seen from above]
static var _shut := {}                   ## kind → for each cell 0 = free, 1 = free but close to something, 2 = shut; row by row
static var _beside := {}                 ## kind → for each square of 2 m, which of _low can matter to somebody in it
static var _jobs := {}                   ## kind → [a job, where its net will be]
const SQUARE := 2.0


static func all() -> Array:
	if _all.is_empty():
		var land := KvGroundPlan.the()
		for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(FILE)).streets:
			var kind := int(s.get("kind", 0))
			var turn := Basis(Vector3.UP, float(s.turn) * PI / 2.0)
			var mid := Vector3(s.x, land.level(s.x, s.z) + UP, s.z)
			var at := Transform3D(turn, mid - turn * (KINDS[kind].middle as Vector3))
			var half: Vector2 = KINDS[kind].half
			if int(s.turn) % 2 == 1:
				half = Vector2(half.y, half.x)
			_all.append({"id": s.id, "kind": kind, "at": at, "rect": Rect2(Vector2(s.x, s.z) - half, half * 2.0)})
	return _all


## Is this a street's name, or the beginning of one of its houses' names ("T1", "S1S")? Names in sites.json may begin with any letter.
static func owns(name_: String) -> bool:
	return all().any(func(t: Dictionary) -> bool: return name_.begins_with(t.id))


## The street whose ground this is (x, z of the world), or {}.
static func of(x: float, z: float) -> Dictionary:
	for t: Dictionary in all():
		if t.rect.has_point(Vector2(x, z)):
			return t
	return {}


## [corner, corner, name, stuff] in the street's own metres.
static func boxes(kind := 0) -> Array:
	if not _boxes.has(kind):
		var out := []
		for b: Array in KvStreet.blocks(kind):
			out.append([b[0] - b[1] * 0.5, b[0] + b[1] * 0.5, str(b[2]), str(b[3])])
		for r: Array in KINDS[kind].rows:
			out.append([Vector3(r[0], -0.6, r[2]), Vector3(r[1], r[4], r[3]), "closed", "brick"])
		for p: Array in KINDS[kind].get("slabs", [KINDS[kind].get("paved", [0.0, 0.0]) + [0.0, KvStreet.WIDE]]):
			out.append([Vector3(p[0], -0.6, p[2]), Vector3(p[1], 0.0, p[3]), "street", "stone"])
		_boxes[kind] = out
	return _boxes[kind]


## Just outside of its ground: where one goes in and out.
static func gates(kind := 0) -> Array:
	var m: Vector3 = KINDS[kind].middle
	var h: Vector2 = KINDS[kind].half + Vector2(0.9, 0.95)
	var out := []
	for z: float in [3.75, m.z - 16.75, m.z + 18.25]:
		out.append_array([Vector2(m.x - h.x, z), Vector2(m.x + h.x, z)])
	return out + [Vector2(m.x, m.z - h.y), Vector2(m.x, m.z + h.y)]


static func called(what: String, stuff: String) -> String:
	if stuff == "steel" and IRON.has(what):
		return IRON[what]
	if NAMES.has(what):
		return NAMES[what]
	if what in ["step", "landing"]:
		return what if stuff == "wood" else "stone step"
	return what if what in ["closed", "street", "base"] else STUFFS.get(stuff, "stone thing")


static func add(plan: KvLanePlan) -> void:
	for t: Dictionary in all():
		plan._group = "street %s" % t.id
		for b: Array in boxes(t.kind):
			var a: Vector3 = t.at * (b[0] as Vector3)
			var z: Vector3 = t.at * (b[1] as Vector3)
			plan.block(called(b[2], b[3]), a.x, z.x, a.y, z.y, a.z, z.z)


# --- shelters -----------------------------------------------------------------------------------------------------------

## As KvShelters.PLACES: [id, kind, holds, from x, to x, (x, −z) where people stand]
static func shelters() -> Array:
	var out := []
	for t: Dictionary in all():
		for r: Array in KINDS[t.kind].rooms:
			var p: Vector3 = t.at * Vector3(r[3].x, 0, r[3].y)
			out.append([t.id + r[0], r[1], r[2], p.x - 1.0, p.x + 1.0, Vector2(p.x, -p.z)])
	return out


## The house around this point: "T1M", or "". On its roof the storm still finds you.
static func house_at(p: Vector3) -> String:
	var t := of(p.x, p.z)
	if t.is_empty():
		return ""
	var q: Vector3 = (t.at as Transform3D).affine_inverse() * p
	var out := ""
	if t.kind == 0:
		if q.x > 0.3 and q.x < 17.7 and q.z < -0.3 and q.z > -15.7 and q.y > -0.5 and q.y < (12.0 if q.z < -5.6 else 7.9):
			out = "M"
		elif q.x > KvStreet.TURN - 23.7 and q.x < KvStreet.TURN - 0.3 and q.z > KvStreet.WIDE + 0.3 and q.z < KvStreet.WIDE + 11.7 and q.y > -0.5 and q.y < 8.4:
			out = "W"
	elif t.kind == 2:
		out = "S" if q.x > 0.3 and q.x < 39.7 and q.z < -0.3 and q.z > -23.7 and q.y > -0.5 and q.y < 8.2 else ""
	elif t.kind == 3:
		out = "K" if q.x > 0.3 and q.x < 29.7 and q.z < -0.3 and q.z > -43.7 and q.y > -0.5 and q.y < 9.0 else ""
	elif t.kind == 4:                                                          # its playground is open to the sky
		out = "L" if q.x > 0.3 and q.x < 43.7 and q.z < -0.3 and q.z > -23.7 and q.y > -0.5 and q.y < 9.0 and (q.x < 13.7 or q.z < -11.5) else ""
	elif q.x > 0.3 and q.x < 31.7 and q.z < -0.3 and q.z > -13.7 and q.y > -0.5 and q.y < 10.6:
		out = "" if q.x > 8.75 and q.x < 23.25 and q.z > -6.85 else "C"        # its yard is open to the sky
	elif q.x > -3.7 and q.x < 35.7 and q.z > KvStreet.WIDE + 0.3 and q.z < KvStreet.WIDE + 21.7 and q.y > -0.5 and q.y < 8.4:
		out = "G"
	return "" if out == "" else t.id + out


## The letter of the house on this side of the street.
static func side(kind: int, z: float) -> String:
	var all_: Array = KINDS[kind].houses.keys()
	return all_[0 if all_.size() < 2 or z < KvStreet.WIDE * 0.5 else 1]


## The floor below this height, over the street (q in the street's own metres).
static func floor_below(kind: int, q: Vector3) -> float:
	var out := 0.0
	for y: float in KINDS[kind].floors[side(kind, q.z)]:
		if y < q.y - 0.2:
			out = y
	return out


# --- ways on the ground floor -------------------------------------------------------------------------------------------

## On a second thread too: it touches nothing but what it's given and what it gives back, [the net, low, shut].
static func _weave(kind: int, all_: Array) -> Array:
	var mid: Vector3 = KINDS[kind].middle
	var half: Vector2 = KINDS[kind].half
	var _net := AStarGrid2D.new()
	var low := []
	_net.region = Rect2i(0, 0, ceili(half.x * 2.0 / CELL), ceili(half.y * 2.0 / CELL))
	_net.cell_size = Vector2.ONE * CELL
	_net.offset = Vector2(mid.x, mid.z) - half + Vector2.ONE * CELL * 0.5
	_net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_net.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_net.update()
	for near: bool in [true, false]:                          # first what is only close to something, then what is shut
		var r := WIDTH + 0.4 if near else WIDTH
		for b: Array in all_:
			var lo: Vector3 = b[0]
			var hi: Vector3 = b[1]
			if hi.y < 0.30 or lo.y > 1.75:
				continue
			if near:
				low.append([Rect2(lo.x, lo.z, hi.x - lo.x, hi.z - lo.z)])
			var a := ((Vector2(lo.x - r, lo.z - r) - _net.offset) / CELL).ceil()
			var z := ((Vector2(hi.x + r, hi.z + r) - _net.offset) / CELL).floor()
			for i in range(maxi(int(a.x), 0), mini(int(z.x), _net.region.size.x - 1) + 1):
				for j in range(maxi(int(a.y), 0), mini(int(z.y), _net.region.size.y - 1) + 1):
					if near:
						_net.set_point_weight_scale(Vector2i(i, j), 1.8)
					else:
						_net.set_point_solid(Vector2i(i, j))
	# Corners one can only squeeze into aren't part of it: the way from there begins at the nearest place that is.
	var open := {}
	var next: Array[Vector2i] = [Vector2i(((Vector2(mid.x, 3.75) - _net.offset) / CELL).round())]
	open[next[0]] = true
	while not next.is_empty():
		var c: Vector2i = next.pop_back()
		for way_: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var k := c + way_
			if _net.is_in_boundsv(k) and not _net.is_point_solid(k) and not open.has(k):
				open[k] = true
				next.append(k)
	var wide := _net.region.size.x
	var shut := PackedByteArray()
	shut.resize(wide * _net.region.size.y)
	for i in wide:
		for j in _net.region.size.y:
			var k := Vector2i(i, j)
			if not open.has(k):
				_net.set_point_solid(k)
				shut[j * wide + i] = 2
			elif _net.get_point_weight_scale(k) > 1.0:
				shut[j * wide + i] = 1
	return [_net, low, shut]


## Begins all nets in the background, while a night is being built. Each was made when somebody first went to such a street, in
## the middle of the night, and everything stood still for it: 30 to 75 ms, more on a phone.
static func weave_soon() -> void:
	for kind in KINDS.size():
		if not _nets.has(kind) and not _jobs.has(kind):
			var out := []
			var all_ := boxes(kind)
			_jobs[kind] = [LooseJobs.start(func() -> void: out.assign(_weave(kind, all_)), "ways of a street"), out]


static func net(kind := 0) -> AStarGrid2D:
	if not _nets.has(kind):
		var made: Array
		if _jobs.has(kind):
			LooseJobs.take(_jobs[kind][0])
			made = _jobs[kind][1]
			_jobs.erase(kind)
		else:
			made = _weave(kind, boxes(kind))
		_low[kind] = made[1]
		_shut[kind] = made[2]
		_nets[kind] = made[0]
	return _nets[kind]


## The nearest place on the net to which one can step from here without a wall between.
static func _cell(p: Vector2, kind := 0) -> Vector2i:
	var n := net(kind)
	var c := Vector2i(((p - n.offset) / CELL).round()).clamp(Vector2i.ZERO, n.region.size - Vector2i.ONE)
	if not n.is_point_solid(c) and _step_to(p, n.get_point_position(c), kind):
		return c
	var near := []
	for i in range(-12, 13):
		for j in range(-12, 13):
			var k := c + Vector2i(i, j)
			if n.is_in_boundsv(k) and not n.is_point_solid(k):
				near.append([n.get_point_position(k).distance_squared_to(p), k])
	near.sort()
	for q: Array in near:
		if _step_to(p, n.get_point_position(q[1]), kind):
			return q[1]
	return near[0][1] if not near.is_empty() else Vector2i(-1, -1)


## Does a body fit through, once it has left what it touches now?
static func _step_to(a: Vector2, b: Vector2, kind := 0) -> bool:
	var line := Rect2(a, Vector2.ZERO).expand(b).grow(0.3)
	for q: Array in _near(a, kind) if a.distance_squared_to(b) < 0.1 else _low[kind]:
		if line.intersects(q[0]):
			var r: Rect2 = (q[0] as Rect2).grow(0.24)
			for k in 9:
				if r.has_point(a.lerp(b, k / 8.0)) and not r.has_point(a):
					return false
			if (q[0] as Rect2).has_point(a.lerp(b, 0.5)):
				return false
	return true


## Whatever stands less than 0.7 m from somebody at `a`: a step to the next cell needs no look at the whole street.
static func _near(a: Vector2, kind: int) -> Array:
	var all_: Dictionary = _beside.get_or_add(kind, {})
	var key := Vector2i((a / SQUARE).floor())
	if not all_.has(key):
		var square := Rect2(Vector2(key) * SQUARE, Vector2.ONE * SQUARE).grow(0.7)
		all_[key] = _low[kind].filter(func(q: Array) -> bool: return square.intersects(q[0], true))
	return all_[key]


## Nothing between them, in the street's own metres?
static func clear(a: Vector2, b: Vector2, kind := 0) -> bool:
	var n := net(kind)
	var shut: PackedByteArray = _shut[kind]
	var offset := n.offset
	var size := n.region.size
	var many := ceili(a.distance_to(b) / 0.2)
	var of := float(maxi(many, 1))
	for k in many + 1:
		var c := Vector2i(((a.lerp(b, k / of) - offset) / CELL).round())
		if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y or shut[c.y * size.x + c.x] == 2:
			return false
	return true


static func _own(t: Dictionary, p: Vector2) -> Vector2:
	var q: Vector3 = (t.at as Transform3D).affine_inverse() * Vector3(p.x, 0, -p.y)
	return Vector2(q.x, q.z)


static func _out(t: Dictionary, q: Vector2) -> Vector2:
	var p: Vector3 = t.at * Vector3(q.x, 0, q.y)
	return Vector2(p.x, -p.z)


## Both ends included. Empty: there is none.
static func way(t: Dictionary, from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := _own(t, from)
	var b := _own(t, to)
	var kind: int = t.kind
	if clear(a, b, kind):
		return PackedVector2Array([from, to])
	var ca := _cell(a, kind)
	var cb := _cell(b, kind)
	if ca.x < 0 or cb.x < 0:
		return PackedVector2Array()
	var raw := net(kind).get_point_path(ca, cb)
	if raw.is_empty():
		return PackedVector2Array()
	var out := PackedVector2Array([from])
	var tight := PackedInt32Array([0])       # how many of the points before this one are close to something
	for q in raw:
		tight.append(tight[-1] + (1 if _close(q, kind) else 0))
	var i := 0
	while i < raw.size() - 1:
		var far := i + 1
		for step: int in [64, 48, 32, 20, 12, 8, 6, 4, 2]:
			if i + step < raw.size() and clear(raw[i], raw[i + step], kind) and _easy(raw, i, step, kind, tight[i + step + 1] - tight[i]):
				far = i + step
				break
		out.append(_out(t, raw[far]))
		i = far
	out.append(to)
	return out


## The straight line may not hug a corner that the found way kept away from.
static func _easy(raw: PackedVector2Array, i: int, step: int, kind: int, was: int) -> bool:
	var tight := 0
	for k in step + 1:
		if _close(raw[i].lerp(raw[i + step], float(k) / step), kind):
			tight += 1
			if tight > was + 1:
				return false
	return true


## Is the place on the net nearest to this one close to something?
static func _close(p: Vector2, kind: int) -> bool:
	var n := net(kind)
	var wide := n.region.size.x
	var c := Vector2i(((p - n.offset) / CELL).round()).clamp(Vector2i.ZERO, n.region.size - Vector2i.ONE)
	if _shut[kind][c.y * wide + c.x] == 0:   # nothing within 0.7 m: one can step there for sure
		return false
	c = _cell(p, kind)
	return _shut[kind][c.y * wide + c.x] == 1


## The best way in or out for somebody at `p` in this town who comes from or goes to `far`.
static func gate(t: Dictionary, p: Vector2, far: Vector2) -> Vector2:
	var best := Vector2.INF
	var least := INF
	for g: Vector2 in gates(t.kind):
		if _cell(g, t.kind).x < 0:
			continue
		var q := _out(t, g)
		var d := q.distance_to(p) + q.distance_to(far)
		if d < least and KvLandWays.the().open_at(q):
			least = d
			best = q
	return best
