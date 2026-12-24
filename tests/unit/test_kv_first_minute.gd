extends "res://tests/test_case.gd"
## What playing by hand found in the first minute (D-1783): each mistake once, so that it never comes back.


func _night(wake := false) -> KvNight:
	await get_tree().process_frame
	for f: String in ["kv_corner", "kv", "kv_home"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_first_%s.json" % f))
	KvWake.wanted = wake
	var n := KvNight.new()
	n.corner.file = "user://test_first_kv_corner.json"
	n.case.book.file = "user://test_first_kv.json"
	n.home.file = "user://test_first_kv_home.json"
	get_tree().root.add_child(n)
	for i in 6:
		await get_tree().physics_frame
	return n


func test_never_only_black() -> void:
	var n: KvNight = await _night(true)
	n.wake.set_process(false)
	n.wake._go("ring")
	for i in 40:
		n.wake._process(1.0 / 30.0)
	assert_true(n.wake._glow > 0.9, "after a second the telephone gives light: some play without sound")
	n.free()


func test_own_eyes_in_the_small_room() -> void:
	var n: KvNight = await _night()
	var eye := n.walker.eye
	n.walker.place(n.lane.room.to_global(Vector3(6.4, 0.05, -2.0)), -PI / 2)
	for i in 40:
		await get_tree().process_frame
	assert_true(eye.own() and n.walker.look.from_eyes and n.walker.look.visible, "from the eyes, with a chest and feet and no head")
	assert_true(eye.global_position.distance_to(n.walker.look.bone_at("head")) < 0.4)
	eye.pitch = -0.86
	n.walker.screen.move = Vector2(0, 1)
	for i in 70:
		await get_tree().physics_frame
	n.walker.screen.move = Vector2.ZERO
	assert_true(n.lane.room.holds(n.walker.body.global_position), "the wall holds the body")
	assert_true(n.lane.room.holds(eye.global_position), "and the eyes")
	n.walker.place(Vector3(40.0, n.lane.plan.street(40.0) + 0.05, 0.0), 0.0)
	for i in 40:
		await get_tree().process_frame
	assert_true(not eye.own() and not n.walker.look.from_eyes and eye.inside == 0.0, "outside from behind the shoulder")
	assert_true(eye.global_position.distance_to(n.walker.look.bone_at("head")) > 1.0)
	n.free()


func test_the_board_comes_first() -> void:
	var n: KvNight = await _night()
	var c := n.case
	var ids := func() -> Array: return c.options().map(func(o: Dictionary) -> String: return str(o.id)).filter(func(i: String) -> bool: return not n.folk.people.has(i))
	for p: Vector3 in [Vector3(4.6, 0.05, -2.2), Vector3(6.6, 0.05, -2.4), Vector3(6.3, 0.05, -1.3)]:
		n.walker.place(n.lane.room.to_global(p), 0.0)
		assert_true(ids.call().all(func(i: String) -> bool: return i == "clue/c0"), "nothing else in the room before the board: %s" % [ids.call()])
	assert_eq(ids.call(), ["clue/c0"])
	n.walker.eye.yaw = 2.0
	c.find("c0")
	assert_true(n.walker._to_s > 0.0, "you look at what you found")
	assert_true(c.say._age <= -1.0, "first the thing, then its card")
	assert_eq(ids.call(), ["watch"], "then the watch")
	c.seen_past = true
	assert_true(ids.call().size() > 1, "then everything else")
	n.free()
