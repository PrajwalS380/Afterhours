class_name RobotParts
extends RefCounted
## What the robot player does, part by part. See robot.gd.

var r: Node                              ## robot.gd
var only := ""                           ## just this region of the island: lane, port, T1 …


func play(part: String) -> String:
	match part:
		"houses": return await _tour(part)
		"stairs": return await _tour(part)
		"doors": return await _tour(part)
		"walk": return await _walk()
	var d := RobotDeeds.new()
	d.r = r
	d.p = self
	match part:
		"roofs": return await d.roofs()
		"guns": return await d.guns()
		"bag": return await d.bag()
		"sea": return await d.sea()
		"land": return await d.land()
		"legs": return await d.legs()
		"night": return await d.night()
	return "no such part"


## One way again, to look at a fault more closely: --from x,y,z --to x,y,z [--straight]
func _walk() -> String:
	var a := OS.get_cmdline_user_args()
	var from := _point(a[a.find("--from") + 1])
	var to := _point(a[a.find("--to") + 1])
	r.traces = true
	await r.set_down(from)
	r.map.measure(r.walker.body, [from], AABB(from, Vector3.ZERO).expand(to).grow(12.0))
	print("way ", r.map.way(r.feet(), to))
	var seen := AABB(from, Vector3.ZERO)
	for i: int in r.map.all():
		seen = seen.expand(r.map.net.get_point_position(i))
	print("sees %d places, %s" % [r.map.net.get_point_count(), seen])
	var said: String = await r.walk(PackedVector3Array([to])) if a.has("--straight") else await r.walk_to(to)
	return "there" if said == "" else said


static func _point(s: String) -> Vector3:
	var p := s.split_floats(",")
	return Vector3(p[0], p[1], p[2])


# ---------------------------------------------------------------- where

## [name, a place to begin, the box of it]
func regions() -> Array:
	var out := []
	if r.plan.wide:
		for t: Dictionary in KvTowns.all():
			var q: Rect2 = (t.rect as Rect2).grow(4.0)
			var mid: Vector3 = t.at * Vector3(KvTowns.KINDS[t.kind].middle.x, 0, 3.75)
			out.append([t.id, mid, AABB(Vector3(q.position.x, mid.y - 6.0, q.position.y), Vector3(q.size.x, 30, q.size.y))])
		for h: Dictionary in KvQuarterPlan.insides():
			var d: Vector2 = KvQuarterPlan.door(h, h.doors[0], 1.2)
			out.append(["port " + h.id, Vector3(d.x, r.plan.level(d.x, d.y), d.y), AABB(Vector3(h.x0 - 4.0, -2, h.z0 - 4.0), Vector3(h.x1 - h.x0 + 8.0, 30, h.z1 - h.z0 + 8.0))])
	out.append(["lane", Vector3(20.5, r.plan.level(20.5, 0.0), 0.0), AABB(Vector3(-4, -2, -17), Vector3(122, 40, 34))])
	return out.filter(func(q: Array) -> bool: return only == "" or q[0].begins_with(only))


# ---------------------------------------------------------------- rooms, stairs, doorways

func _tour(part: String) -> String:
	var done := 0
	var many := 0
	var unseen: PackedStringArray = []       # the clock on the wall ends a tour: say what it never got to
	var all := regions()
	for k in all.size():
		var q: Array = all[(k + r.dice.seed - 1) % all.size()]
		if r.late():
			unseen.append(q[0])
			continue
		await r.set_down(q[1])
		r.map = RobotMap.new()
		var t0 := Time.get_ticks_msec()
		r.map.measure(r.walker.body, [q[1]], q[2])
		r.until += Time.get_ticks_msec() - t0              # looking round costs no playing time
		var goals: Array = r.map.rooms() if part == "houses" else r.map.stairs() if part == "stairs" else r.map.doorways()
		print("ROBOT sees %s: %d places to stand on, %d %s (%d ms)" % [q[0], r.map.net.get_point_count(), goals.size(), part, Time.get_ticks_msec() - t0])
		if part == "houses":
			_promised(q)
		many += goals.size()
		done += await _all(part, goals)
	return "%d of %d" % [done, many] + ("" if done == many else ", %d never reached" % (many - done)) + ("" if unseen.is_empty() else ", not looked at at all: " + ", ".join(unseen))


## Rooms of the plan that no feet can reach.
func _promised(q: Array) -> void:
	for p: Array in r.night.ground.places:
		var at := KvShelters.world(p[5], r.plan)
		if (q[2] as AABB).has_point(at + Vector3.UP * 0.5) and r.map.near(at, 1.6) < 0:
			r.fault("no way", at, "shelter %s: nobody can walk into it" % p[0])


func _all(part: String, goals: Array) -> int:
	var done := 0
	var left := goals.duplicate()
	while not left.is_empty() and not r.late():
		var here: Vector3 = r.feet()
		var best := 0
		var least := INF
		for i in left.size():
			var p: Vector3 = left[i] if left[i] is Vector3 else left[i][0]
			var d := Vector2(p.x - here.x, p.z - here.z).length() + 6.0 * absf(p.y - here.y)
			if d < least:
				least = d
				best = i
		var g: Variant = left[best]
		left.remove_at(best)
		var to: Vector3 = g if g is Vector3 else g[0]
		r.doing = "(%.1f, %.1f, %.1f)" % [to.x, to.y, to.z]
		var said: String = await r.walk_to(to)
		if said != "":                       # carried there, so that one fault doesn't hide the next
			if said == "no way":
				r.fault("note", to, "not from here on foot")
			await r.set_down(to)
		if part == "stairs":
			for end: int in [1, 0, 1]:
				said = await r.walk_to(g[end])
				if said == "no way":
					r.fault("no way", r.feet(), "down or up this stair again")
				if said != "":
					await r.set_down(g[end])
		elif part == "doors":
			await _round(to, g[1])
		done += 1
	r.doing = ""
	return done


## Stops in the doorway, looks all round with the thumb, and goes on through it and back.
func _round(at: Vector3, way: Vector3) -> void:
	r.stop()
	await r.wait(0.3)
	var from: float = r.walker.eye.yaw
	for q in 4:
		var to := from + TAU * (q + 1) / 4.0
		for i in 40:
			if r.turn_to(to) < 0.06:
				break
			await r.tick()
	r.hands.up(RobotHands.LOOK)
	for s: float in [1.0, -1.0, 0.0]:
		var i: int = r.map.near(at + way * s, 0.5)
		if i >= 0:
			var said: String = await r.walk_to(r.map.net.get_point_position(i))
			if said != "":
				return
