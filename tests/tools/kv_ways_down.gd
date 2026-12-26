extends Node
## Can one get down from everywhere, and is there cover everywhere? Walks the whole map by machine.
##   godot --headless --path . res://tests/tools/kv_ways_down.tscn -- [--quarter 1] [--out DIR]
## A grid of 1 m over every floor and roof under the open sky. From each point: steps to the neighbours, jumps, drops and
## ladders as KvWays says. Then: which points reach the street? And on open ground: how far to the next thing one can hide behind?

const STEP := 1.0
const ROUND := 8

var _space: PhysicsDirectSpaceState3D


func _ready() -> void:
	var a: Dictionary = preload("res://game/core/cmdline.gd").current()
	var lane := KvLane.new()
	lane.lamps = false
	lane.quarter = int(a.get("quarter", 1)) == 1
	if lane.quarter:
		lane.ship = "lies"
	add_child(lane)
	for i in 4:
		await get_tree().physics_frame
	_space = get_viewport().world_3d.direct_space_state
	var w := KvWalker.new()
	add_child(w)
	w.set_physics_process(false)
	w.set_process(false)
	await get_tree().physics_frame
	var b := w.body
	b.set_physics_process(false)
	var ways := KvWays.of(lane.plan)
	var lo := Vector2(-18, -58)
	var hi := Vector2(155, 58)
	if lane.quarter:
		hi = Vector2(155, 236)
	var at := {}                                          # cell → height of the uppermost thing one can stand on
	for x in range(int(lo.x), int(hi.x)):
		for z in range(int(lo.y), int(hi.y)):
			var h := b._ray(_space, Vector3(x + 0.5, 60, z + 0.5), Vector3(0, -62, 0))
			if not h.is_empty() and (h.normal as Vector3).y > 0.7:
				at[Vector2i(x, z)] = (h.position as Vector3).y
	var street := func(c: Vector2i) -> float: return KvQuarterPlan.height(lane.plan, c.x + 0.5)
	var back := {}                                        # who can come here
	var good := {}
	var line: Array[Vector2i] = []
	var high := 0
	for c: Vector2i in at:
		var p := Vector3(c.x + 0.5, at[c] + 0.03, c.y + 0.5)
		if at[c] < street.call(c) + 0.9:
			good[c] = true
			line.append(c)
			continue
		high += 1
		b.global_position = p
		for k in ROUND:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / ROUND)
			var e := Vector2i(floori(p.x + way.x * 1.05), floori(p.z + way.z * 1.05))
			if at.has(e) and at[e] <= at[c] + 1.1 and at[e] > at[c] - 1.0:
				back.get_or_add(e, []).append(c)
			for from: Vector3 in [p, p + way * 0.42, p - way * 0.42]:
				b.global_position = from
				var r := ways.find(b, way)
				if r.is_empty():
					continue
				var to: Vector3 = r.path[-1] if r.ladder.is_empty() else r.ladder[0]
				var t := Vector2i(floori(to.x), floori(to.z))
				if to.y < street.call(t) + 1.0:
					if not good.has(c):
						good[c] = true
						line.append(c)
				else:
					back.get_or_add(t, []).append(c)
			b.global_position = p
	while line:
		for c: Vector2i in back.get(line.pop_back(), []):
			if not good.has(c):
				good[c] = true
				line.append(c)
	var bad := {}
	for c: Vector2i in at:
		if not good.has(c):
			var id := "?"
			var best := INF
			for q in lane.plan.blocks:
				if c.x + 0.5 >= q.lo.x and c.x + 0.5 <= q.hi.x and c.y + 0.5 >= q.lo.z and c.y + 0.5 <= q.hi.z and absf(q.top(c.x + 0.5, c.y + 0.5) - at[c]) < best:
					best = absf(q.top(c.x + 0.5, c.y + 0.5) - at[c])
					id = "%s/%s" % [q.group, q.name]
			var v: Array = bad.get_or_add(id, [0, 0.0, c])
			v[0] += 1
			v[1] = maxf(v[1], at[c] - float(street.call(c)))
	print("HIGH %d m2, no way down from %d m2" % [high, at.size() - good.size()])
	var names := bad.keys()
	names.sort_custom(func(p: String, q: String) -> bool: return bad[p][0] > bad[q][0])
	for id: String in names.slice(0, 40):
		print("  STUCK %-34s %4d m2, up to %.1f m, e.g. %s" % [id, bad[id][0], bad[id][1], bad[id][2]])
	# where one lands: can one walk on from there to the lane?
	var walk := _walk(b, Vector3(20.5, lane.plan.level(20.5, 0.0) + 0.05, 0.0), lo, hi)
	var reach := AABB(Vector3(20, 3, 0), Vector3.ZERO)
	for q: Vector3i in walk:
		reach = reach.expand(Vector3(q.x * 0.5, q.y * 1.4, q.z * 0.5))
	print("WALK from the lane: %d spots, %s" % [walk.size(), reach])
	var pits := {}
	var lands := 0
	for c: Vector2i in at:
		if at[c] < street.call(c) + 0.9:
			continue
		b.global_position = Vector3(c.x + 0.5, at[c] + 0.03, c.y + 0.5)
		for k in ROUND:
			var r := ways.find(b, Vector3.FORWARD.rotated(Vector3.UP, TAU * k / ROUND))
			if r.is_empty() or not r.ladder.is_empty():
				continue
			var to: Vector3 = r.path[-1]
			if to.y > KvQuarterPlan.height(lane.plan, to.x) + 1.0:
				continue
			lands += 1
			var out := false
			for dx in [0, -1, 1]:
				for dz in [0, -1, 1]:
					out = out or walk.has(_key(to + Vector3(dx, 0, dz) * 0.5))
			if not out:
				var id := Vector2i(roundi(to.x / 4.0) * 4, roundi(to.z / 4.0) * 4)
				if pits.has(id):
					pits[id] += 1
				else:
					var r_ := _walk(b, to, lo, hi)
					if r_.size() > walk.size() / 2:                 # only the heights were rounded differently
						continue
					pits[id] = 1
					var a_ := AABB(to, Vector3.ZERO)
					for q: Vector3i in r_:
						a_ = a_.expand(Vector3(q.x * 0.5, q.y * 1.4, q.z * 0.5))
					print("  PIT at %s from %.1f m: %d spots, %s" % [to, at[c], r_.size(), a_])
	print("LANDINGS %d, closed in: %s" % [lands, pits])
	# cover: from every open spot, is there within so many metres something at least 0.9 m high that hides a kneeling body from a side?
	var far := {}
	var open := 0
	for c: Vector2i in at:
		if at[c] > street.call(c) + 0.9 or at[c] < 1.3:                      # houses, and the sea
			continue
		open += 1
		var near := 99.0
		for k in 16:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0)
			var h := b._ray(_space, Vector3(c.x + 0.5, at[c] + 0.8, c.y + 0.5), way * 30.0)
			if not h.is_empty():
				near = minf(near, (h.position as Vector3).distance_to(Vector3(c.x + 0.5, at[c] + 0.8, c.y + 0.5)))
		var key := "0-3 m" if near < 3.0 else "3-6 m" if near < 6.0 else "6-10 m" if near < 10.0 else "over 10 m"
		var v: Array = far.get_or_add(key, [0, []])
		v[0] += 1
		if near >= 6.0:
			v[1].append(c)
	print("OPEN %d m2" % open)
	for k: String in ["0-3 m", "3-6 m", "6-10 m", "over 10 m"]:
		if far.has(k):
			var list: Array = far[k][1]
			print("  COVER %-10s %5d m2  %s" % [k, far[k][0], list.slice(0, list.size(), maxi(list.size() / 8, 1)) if list else ""])
	get_tree().quit()


func _key(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x * 2.0), roundi(p.y / 1.4), floori(p.z * 2.0))


## Everywhere one can walk to, also below roofs and through doors. Steps up to a man's chest are climbed.
func _walk(b: PlayerBody, from: Vector3, lo: Vector2, hi: Vector2) -> Dictionary:
	var seen := {_key(from): true}
	var line: Array[Vector3] = [from]
	while line:
		var p: Vector3 = line.pop_back()
		for d: Vector3 in [Vector3(0.5, 0, 0), Vector3(-0.5, 0, 0), Vector3(0, 0, 0.5), Vector3(0, 0, -0.5)]:
			var q := p + d
			if q.x < lo.x or q.x > hi.x or q.z < lo.y or q.z > hi.y:
				continue
			var h := b._ray(_space, q + Vector3(0, 1.3, 0), Vector3(0, -2.6, 0))
			if h.is_empty():
				continue
			q.y = (h.position as Vector3).y + 0.04
			for y: int in [roundi(q.y / 1.4)]:
				var k := _key(q)
				if not seen.has(k) and b._capsule_fits(q + Vector3(0, 0.3, 0), 1.0):              # on steps the next one is that much higher
					seen[k] = true
					line.append(q)
	return seen
