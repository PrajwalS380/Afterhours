extends "res://tests/test_case.gd"
## Mountains made from a plan of ways (K-43): floors lie where the plan says, gaps can be jumped, walls climbed, and a body
## that goes as a player would comes up all three ways of each.

const DT := 1.0 / 30.0
const FLOORS := ["path", "ledge", "gully", "ridge", "snow", "ice", "cave"]


func _v(p: Array) -> Vector3:
	return Vector3(p[0], p[1], p[2])


func _hit(from: Vector3, to: Vector3) -> Dictionary:
	return get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## The snow lies over its crevasses, as at the beginning of a night.
func _lids(n: String, m: KvMountain) -> void:
	for i in KvCrevasse.all(n).size():
		m.add_child(KvCrevasse.make(n, i, m.body.collision_layer))


## Chapter 64: three ways at least, made of pieces, walls and gaps, none too steep to walk.
func test_the_plans_keep_the_rules_of_chapter_64() -> void:
	for n in KvMountain.names():
		var plan := KvMountain.plan(n)
		assert_true(plan.ways.size() >= 3, n)
		for w: String in plan.ways:
			var way: Array = plan.ways[w]
			var kinds := {}
			var hurdles := 0
			var piece := 0.0                      # m of the same kind
			for i in range(1, way.size()):
				var a := _v(way[i - 1])
				var b := _v(way[i])
				var flat := Vector2(b.x - a.x, b.z - a.z).length()
				kinds[way[i][4]] = true
				piece = flat + (piece if i > 1 and way[i][4] == way[i - 1][4] else 0.0)
				assert_true(piece <= 40.5, "%s %s %d: no piece longer than 40 m, %.0f of %s" % [n, w, i, piece, way[i][4]])
				if way[i][4] in FLOORS:
					assert_true(flat <= 2.02, "%s %s %d: a point every 2 m, %.2f" % [n, w, i, flat])
					assert_true(absf(b.y - a.y) <= flat * tan(deg_to_rad(31.5)) + 0.02, "%s %s %d: not too steep" % [n, w, i])
				elif way[i][4] == "jump":
					hurdles += 1
					assert_between(flat - 0.6, 2.0, 3.4, "%s %s %d: a gap one can jump" % [n, w, i])
				else:
					hurdles += 1
					assert_eq(way[i][4], "climb")
					assert_true(b.y - a.y <= 15.0, "%s %s %d: a wall of 6 to 15 m" % [n, w, i])
			assert_true(kinds.size() >= 4, "%s %s: made of pieces, %s" % [n, w, kinds.keys()])
			assert_true(hurdles >= 1, "%s %s" % [n, w])
			assert_near(_v(way[-1]).distance_to(_v(plan.goal)), 0.0, 0.1, "%s %s ends at the goal" % [n, w])


## What the ticket allows: 500 by 500 m, 220 m high, and light enough for a phone.
func test_they_are_big_and_light() -> void:
	for n in KvMountain.names():
		var faces := 0
		var least := 0
		var bytes := 0
		var box := AABB()
		for i in KvMountain.SIDE * KvMountain.SIDE:
			var path := KvMountain.tile(n, i)
			assert_true(ResourceLoader.exists(path), path)
			var m: ArrayMesh = load(path)
			box = m.get_aabb() if i == 0 else box.merge(m.get_aabb())
			faces += m.surface_get_array_index_len(0) / 3
			bytes += FileAccess.get_file_as_bytes(path).size()
			var less: Array = m.get("_surfaces")[0].get("lods", [])          # [how wrong, faces, how wrong, faces]
			assert_eq(less.size(), 4, "%s has two coarser steps" % path)
			least += less[-1].size() / (2 if m.surface_get_array_len(0) <= 65536 else 4) / 3
		print("  %s: %d faces near, %d far, %.2f MB, %s" % [n, faces, least, bytes / 1048576.0, box])
		assert_true(faces <= 150000)
		assert_true(least < faces * 0.35, "far away it costs a third at most")
		assert_true(bytes < 3 * 1048576)
		assert_true(box.size.x > 495.0 and box.size.z > 495.0 and box.end.y > 205.0 and box.end.y < 232.0, str(box))


