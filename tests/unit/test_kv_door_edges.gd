extends "res://tests/test_case.gd"
## Who runs close along a wall with deep doors in it doesn't stop at their edges (K-66): along the merchant's gallery and inside
## along the same wall, both ways, pressing against it.


func test_one_slides_past_every_door() -> void:
	await get_tree().process_frame
	var lane := KvLane.new()
	lane.quarter = true
	lane.bare = true
	lane.lamps = false
	get_tree().root.add_child(lane)
	await get_tree().physics_frame
	var t: Dictionary = KvTowns.all().filter(func(q: Dictionary) -> bool: return q.id == "T3")[0]
	var all := []
	for way: float in [-1.0, 1.0]:
		for lean: float in [5.0, 15.0, 30.0]:             # degrees towards the wall
			var b: PlayerBody = KvWalker.PlayerScene.instantiate()
			b.pace = KvPace.new()
			b.ways = KvWays.of(lane.plan)
			lane.add_child(b)
			b.collision_mask &= ~b.collision_layer
			b.global_position = (t.at as Transform3D) * Vector3(8.5 - way * 7.3, 4.05, 0.45)
			var to: Vector3 = (t.at as Transform3D).basis * Vector3(way * cos(deg_to_rad(lean)), 0, -sin(deg_to_rad(lean)))
			all.append({"b": b, "yaw": atan2(-to.x, -to.z), "way": way, "lean": lean, "held": 0, "most": 0, "was": b.global_position})
	for i in 150:
		await get_tree().physics_frame
		for q: Dictionary in all:
			var c := InputCommand.new()
			c.tick = i
			c.yaw = q.yaw
			c.move = Vector2(0, 1)
			q.b.apply_command(c, 1.0 / 30.0)
			var at: Vector3 = (t.at as Transform3D).affine_inverse() * q.b.global_position
			var on: bool = absf(at.x - 8.5) < 7.0 and at.z > -0.55      # who went in through a door is on his way
			q.held = q.held + 1 if on and i > 10 and q.b.global_position.distance_to(q.was) < 0.02 else 0
			q.most = maxi(q.most, q.held)
			q.was = q.b.global_position
	for q: Dictionary in all:
		var at: Vector3 = (t.at as Transform3D).affine_inverse() * q.b.global_position
		assert_true(q.most < 6, "way %d, %d degrees into the wall: stood for %d pictures, now at %s" % [q.way, q.lean, q.most, at])
	lane.queue_free()
	await get_tree().process_frame
