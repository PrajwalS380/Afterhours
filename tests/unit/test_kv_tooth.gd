extends "res://tests/test_case.gd"
## The rock of level 25, made again (K-42, contracts/mountain.md): three ways whose floors are where the plan says, gaps one can
## jump, walls one can climb, pieces that break by the clock.

const DT := 1.0 / 30.0


func _world() -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	body.collision_layer = 1 | 1 << (KvWalker.FEET_LAYER - 1)
	root.add_child(body)
	return {"root": root, "tooth": KvTooth.put(body)}


func _v(p: Dictionary) -> Vector3:
	return Vector3(p.x, p.y, p.z)


func _hit(from: Vector3, to: Vector3) -> Dictionary:
	return get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


func test_the_plan_says_all_that_the_contract_asks_for() -> void:
	var plan := KvTooth.plan()
	for n: String in ["ledges", "masts", "chimney"]:
		var w: Array = plan.ways[n]
		for i in range(1, w.size()):
			var a := _v(w[i - 1])
			var b := _v(w[i])
			var flat := Vector2(b.x - a.x, b.z - a.z).length()
			assert_true(w[i].kind in ["walk", "jump", "climb", "mast", "inside", "crawl"], w[i].kind)
			if w[i].kind in ["walk", "inside", "crawl"]:
				assert_true(flat <= 2.01, "%s %d: every 2 m, %.2f" % [n, i, flat])
				assert_true(absf(b.y - a.y) <= flat * tan(deg_to_rad(30.0)), "%s %d not too steep" % [n, i])
			assert_true(w[i].breaks_at >= w[i - 1].breaks_at or w[i].breaks_at >= 80.0)
		assert_near(w[-1].y, plan.top, 0.01, n + " ends on the top")
		assert_true(Vector2(w[-1].x, w[-1].z).length() < plan.flat)
	# two of them come up at places far from each other
	var on := func(n: String) -> float:
		for p: Dictionary in plan.ways[n]:
			if Vector2(p.x, p.z).length() < 5.8 and p.y > 27.0:
				return Vector2(p.x, p.z).angle()
		return 0.0
	assert_true(absf(angle_difference(on.call("ledges"), on.call("masts"))) > deg_to_rad(90.0), "%.2f %.2f" % [on.call("ledges"), on.call("masts")])
	assert_true(plan.sleepers.size() == 6)


## How far a point is from the floor that the plan's sum gives there.
func _off(at: Vector3) -> float:
	return minf(absf(at.y - KvTooth.floor_at(at.x, at.y, at.z)), absf(at.y - KvTooth.wreck_floor(at, 0.0)))


## A ray down finds the floor within 4 cm, in the middle and beside it, and there is room for a head.
func test_floors_are_where_the_plan_says() -> void:
	var w := _world()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var worst := 0.0
	var bad: Array[String] = []
	var stones := KvTooth.low_things(Vector3.ZERO)
	for n: String in KvTooth.plan().ways:
		var way: Array = KvTooth.plan().ways[n]
		for i in range(1, way.size()):
			if not way[i].kind in ["walk", "inside", "crawl"]:
				continue
			var a := _v(way[i - 1])
			var b := _v(way[i])
			var side := Vector3(-(b - a).z, 0, (b - a).x).normalized() * maxf(minf(way[i].half, way[i - 1].half) - 0.25, 0.0)
			for k: float in [-0.9, 0.0, 0.9]:
				var p := a.lerp(b, 0.5) + side * k
				if k != 0.0 and stones.any(func(o: Array) -> bool: return absf(o[1] - p.y) < 1.0 and (o[0] as Rect2).has_point(Vector2(p.x, p.z))):
					continue                         # a boulder stands beside the way there
				var r := _hit(p + Vector3.UP * 0.7, p + Vector3.DOWN * 1.5)
				var off := INF if r.is_empty() else _off(r.position)
				worst = maxf(worst, off if off < 9.0 else 0.0)
				if off > 0.04 and not (absf(k) > 0.1 and way[i].half < 0.5):
					bad.append("%s %d (%.1f %.1f %.1f) side %.1f: %.2f" % [n, i, p.x, p.y, p.z, k, off])
			var tall := 0.85 if way[i].kind == "crawl" else 1.85
			var m := a.lerp(b, 0.5)
			if not _hit(m + Vector3.UP * 0.2, m + Vector3.UP * tall).is_empty():
				bad.append("%s %d (%.1f %.1f %.1f): no room for a head" % [n, i, m.x, m.y, m.z])
			# in the middle the sum says what the plan says
			if way[i].breaks_at != 118.0 and way[i].kind != "mast":
				assert_near(KvTooth.floor_at(b.x, b.y, b.z), b.y, 0.05, "%s %d" % [n, i])
	for t in bad.slice(0, 24):
		print("  ", t)
	assert_eq(bad.size(), 0, "worst %.3f m" % worst)
	w.root.queue_free()
	await get_tree().physics_frame