func test_floors_walls_and_gaps_are_where_the_plan_says() -> void:
	for n in KvMountain.names():
		var m := KvMountain.make(n)
		add_child(m)
		_lids(n, m)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var plan := KvMountain.plan(n)
		var bad: Array[String] = []
		var worst := 0.0
		for w: String in plan.ways:
			var way: Array = plan.ways[w]
			for i in range(1, way.size()):
				var a := _v(way[i - 1])
				var b := _v(way[i])
				var side := Vector3(-(b - a).z, 0, (b - a).x).normalized() * maxf(minf(way[i][3], way[i - 1][3]) - 0.25, 0.0)
				var half := a.lerp(b, 0.5)
				if way[i][4] == "jump":
					var r := _hit(half + Vector3.UP * 0.7, half + Vector3.DOWN * 2.5)
					if not r.is_empty() or KvMountain.floor_at(n, half.x, half.y, half.z) != INF:
						bad.append("%s %d %s: the gap is closed" % [w, i, half])
					continue
				if not way[i][4] in FLOORS:
					continue
				for k: float in [-0.9, 0.0, 0.9]:
					var p := half + side * k
					var should := KvMountain.floor_at(n, p.x, p.y, p.z)
					if should == INF:
						continue                  # its edge has broken off beside a gap
					var r := _hit(p + Vector3.UP * 0.7, p + Vector3.DOWN * 1.5)
					var off := INF if r.is_empty() else absf(r.position.y - should)
					worst = maxf(worst, off if off < 9.0 else 0.0)
					if off > 0.04:
						bad.append("%s %d (%.1f %.1f %.1f) side %.1f: %.2f" % [w, i, p.x, p.y, p.z, k, off])
				if not _hit(half + Vector3.UP * 0.2, half + Vector3.UP * 1.85).is_empty():
					bad.append("%s %d %s: no room for a head" % [w, i, half])
		for c: Dictionary in plan.climbs:
			var foot := Vector3(c.foot[0], c.foot[1], c.foot[2])
			var head := Vector3(c.head[0], c.head[1], c.head[2])
			var out := Vector3(c.out[0], 0, c.out[1])
			var many := int((head.y - foot.y) / 1.1)
			for i in range(1, many):
				var p := foot.lerp(head, float(i) / many)
				if _hit(p + out * 0.45, p - out * 0.5).is_empty():
					bad.append("%s climb at %s: no wall for a hand" % [c.way, p])
				var s := PhysicsShapeQueryParameters3D.new()
				s.shape = SphereShape3D.new()
				s.shape.radius = 0.24
				s.transform.origin = p + out * 0.42
				if not get_viewport().world_3d.direct_space_state.intersect_shape(s, 1).is_empty():
					bad.append("%s climb at %s: something stands in the way" % [c.way, p])
		for t in bad.slice(0, 16):
			print("  ", n, " ", t)
		assert_eq(bad.size(), 0, "%s: worst floor %.3f m" % [n, worst])
		m.queue_free()
		await get_tree().physics_frame


## A body walks each way as a player would. Where it climbs it is set to the next place: climbing is the Lead's (S-17).
## One test for each way: a mountain takes minutes, more so since nobody runs uphill as on the flat (D-1868).
func test_a_body_goes_up_the_bears_mountain_long() -> void:
	await _goes_up("bear", "long")


func test_a_body_goes_up_the_bears_mountain_steep() -> void:
	await _goes_up("bear", "steep")


func test_a_body_goes_up_the_bears_mountain_inside() -> void:
	await _goes_up("bear", "inside")


func test_a_body_goes_up_the_needle_long() -> void:
	await _goes_up("needle", "long")


func test_a_body_goes_up_the_needle_steep() -> void:
	await _goes_up("needle", "steep")


func test_a_body_goes_up_the_needle_inside() -> void:
	await _goes_up("needle", "inside")


