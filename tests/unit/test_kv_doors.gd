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
	assert_eq(lane.doors.all.size(), 18, "leaves")
	for id: String in ["N2", "N3", "N5", "N6", "S4", "S6"]:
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
					var end := Basis(Vector3.UP, d.angle) * Vector3(d.wide, 0, 0)
					var near := Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), Vector2.ZERO, Vector2(end.x, end.z))
					least = minf(least, near.distance_to(Vector2(p.x, p.z)))
					turned = d.angle
			assert_true(least > 0.20, "%s to %s from %d: the leaf is %.2f m from the middle of somebody in it" % [d.house, d.to, side, least])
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
	assert_eq(lane.doors.all.size(), 18, "the same on the server")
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


## A flat hand on the wood, on the side one comes from, and down again behind it (D-1836).
func test_a_hand_pushes_the_door() -> void:
	var lane := await _lane(true)
	var d := lane.doors.front("N6")
	var w := KvWalker.new()
	_tree().root.add_child(w)
	w.set_physics_process(false)
	w.set_process(false)
	var way := d.frame.basis.z * d.inside
	var near := INF
	var held := 0
	var at := Vector3.ZERO
	for i in 40:                             # walks in from the street
		at = d.frame * Vector3(d.wide * 0.5, 0.03, (-1.6 + i * 1.6 / 30.0) * d.inside)
		if i == 0:
			w.place(at, atan2(-way.x, -way.z))
		w.body.global_position = at
		w.body.velocity = way * 1.6
		await _tree().physics_frame
		lane.doors.hand(w.look, at, 1.0 / 30.0)
		w.look.move(1.0 / 30.0, at, atan2(way.x, way.z), way * 1.6)
		if w.look.push_k >= 1.0:
			held += 1
			near = minf(near, absf((d.frame.basis.inverse() * (w.look.bone_at("wrist_R") - w.look.push_at)).z))
	assert_true(held >= 3, "a moment on the wood: %d pictures" % held)
	var there := d.frame * Vector3(d.wide * 0.5, 0.03, 1.4 * d.inside)
	for i in 12:
		lane.doors.hand(w.look, there, 1.0 / 30.0)
	assert_eq(w.look.push_k, 0.0, "past it")
	w.free()
	lane.free()


## A hinged street door is always a real leaf: nobody walks through boards that are only painted there (D-2005).
func test_every_hinged_street_door_hangs_in_the_game() -> void:
	var plan := KvLanePlan.make()
	var n := 0
	for id: String in plan.told:
		for m: Dictionary in plan.told[id].get("marks", []):
			if m.mark.kind == "door" and m.mark.hinge != "slide" and str(m.mark.to).ends_with("/street"):
				n += 1
				assert_true(plan.told[id].get("doors", []).any(func(d: Dictionary) -> bool: return d.to == "street"), "%s has a leaf" % id)
	assert_true(n >= 5, "%d such doors" % n)