## Hands find a wall behind every climb, and nothing hangs in the way of the body.
func test_what_is_climbed_is_there() -> void:
	var w := _world()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for c: Dictionary in KvTooth.plan().climbs:
		var a := Vector3(c.foot[0], c.foot[1], c.foot[2])
		var b := Vector3(c.head[0], c.head[1], c.head[2])
		var out := Vector3(c.out[0], 0, c.out[1])
		var many := maxi(3, int((b.y - a.y) / 1.1))
		var walls := 0
		for i in range(1, many):
			var p := a.lerp(b, float(i) / many)
			walls += 0 if _hit(p + out * 0.5, p - out * 0.6).is_empty() else 1
			var free := p + out * 0.42
			var s := PhysicsShapeQueryParameters3D.new()
			s.shape = SphereShape3D.new()
			s.shape.radius = 0.24
			s.transform.origin = free
			s.collision_mask = 1
			var stops := get_viewport().world_3d.direct_space_state.intersect_shape(s, 1)
			assert_true(stops.is_empty() or c.name == "fallen_mast", "%s: something stands in the way at %s" % [c.name, free])
		if c.name in ["chimney", "pins", "main_mast"]:
			assert_eq(walls, many - 1, c.name + ": a wall all the way up")
	w.root.queue_free()
	await get_tree().physics_frame


## A body walks each way as a player would. Where it climbs it is set to the next place: climbing is the Lead's (S-17).
func test_a_body_goes_up_all_three_ways() -> void:
	var w := _world()
	var walker := KvWalker.new()
	w.root.add_child(walker)
	walker.set_physics_process(false)
	walker.set_process(false)
	for n: String in KvTooth.plan().ways:
		var way: Array = KvTooth.plan().ways[n]
		await get_tree().physics_frame
		walker.place(_v(way[0]) + Vector3.UP * 0.05, 0.0)
		walker.body.velocity = Vector3.ZERO
		walker.body.pace.breath = 1.0
		var ticks := 0
		var climbs := 0.0
		var next := 1
		var stuck := 0
		while next < way.size() and stuck < 150:
			var p: Dictionary = way[next]
			if p.kind in ["climb", "mast"]:
				climbs += absf(p.y - way[next - 1].y) / 0.9 + 0.8
				walker.place(_v(p) + Vector3.UP * 0.05, 0.0)
				await get_tree().physics_frame
				next += 1
				continue
			var me := walker.body.global_position
			var to := Vector2(p.x - me.x, p.z - me.z)
			if to.length() < (0.45 if p.half > 0.5 else 0.3) and absf(me.y - p.y) < 0.8:
				next += 1
				stuck = 0
				continue
			var c := InputCommand.new()
			c.move = Vector2(0, 1)
			c.yaw = atan2(-to.x, -to.y)
			if p.kind == "jump":
				c.buttons |= InputCommand.Flag.SPRINT
				var a := _v(way[next - 1])
				var gone := Vector2(me.x - a.x, me.z - a.z).length()
				if gone > float(way[next - 1].half) - 0.25 and walker.body.is_on_floor():
					c.buttons |= InputCommand.Flag.JUMP
			if p.kind == "crawl" and walker.body.stance != PlayerBody.Stance.PRONE:
				walker.body._set_stance(PlayerBody.Stance.PRONE)
			elif p.kind != "crawl" and walker.body.stance == PlayerBody.Stance.PRONE:
				walker.body._set_stance(PlayerBody.Stance.STAND)      # as soon as there's room
			walker.body.apply_command(c, DT)
			if p.kind == "jump" and OS.has_environment("KV_TRACE"):
				print(next, " ", walker.body.global_position, " ", walker.body.velocity, " ", walker.body.is_on_floor())
			await get_tree().physics_frame
			ticks += 1
			stuck += 1
		var at := walker.body.global_position
		assert_eq(next, way.size(), "%s: it got to %s, wanted %s" % [n, at, way[mini(next, way.size() - 1)]])
		print("  %s: %.0f s on foot and %.0f s of climbing" % [n, ticks * DT, climbs])
	w.root.queue_free()
	await get_tree().physics_frame


