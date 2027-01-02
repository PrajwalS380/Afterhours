class_name KvTownFloors
extends RefCounted
## The upper floors of the streets' houses for computer players (O-4, K-55): up the stairs, through the rooms, down again. The points
## come from KvStreet.ways(), walked by its own test through the real blocks. On the ground floor KvTowns knows more.
##   KvTownFloors.up(p)              # stands this place (world) on an upper floor? "T1M", or ""
##   KvTownFloors.between(from, to)  # {"down": [places to the foot of the stairs], "up": [places from it]}: either may be empty; the
##                                   #  ground lies between. {} when there is no way

const OVER := 1.6                        ## m over the street: from here on it's another floor

static var _nets := {}                   ## "M", "W", "C", "G" → AStar3D in the street's own metres
static var _feet := {}                   ## … → its points where a stair begins
static var _spots := {}
static var _jobs := {}                   ## house → [a job, what it makes]


static func _kind(house: String) -> int:
	for k in KvTowns.KINDS.size():
		if KvTowns.KINDS[k].houses.has(house):
			return k
	return 0


## All of them in the background, while a night is being built (see KvTowns.weave_soon).
static func weave_soon() -> void:
	for k: Dictionary in KvTowns.KINDS:
		for house: String in k.houses:
			if not _nets.has(house) and not _jobs.has(house):
				var out := []
				var w := KvStreet.ways(k.houses[house])
				_jobs[house] = [LooseJobs.start(func() -> void: out.assign(_weave(house, w)), "ways upstairs"), out]


static func net(house: String) -> AStar3D:
	if not _nets.has(house):
		var made: Array
		if _jobs.has(house):
			LooseJobs.take(_jobs[house][0])
			made = _jobs[house][1]
			_jobs.erase(house)
		else:
			made = _weave(house, KvStreet.ways(KvTowns.KINDS[_kind(house)].houses[house]))
		_feet[house] = made[1]
		_nets[house] = made[0]
		_views[house] = made[2]
	return _nets[house]


## On a second thread too. [the net, its points where a stair begins, the windows upstairs that they lead to]
static func _weave(house: String, w: Dictionary) -> Array:
	var n := AStar3D.new()
	for i in w.points.size():
		n.add_point(i, w.points[i][0])
		n.set_point_disabled(i, walled(w.points[i][0], _kind(house)))
	var feet := []
	for l: Array in w.links:
		if l[2] in ["window", "jump"]:       # those are for people in a hurry
			continue
		n.connect_points(l[0], l[1], not l[3])
		if l[2] == "stair":
			for i: int in [l[0], l[1]]:
				if n.get_point_position(i).y < 0.35 and i not in feet and not n.is_point_disabled(i):
					feet.append(i)
	var met := {}                             # a room one enters only by its window is none of theirs
	var next := feet.duplicate()
	while not next.is_empty():
		var i: int = next.pop_back()
		if not met.has(i) and not n.is_point_disabled(i):
			met[i] = true
			next.append_array(Array(n.get_point_connections(i)))
	for i in n.get_point_ids():
		if not met.has(i) and n.get_point_position(i).y > OVER:
			n.set_point_disabled(i)
	return [n, feet, w.cover.filter(func(c: Array) -> bool: return c[0].y > OVER and c[3] == "over" and _stands(n, c[0]))]


## On the island closed houses stand beside the two; the proof street had open ground there.
static func walled(p: Vector3, kind := 0) -> bool:
	return KvTowns.KINDS[kind].rows.any(func(r: Array) -> bool: return p.x > r[0] - 0.3 and p.x < r[1] + 0.3 and p.z > r[2] - 0.3 and p.z < r[3] + 0.3 and p.y < r[4])


static func up(p: Vector3) -> String:
	var t := KvTowns.of(p.x, p.z)
	if t.is_empty() or p.y - (t.at as Transform3D).origin.y < OVER:
		return ""
	var h := KvTowns.house_at(p)
	if h != "":
		return h
	var q: Vector3 = (t.at as Transform3D).affine_inverse() * p         # on a balcony or an outside stair
	return t.id + KvTowns.side(t.kind, q.z)


static func _town(id: String) -> Dictionary:
	for t: Dictionary in KvTowns.all():
		if id.begins_with(t.id):
			return t
	return {}


