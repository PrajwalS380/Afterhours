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