func test_pieces_break_by_the_clock_alone() -> void:
	assert_eq(KvTooth.state("piece_ledge", 70.0), "rest")
	assert_eq(KvTooth.state("piece_ledge", 78.0), "warns")
	assert_eq(KvTooth.state("piece_ledge", 81.0), "falls")
	assert_eq(KvTooth.state("piece_wreck", 110.0), "rest")
	assert_eq(KvTooth.state("piece_wreck", 116.0), "warns")
	assert_eq(KvTooth.state("piece_wreck", 130.0), "gone")
	var a := KvTooth.wreck_at(99.0).origin
	assert_near(a.distance_to(KvTooth.wreck_at(104.0).origin), 6.0, 0.1, "it slides 6 m")
	assert_eq(KvTooth.wreck_at(110.0), KvTooth.wreck_at(110.0))
	assert_true(KvTooth.wreck_at(121.0).origin.y < a.y - 30.0, "and falls into the sea")


func _roll(ball: PhysicsShapeQueryParameters3D, from: Vector3, way: Vector3) -> float:
	ball.transform.origin = from
	ball.motion = way
	return get_viewport().world_3d.direct_space_state.cast_motion(ball)[0]


func _gets_out(ball: PhysicsShapeQueryParameters3D, b: Vector3, at: Dictionary, out: Dictionary) -> bool:
	for high: float in [0.25, 0.6, 1.0, 1.4]:
		var from := b + Vector3.UP * high
		if _roll(ball, b + Vector3.UP * 0.22, Vector3.UP * (high - 0.22)) < 1.0:
			return false
		for i in 16:
			for far: float in [0.35, 0.7, 1.0]:
				var d := Vector3(cos(i * TAU / 16.0), 0, sin(i * TAU / 16.0)) * far
				if _roll(ball, from, d) < 1.0:
					break
				var to := from + d
				to.y -= 40.0 * _roll(ball, to, Vector3.DOWN * 40.0) + 0.17
				for k: Vector3i in out:
					if at.has(k) and (at[k] as Vector3).distance_squared_to(to) < 0.16:
						return true
	return false


## Nobody ends up inside the stone: from every place one can walk or fall to from a way, one comes to a way again or into the open sea.
## Felt out on the stone itself with a ball as thick as a body, every half metre.
func test_no_pit_without_a_way_out() -> void:
	var w := _world()
	w.tooth.stand(130.0)                       # the wreck and the ledge are gone: nothing covers a hole
	await get_tree().physics_frame
	await get_tree().physics_frame
	const G := 0.5
	const R := 0.24
	var ball := PhysicsShapeQueryParameters3D.new()
	ball.shape = SphereShape3D.new()
	ball.shape.radius = R
	ball.collision_mask = 1
	var key := func(p: Vector3) -> Vector3i: return Vector3i(roundi(p.x / G), roundi(p.y / 0.4), roundi(p.z / G))
	var at := {}
	var back := {}
	var good: Array[Vector3i] = []
	var todo: Array[Vector3i] = []
	for l: Array in KvTooth._stone():
		var n := ceili(l[0].distance_to(l[1]) / G) + 1
		for i in n:
			var m: Vector3 = (l[0] as Vector3).lerp(l[1], float(i) / n)
			m.x = roundf(m.x / G) * G
			m.z = roundf(m.z / G) * G
			var r := _hit(m + Vector3.UP * 0.8, m + Vector3.DOWN * 1.2)
			if not r.is_empty() and not at.has(key.call(r.position)):
				at[key.call(r.position)] = r.position
				todo.append(key.call(r.position))
				good.append(key.call(r.position))
	while not todo.is_empty():
		var k: Vector3i = todo.pop_back()
		var p: Vector3 = at[k]
		# the open sea: KvSurviveNight._sea_takes() from 1 m under its foot; under a roof of stone that would be a dry hole
		if absf(p.x) > 25.0 or absf(p.z) > 29.0 or p.y < -12.0 or p.y < -1.0 and _hit(p + Vector3.UP * 0.1, p + Vector3.UP * 60.0).is_empty():
			good.append(k)
			continue
		for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD, Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
			for high: float in [1.35, 0.95, 0.35]:       # onto a rock, over a step, or below a low roof
				var from := p + Vector3.UP * high
				ball.shape.radius = R - 0.05          # it lies between two walls and must still come out
				var low := p + Vector3.UP * (R + 0.03)
				if _roll(ball, low, from - low) < 1.0 or _roll(ball, from, d * G) < 1.0:
					continue
				ball.shape.radius = R
				var to := from + d * G
				to.y -= 40.0 * _roll(ball, to, Vector3.DOWN * 40.0) + R
				if to.y - p.y > 1.2 and to.y > -1.0:         # one pulls oneself up 1.35 m; in the water one floats
					continue
				var q: Vector3i = key.call(to)
				if not back.has(q):
					back[q] = []
				back[q].append(k)
				if not at.has(q):
					at[q] = to
					todo.append(q)
				break
	var out := {}
	for k in good:
		out[k] = true
	while not good.is_empty():
		for k: Vector3i in back.get(good.pop_back(), []):
			if not out.has(k):
				out[k] = true
				good.append(k)
	var bad: Array[Vector3] = []
	for k: Vector3i in at:
		if not out.has(k):
			bad.append(at[k])
	# a second, closer look at each: does somebody who tries every side get out of there?
	ball.shape.radius = 0.17
	var changed := true
	while changed:
		changed = false
		for b: Vector3 in bad.duplicate():
			if _gets_out(ball, b, at, out):
				bad.erase(b)
				out[key.call(b)] = true
				changed = true
	print("  %d places, %d without a way out" % [at.size(), bad.size()])
	for b in bad.slice(0, 60):
		print("  (%.1f %.1f %.1f)" % [b.x, b.y, b.z])
	assert_true(at.size() > 2000, "it went far")
	assert_eq(bad.size(), 0, "places inside the stone")
	w.root.queue_free()
	await get_tree().physics_frame