## The nearest point of the net on the same floor.
static func _nearest(n: AStar3D, q: Vector3) -> int:
	var best := -1
	var least := INF
	for i in n.get_point_ids():
		var p := n.get_point_position(i)
		var d := Vector2(p.x - q.x, p.z - q.z).length() + 5.0 * maxf(absf(p.y - q.y) - 0.3, 0.0)
		if d < least and not n.is_point_disabled(i) and not n.get_point_connections(i).is_empty():
			least = d
			best = i
	return best


## Can somebody who takes the stairs stand here? (house by its letter, place in the street's own metres)
static func reached(house: String, p: Vector3) -> bool:
	return _stands(net(house), p)


static func _stands(n: AStar3D, p: Vector3) -> bool:
	var q := n.get_point_position(_nearest(n, p))
	return absf(q.y - p.y) < 0.6 and Vector2(q.x - p.x, q.z - p.z).length() < 1.9


## Places in the world from the foot of the stairs that is best for `far` up to `to`, both ends included. [] = none.
static func _climb(id: String, to: Vector3, far: Vector3) -> Array:
	var t := _town(id)
	var n := net(id.right(1))
	var own: Transform3D = (t.at as Transform3D).affine_inverse()
	var end := _nearest(n, own * to)
	var from: Vector3 = own * far
	var best := PackedVector3Array()
	var least := INF
	for f: int in _feet[id.right(1)]:
		var way := n.get_point_path(f, end)
		if way.is_empty():
			continue
		var long := Vector2(from.x - way[0].x, from.z - way[0].z).length()
		for i in range(1, way.size()):
			long += way[i].distance_to(way[i - 1])
		if long < least:
			least = long
			best = way
	var out := []
	for p in best:
		out.append(t.at * p)
	if not out.is_empty():
		out.append(to)
	return out


static func between(from: Vector3, to: Vector3) -> Dictionary:
	var a := up(from)
	var b := up(to)
	var out := {"down": [], "up": []}
	if a != "" and a == b:                       # over its floors, not down into the street and up again
		var t := _town(a)
		var n := net(a.right(1))
		var own: Transform3D = (t.at as Transform3D).affine_inverse()
		var way := n.get_point_path(_nearest(n, own * from), _nearest(n, own * to))
		if way.is_empty():
			return {}
		for p in way:
			out.up.append(t.at * p)
		out.up.append(to)
		return out
	if b != "":
		out.up = _climb(b, to, from)
		if out.up.is_empty():
			return {}
	if a != "":
		out.down = _climb(a, from, to)
		if out.down.is_empty():
			return {}
		out.down.reverse()
	return out


## Crates and coats of all houses above the ground floor, in the world: Transform3D, +z into the room.
static func spots(what: String) -> Array:
	if not _spots.has(what):
		var out := []
		for t: Dictionary in KvTowns.all():
			for h: String in KvTowns.KINDS[t.kind].houses:
				for c: Array in KvStreet.ways(KvTowns.KINDS[t.kind].houses[h])[what]:
					var p: Vector3 = c[0]
					if p.y > OVER + (1.65 if what == "coats" else 0.0) and reached(h, p - Vector3(0, 1.65 if what == "coats" else 0.0, 0)):
						out.append((t.at as Transform3D) * Transform3D(Basis(Vector3.UP, atan2(c[1].x, c[1].z)), p))
		_spots[what] = out
	return _spots[what]


static var _views := {}                  ## the same by house, from the job that makes its net
static var _windows := {}                ## kind of street → its windows upstairs that the stairs lead to


## They never change. Looked for anew ten times each time somebody with a gun wanted one, they took 100 ms of one tick (LB-10).
static func windows(kind: int) -> Array:
	if not _windows.has(kind):
		var all := []
		for h: String in KvTowns.KINDS[kind].houses:
			net(h)
			all.append_array(_views[h])
		_windows[kind] = all
	return _windows[kind]


## Some place at an upstairs window or rail of the street around `p`, and the way one looks from it: [place, way]. [] = no street here.
static func window(p: Vector3, rng: RandomNumberGenerator) -> Array:
	var t := KvTowns.of(p.x, p.z)
	if t.is_empty():
		return []
	var all := windows(t.kind)
	if all.is_empty():
		return []
	var one: Array = all[rng.randi() % all.size()]
	return [(t.at as Transform3D) * (one[0] as Vector3), (t.at.basis as Basis) * (one[1] as Vector3)]
