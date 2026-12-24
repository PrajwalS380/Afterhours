extends "res://tests/test_case.gd"
## Doors that open for people (D-1827). Before, everybody walked through shut ones.


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _lane(dressed: bool) -> KvLane:
	await _tree().process_frame
	var l := KvLane.new()
	l.dressed = dressed
	l.lamps = false
	_tree().root.add_child(l)
	return l


func _body() -> PlayerBody:
	var b: PlayerBody = KvWalker.PlayerScene.instantiate()
	b.pace = KvPace.new()
	_tree().root.add_child(b)
	return b


func test_every_way_out_has_its_leaf_and_nobody_goes_through_a_shut_one() -> void:
	KvRuinSounds.wait()
	var lane := await _lane(true)
	assert_eq(lane.doors.all.size(), 16, "leaves")
	for id: String in ["N3", "N6", "S4", "S6"]:
		assert_true(lane.doors.front(id) != null and lane.doors.front(id).leaf != null, "the front of " + id)
	var b := _body()
	for d in lane.doors.all:
		if d.frame.origin.y > 5.5:            # the galleries above: the same leaves
			continue
		for side: float in [-1.0, 1.0]:
			d.open = 0.0
			d.hold = 0.0
			d.angle = 0.0
			var run := side * d.inside > 0.0
			var from := d.frame * Vector3(d.wide * 0.5, 0.06, 1.7 * side)
			var way := d.frame.basis.z * -side
			b.global_position = from
			b.velocity = Vector3.ZERO
			var least := 1.0
			var turned := 0.0
			for i in (45 if run else 80):
				var c := InputCommand.new()
				c.yaw = atan2(-way.x, -way.z)
				c.move = Vector2(0, 1.0)
				c.buttons = InputCommand.Flag.SPRINT if run else 0
				b.apply_command(c, 1.0 / 30.0)
				await _tree().physics_frame
				var p := d.frame.affine_inverse() * b.global_position
				if absf(p.z) < 0.3:
					least = minf(least, d.open)
					turned = d.angle
			assert_true(least > 0.55, "%s to %s from %d: open %.2f when somebody stands in it" % [d.house, d.to, side, least])
			if turned != 0.0:                 # the end of the leaf goes away from them
				assert_true((Basis(Vector3.UP, turned) * Vector3.RIGHT).z * side < 0.0, "%s to %s: it opens away" % [d.house, d.to])
	b.global_position = Vector3(60, 60, 0)
	for i in 30 * 4:
		await _tree().physics_frame
	for d in lane.doors.all:
		assert_true(d.shut() and absf(d.angle) < 0.001, "%s to %s fell shut again" % [d.house, d.to])
	b.free()
	lane.free()


## The server has no pictures, but the same doors: and a shut one hides you.
func test_a_shut_door_hides_and_a_burst_one_does_not() -> void:
	var lane := await _lane(false)
	assert_eq(lane.doors.all.size(), 16, "the same on the server")
	var d := lane.doors.front("N6")
	assert_true(d.leaf == null, "nothing drawn")
	await _tree().physics_frame
	await _tree().physics_frame
	var space := lane.get_world_3d().direct_space_state
	var clear := func(mask: int) -> bool:
		return space.intersect_ray(PhysicsRayQueryParameters3D.create(d.frame * Vector3(0.4, 1.4, 1.2), d.frame * Vector3(0.4, 1.4, -1.2), mask)).is_empty()
	assert_false(clear.call(1 | KvDoors.LAYER), "shut: no look goes through")
	assert_true(clear.call(1), "a bullet does, and a body")
	lane.doors.burst("N6")
	await _tree().physics_frame
	await _tree().physics_frame
	assert_true(clear.call(1 | KvDoors.LAYER), "the storm took it")
	lane.free()