## The two holes the Lead's people fell into: the crack goes on behind the wall one climbs, and the wall beside the pins had an end.
func test_the_crack_and_the_pins_are_closed() -> void:
	var w := _world()
	await get_tree().physics_frame
	await get_tree().physics_frame
	for y: float in [1.6, 2.4, 3.6, 5.0]:
		for z: float in [0.0, 0.6, 1.2]:
			assert_true(not _hit(Vector3(4.6, y, z), Vector3(2.4, y, z)).is_empty(), "the crack is open at y %.1f z %.1f" % [y, z])
	for y: float in [14.8, 15.6, 16.6]:
		for z: float in [-12.8, -13.2]:
			assert_true(not _hit(Vector3(0.2, y, z), Vector3(2.2, y, z)).is_empty(), "beside the pins at y %.1f z %.1f" % [y, z])
	w.root.queue_free()
	await get_tree().physics_frame


## contracts/mountain.md: from each way one sees another one for half of the time, and nowhere one stands and is hit by nobody:
## from every step somebody on the rock or on the quay, 6 to 70 m away, has a free line to one's head or chest.
func test_people_on_the_ways_see_each_other() -> void:
	var w := _world()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var steps := {}
	var low := {}                                # where one lies: eyes and back are lower there
	for n: String in KvTooth.plan().ways:
		steps[n] = []
		for p: Dictionary in KvTooth.plan().ways[n]:
			if p.kind in ["walk", "inside", "crawl", "jump", "climb"]:
				if p.kind == "climb":             # they hang on the wall for seconds: that's part of the way
					var foot: Vector3 = steps[n][-1]
					for y in range(2, int(p.y - foot.y), 2):
						steps[n].append(foot + Vector3.UP * y)
				steps[n].append(_v(p))
				if p.kind == "crawl":
					low[_v(p)] = true
	var quay: Array[Vector3] = []
	var on := KvTooth.wreck_at(0.0)
	for q: Vector3 in [Vector3(0, 0.7, 9), Vector3(0, 0.7, 14), Vector3(0, 0.7, -16), Vector3(0, 3.1, 9), Vector3(0, 3.1, 14), Vector3(0, 3.1, -11), Vector3(0, 5.5, 14), Vector3(0, 5.5, -16)]:
		quay.append(on * q)                      # and whoever goes to the ends of its decks
	for i in 13:
		quay.append(Vector3(26.0, 0, -36.0 + i * 6.0))
		quay.append(Vector3(38.0, 0, -36.0 + i * 6.0))
	var sees := func(a: Vector3, b: Vector3, near: float) -> bool:
		if a.distance_to(b) < near or a.distance_to(b) > 70.0:
			return false
		for h: float in ([0.55, 0.3] if low.has(b) else [1.6, 1.1]):
			if _hit(a + Vector3.UP * (0.5 if low.has(a) else 1.55), b + Vector3.UP * h).is_empty():
				return true
		return false
	var hidden: Array[String] = []
	for n: String in steps:
		var many := 0
		for p: Vector3 in steps[n]:
			var other := false
			var any := false
			for m: String in steps:
				for q: Vector3 in steps[m]:
					if m != n and not other and p.distance_to(q) > 2.0 and sees.call(p, q, 2.0):
						other = true
					if not any and sees.call(q, p, 6.0):
						any = true
			for q in quay:
				any = any or sees.call(q, p, 6.0)
			many += int(other)
			if OS.has_environment("TRACE") and not other:
				var o := KvTooth.wreck_at(0.0).affine_inverse() * p
				print("  %s blind at (%.1f %.1f %.1f), on board (%.1f %.1f %.1f)" % [n, p.x, p.y, p.z, o.x, o.y, o.z])
			if not any:
				hidden.append("%s (%.1f %.1f %.1f)" % [n, p.x, p.y, p.z])
		print("  %s sees another way from %d of %d steps" % [n, many, steps[n].size()])
		assert_true(many * 2 >= steps[n].size(), "%s: %d of %d" % [n, many, steps[n].size()])
	for h in hidden:
		print("  hidden: ", h)
	assert_eq(hidden.size(), 0, "places nobody can hit")
	w.root.queue_free()
	await get_tree().physics_frame