func _goes_up(name_: String, only: String) -> void:
	for n: String in [name_]:
		var m := KvMountain.make(n, 1 | 1 << (KvWalker.FEET_LAYER - 1))
		add_child(m)
		_lids(n, m)
		var walker := KvWalker.new()
		add_child(walker)
		walker.set_physics_process(false)
		walker.set_process(false)
		assert_eq(KvMountain.plan(n).ways.size(), 3, n + " has three ways, and each has its test")
		for w: String in [only]:
			var way: Array = KvMountain.plan(n).ways[w]
			await get_tree().physics_frame
			walker.place(_v(way[0]) + Vector3.UP * 0.05, 0.0)
			walker.body.velocity = Vector3.ZERO
			var ticks := 0
			var climbs := 0.0
			var next := 1
			var stuck := 0
			while next < way.size() and stuck < 150:
				var p: Array = way[next]
				if p[4] == "climb":
					climbs += absf(p[1] - way[next - 1][1]) / 0.9 + 0.8
					walker.place(_v(p) + Vector3.UP * 0.05, 0.0)
					await get_tree().physics_frame
					next += 1
					continue
				var me := walker.body.global_position
				var to := Vector2(p[0] - me.x, p[2] - me.z)
				if to.length() < 0.5 and absf(me.y - p[1]) < 0.8:
					next += 1
					stuck = 0
					continue
				walker.body.pace.breath = 1.0
				var c := InputCommand.new()
				c.move = Vector2(0, 1)
				c.yaw = atan2(-to.x, -to.y)
				c.buttons |= InputCommand.Flag.SPRINT
				if p[4] == "jump":
					var a := _v(way[next - 1])
					if Vector2(me.x - a.x, me.z - a.z).length() > 0.05 and Vector2(p[0] - a.x, p[2] - a.z).normalized().dot(Vector2(me.x - a.x, me.z - a.z)) > 0.05 and walker.body.is_on_floor():
						c.buttons |= InputCommand.Flag.JUMP
				walker.body.apply_command(c, DT)
				await get_tree().physics_frame
				ticks += 1
				stuck += 1
			assert_eq(next, way.size(), "%s %s: it got to %s, wanted %s" % [n, w, walker.body.global_position, way[mini(next, way.size() - 1)]])
			print("  %s, %s: %.0f s of running and %.0f s of climbing" % [n, w, ticks * DT, climbs])
		walker.queue_free()
		m.queue_free()
		await get_tree().physics_frame


## Under the snow it is open: too wide to step over, narrow enough to jump, deep, and whoever falls in walks out at one end.
func test_a_crevasse_opens_and_lets_one_out_again() -> void:
	for n in KvMountain.names():
		var m := KvMountain.make(n, 1 | 1 << (KvWalker.FEET_LAYER - 1))
		add_child(m)
		assert_true(KvCrevasse.all(n).size() >= 2, n)
		var walker := KvWalker.new()
		add_child(walker)
		walker.set_physics_process(false)
		walker.set_process(false)
		for i in KvCrevasse.all(n).size():
			var q: Dictionary = KvCrevasse.all(n)[i]
			var c := KvCrevasse.make(n, i, m.body.collision_layer)
			m.add_child(c)
			var mid := _v(q.mid)
			await get_tree().physics_frame
			await get_tree().physics_frame
			var top := _hit(mid + Vector3.UP * 1.5, mid + Vector3.DOWN * 9.0)
			assert_near(top.position.y, KvMountain.floor_at(n, mid.x, mid.y, mid.z), 0.08, "%s %d: snow like the rest" % [n, i])
			assert_true(KvCrevasse.along(n, i, mid) != INF)
			var row: Array = q.rim[q.rim.size() / 2]
			assert_between(float(row[1]) + float(row[2]), 1.8, 3.4, "%s %d: one can jump it" % [n, i])
			c.stand(KvCrevasse.SINKS - 0.1)
			await get_tree().physics_frame
			assert_false(_hit(mid + Vector3.UP * 1.5, mid + Vector3.DOWN * 1.0).is_empty(), "it still holds while it sinks")
			c.stand(KvCrevasse.SINKS + 0.1)
			await get_tree().physics_frame
			await get_tree().physics_frame
			var low := _hit(mid + Vector3.UP * 1.5, mid + Vector3.DOWN * 9.0)
			assert_true(low.is_empty() or low.position.y < mid.y - 2.0, "%s %d: it's deep" % [n, i])
			walker.place(mid + Vector3.DOWN * 0.5, 0.0)
			walker.body.velocity = Vector3.ZERO
			var on := Vector3(q.on[0], 0, q.on[1])
			var out := false
			for t in 300:
				var k := InputCommand.new()
				var me := walker.body.global_position
				var to := mid + on * (float(q.long) + 2.0) - me
				k.yaw = atan2(-to.x, -to.z)
				k.move = Vector2(0, 1)
				walker.body.apply_command(k, DT)
				await get_tree().physics_frame
				if (me - mid).dot(on) > float(q.long) - 0.5:
					out = true
					break
			assert_true(out, "%s %d: out again, got to %s from %s" % [n, i, walker.body.global_position, mid])
			c.queue_free()
		walker.queue_free()
		m.queue_free()
		await get_tree().physics_frame
