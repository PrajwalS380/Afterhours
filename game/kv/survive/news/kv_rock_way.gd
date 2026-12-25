class_name KvRockWay
extends RefCounted
## How computers go up the rock of level 25 (chapter 64): three ways, some of which break. Everything in the rock's own
## metres, as in rock_ways.json; now_at() says where a step is at this moment.

const RUN := 3.0                         ## m/s on foot, corners and gaps included
const CLIMB := 0.75
const SAFE := 3.0                        ## s they want to spare before a piece breaks

static var _ways := {}


## {name: [{at, half, kind, breaks, wreck, s}]}, s = seconds from the foot to there.
static func all() -> Dictionary:
	if _ways.is_empty():
		for n: String in KvTooth.plan().ways:
			var out := []
			var s := 0.0
			var was := Vector3.INF
			for p: Dictionary in KvTooth.plan().ways[n]:
				var at := Vector3(p.x, p.y, p.z)
				if was.is_finite():
					s += absf(at.y - was.y) / CLIMB + 1.2 if p.kind in ["climb", "mast"] else was.distance_to(at) / (1.0 if p.kind == "crawl" else RUN)
				was = at
				var climb := _climb_to(at) if p.kind in ["climb", "mast"] else {}
				if not climb.is_empty():         # first right before it, then hands on it
					var foot := Vector3(climb.foot[0] + climb.out[0] * 0.95, climb.foot[1], climb.foot[2] + climb.out[1] * 0.95)
					out.append({"at": foot, "half": 0.4, "kind": "foot", "breaks": float(climb.breaks_at), "wreck": climb.way == "masts" and climb.name != "fallen_mast", "s": s - 1.0})
				out.append({"at": at, "half": float(p.half), "kind": str(p.kind), "breaks": float(p.breaks_at), "wreck": float(p.breaks_at) == 118.0 or p.kind == "mast", "s": s})
			_ways[n] = out
	return _ways


## The climb that ends beside a step.
static func _climb_to(at: Vector3) -> Dictionary:
	for c: Dictionary in KvTooth.plan().climbs:
		if Vector3(c.head[0], c.head[1], c.head[2]).distance_to(at) < 2.2:
			return c
	return {}


## Where a step is, in the rock's metres, `s` seconds into the storm: the wreck slides and leans.
static func now_at(step: Dictionary, s: float) -> Vector3:
	return KvTooth.wreck_at(s) * (KvTooth.wreck_at(0.0).affine_inverse() * step.at) if step.wreck else step.at


## Does everything from step `i` on hold until one has passed it?
static func holds(way: Array, i: int, s: float) -> bool:
	for k in range(i, way.size()):
		if way[k].breaks < s + way[k].s - way[i].s + SAFE:
			return false
	return true


## The steps from the quay to the top for somebody who likes way number `taste`. [] = there's none any more.
static func from_foot(taste: int, s: float) -> Array:
	var names := all().keys()
	for i in names.size():
		var way: Array = all()[names[(taste + i) % names.size()]]
		if holds(way, 0, s):
			return way.duplicate()
	return []


## The steps for somebody who is on it already, at `me`: on, or back to the foot and up another way. [] = stay where you are.
static func from_here(me: Vector3, taste: int, s: float) -> Array:
	var best := {}
	var near := 5.0
	for n: String in all():
		var way: Array = all()[n]
		for i in way.size():
			var d := now_at(way[i], s) - me
			var far := Vector2(d.x, d.z).length() + 2.5 * absf(d.y)
			if far < near - (0.0 if best.is_empty() or not holds(way, i, s) or best.ok else 1.5):
				near = far
				best = {"way": way, "i": i, "ok": holds(way, i, s)}
	if best.is_empty():
		return []
	var next: int = best.i
	if best.ok:
		return best.way.slice(next)
	var back := []
	for i in range(next, -1, -1):
		back.append(best.way[i])
		if best.way[i].kind in ["climb", "mast", "jump"] and i > 0:
			return []                          # no way back either: they wait for what comes
	var other := from_foot(taste + 1, s + back.size() * 1.75 / RUN)
	return [] if other.is_empty() else back + other
