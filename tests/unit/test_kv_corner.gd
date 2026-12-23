extends "res://tests/test_case.gd"
## The dry corner (piece 18): rest, claim, wake up there.


func _night() -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	return n


func test_sit_down_get_dry_and_it_is_yours() -> void:
	DirAccess.remove_absolute("user://test_kv_corner.json")
	var n: KvNight = await _night()
	assert_eq(n.corner.places.size(), 2, "behind the tank and in the back court")
	assert_true(n.corner.options().is_empty(), "not in your room")
	var c: Dictionary = n.corner.places.filter(func(p: Dictionary) -> bool: return str(p.id).begins_with("godown"))[0]
	n.walker.place(c.at + Vector3(0, 0.05, 0), 0.0)
	n.walker.needs.wet = 60.0
	n.walker.needs.warmth = 50.0
	for i in 20:
		await get_tree().physics_frame
	assert_true(n.walker.surroundings().roof > 0.5, "there's a roof above it")
	for q: Dictionary in n.corner.places:
		var ray := PhysicsRayQueryParameters3D.create(q.at + Vector3(0, 1, 0), q.at + Vector3(0, 6, 0), 1)
		assert_true(not n.get_world_3d().direct_space_state.intersect_ray(ray).is_empty(), "%s: rain can't get in" % q.id)
	assert_eq(n.corner.options().size(), 1, "the button offers to sit")
	var before := n.minute
	n.corner.sit(c.id)
	for i in 150:
		n.walker.screen.move = Vector2.ZERO
		await get_tree().physics_frame
	assert_true(n.walker.look.sit > 0.95, "sits")
	assert_true(n.minute - before > 0.5, "the night goes on faster: %.2f" % (n.minute - before))
	assert_true(n.walker.needs.wet < 58.0 and n.walker.needs.warmth > 50.0, "dry and warm: %s" % n.walker.needs.save())
	assert_eq(n.corner.mine, c.id)
	n.walker.screen.move = Vector2(0, 1)
	for i in 4:
		await get_tree().physics_frame
	assert_eq(n.corner.sitting, "", "the thumb gets you up")
	assert_eq(n.corner.next_night().get("id", ""), c.id, "you wake there")
	n.free()
	n = await _night()
	assert_eq([n.corner.mine, n.corner.nights], [c.id, 1], "after closing the game too")
	assert_true(n.corner.next_night().is_empty(), "slept at home: you wake at home")
	n.corner.sit(c.id)
	n.corner.next_night()
	assert_eq(n.corner.nights, 2, "a claim")
	n.free()


func test_a_damaged_file_or_an_unknown_place_is_no_corner() -> void:
	for s: String in ["{", "[]", '{"mine": "nowhere", "nights": 4}', '{"mine": 7, "nights": "x"}']:
		FileAccess.open("user://test_kv_corner.json", FileAccess.WRITE).store_string(s)
		var n: KvNight = await _night()
		assert_eq(n.corner.mine, "", s)
		n.free()
	DirAccess.remove_absolute("user://test_kv_corner.json")