## Hands hold something one sees: iron sticks out of the stone wherever one climbs it.
func test_pins_stick_out_of_the_stone() -> void:
	var w := _world()
	var look := KvToothLook.dress(w.tooth)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var v: PackedVector3Array = (w.tooth.get_node("pins") as MeshInstance3D).mesh.get_faces()
	for c: Dictionary in KvTooth.plan().climbs:
		if not c.name in ["chimney", "pins"]:
			continue
		var out := Vector3(c.out[0], 0, c.out[1])
		var seen := 0
		for y in int(c.head[1] - c.foot[1]):
			var at := Vector3(c.foot[0], c.foot[1] + y + 0.5, c.foot[2])
			for p in v:                              # its tip is free, before the wall
				if absf(p.y - at.y) < 0.5 and Vector2(p.x - at.x, p.z - at.z).length() < 0.45 and (p - at).dot(out) > 0.12 and not _hit(p + out * 0.8, p + out * 0.01):
					seen += 1
					break
		assert_true(seen >= int(c.head[1] - c.foot[1]) - 1, "%s: iron at %d of %d m" % [c.name, seen, int(c.head[1] - c.foot[1])])
	assert_true(look != null)
	w.root.queue_free()
	await get_tree().physics_frame


## Boulders to kneel behind at its foot and on its top (O-4): they stand on the floor, hide a crouched person, let a standing one
## shoot over them, and leave every way up free.
func test_boulders_hide_people_and_leave_the_ways_free() -> void:
	var w := _world()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_viewport().world_3d.direct_space_state
	var things := KvTooth.low_things(Vector3.ZERO)
	for i in 2:                              # at the foot: from somebody who shoots from the quay
		var r: Rect2 = things[i][0]
		assert_true(KvHiding.hides(space, Vector3(r.position.x - KvHiding.OFF, 0, r.get_center().y), Vector3(34, 1.5, r.get_center().y)), "boulder %d hides from the quay" % i)
	assert_eq(things.size(), KvTooth.BOULDERS.size())
	for i in things.size():
		var r: Rect2 = things[i][0]
		var c := r.get_center()
		var up: float = things[i][1]
		var hidden := 0
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var p := c + side * (r.size * 0.5 + Vector2.ONE * KvHiding.OFF)
			var eye := Vector3(c.x - side.x * 12.0, up + 1.5, c.y - side.y * 12.0)
			var at := Vector3(p.x, up, p.y)
			if KvHiding.hides(space, at, eye) and KvHiding._over(space, at, eye) and not _hit(at + Vector3.UP * 0.5, at + Vector3.DOWN * 0.3).is_empty():
				hidden += 1
		assert_true(hidden >= 1, "boulder %d hides from %d sides" % [i, hidden])
		var way := 9.0
		for l: Array in KvTooth._stone():
			if absf(l[0].y - up) < 1.2 or absf(l[1].y - up) < 1.2:
				var on := Geometry2D.get_closest_point_to_segment(c, Vector2(l[0].x, l[0].z), Vector2(l[1].x, l[1].z))
				way = minf(way, maxf(maxf(r.position.x - on.x, on.x - r.end.x), maxf(r.position.y - on.y, on.y - r.end.y)))
		assert_true(way > 0.55, "boulder %d leaves %.2f m beside the way" % [i, way])
	w.root.queue_free()
