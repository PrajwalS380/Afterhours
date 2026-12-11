extends "res://tests/test_case.gd"
## DATE-006 (D-1063): the Night market, Beach bonfire and Ferris wheel date spots, plus the rooftop — each builds,
## has two seats people can actually sit on, keeps you inside, stays under the light budget, and matches the
## server's walkable areas. The ride turns with the clock.


func _build(id: String) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	DateSpots.build(root, id)
	return root


func _seats(root: Node) -> Array:
	return root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.is_in_group(PlayerBody.SEAT_GROUP))


func test_every_spot_builds_within_budget() -> void:
	for id in DateSpots.INFO:
		var root := _build(id)
		var seats := _seats(root)
		assert_eq(seats.size(), 2, "%s: two seats" % id)
		var a: Vector3 = seats[0].global_position
		var b: Vector3 = seats[1].global_position
		assert_true(Vector2(a.x - b.x, a.z - b.z).length() >= PlayerBody.PERSONAL_SPACE_M,
			"%s: you can sit side by side without breaking personal space" % id)
		var h := DateSpots.half(id)
		for s: Node3D in seats:
			assert_true(absf(s.global_position.x) <= h.x and absf(s.global_position.z) <= h.y, "%s: seats inside the area" % id)
		for i in 2:
			var p := DateSpots.spawn(id, i)
			assert_true(absf(p.x) <= h.x and absf(p.z) <= h.y, "%s: spawn inside" % id)
		var omni := root.find_children("*", "OmniLight3D", true, false).size()
		assert_true(omni <= 8, "%s: %d omni lights (mobile limit 8)" % [id, omni])
		await get_tree().physics_frame
		var space := root.get_world_3d().direct_space_state
		for dir in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			var from := Vector3(0, 1.0, 0)
			var reach := (h.x if dir.x != 0 else h.y) + 1.0
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * reach)
			assert_false(space.intersect_ray(q).is_empty(), "%s: closed in on side %s" % [id, dir])
		root.free()


func test_walkable_areas_match_the_server() -> void:
	var ts := FileAccess.get_file_as_string("res://server/src/social/date_room.ts")
	assert_true(ts.contains("SPOT_HALF"), "server file readable")
	for id in ["night_market", "bonfire", "ferris_wheel"]:
		var h := DateSpots.half(id)
		var re := RegEx.create_from_string(id + ": \\[([0-9.]+), ([0-9.]+)\\]")
		var m := re.search(ts)
		assert_true(m != null, id)
		if m:
			assert_eq(Vector2(float(m.get_string(1)), float(m.get_string(2))), h, "%s: phone and server agree" % id)


func test_sit_at_each_new_spot() -> void:
	for id in ["night_market", "bonfire", "ferris_wheel"]:
		var api = load("res://tests/unit/test_rooftop_date.gd").Api.new()
		var d := RooftopDate.new()
		d.api = api
		d.date = {"date_id": "d1", "spot": id, "with": {"user_id": "x", "username": "nova"}}
		d.send_every = 0.0
		d.leave_to = ""
		add_child(d)
		await get_tree().physics_frame
		assert_eq(d.spot, id)
		var seat: Node3D = d.seats[0]
		var fwd := -seat.global_basis.z
		d.player.global_position = seat.global_position + fwd * 0.4
		for i in 3:
			await get_tree().physics_frame
		d.sit_or_stand()
		for i in 3:
			await get_tree().physics_frame
		assert_true(d.player.seated, "%s: sat down" % id)
		assert_true(d.player.global_position.distance_to(seat.global_position) < 0.2, "%s: on the seat" % id)
		assert_true(d._end_bar.is_visible_in_tree(), "%s: End date on screen (AC2)" % id)
		d.free()


func test_ferris_wheel_turns_with_the_clock() -> void:
	var root := _build("ferris_wheel")
	var ride := root.get_node("Outside")
	ride.ride_to(0.0)
	assert_true(absf(ride.height()) < 0.01, "starts at the bottom")
	ride.ride_to(ride.TURN_S * 0.5)
	assert_true(absf(ride.height() - 2.0 * ride.radius) < 0.01, "half a turn: the top")
	ride.ride_to(ride.TURN_S * 0.25)
	assert_true(absf(ride.height() - ride.radius) < 0.01)
	assert_true(absf(ride.wheel.rotation.z - PI / 2) < 0.001, "the wheel turns too")
	# The rim always meets the cabin's arm: the rim point at the ride's angle sits right above the cabin (x 0, the
	# hanger 1.2 m over the 2.2 m roof, D-1190).
	var rim: Vector3 = ride.wheel.global_transform * Vector3(0, -ride.radius, 0)
	assert_true(Vector2(rim.x, rim.y).distance_to(Vector2(0, 3.4)) < 0.01, "rim at the cabin's arm: %s" % rim)
	root.free()


func test_invite_picks_a_spot() -> void:
	assert_eq(DateSpots.valid("bonfire"), "bonfire")
	assert_eq(DateSpots.valid("moon"), "rooftop")
	assert_eq(DateSpots.label("ferris_wheel"), "Ferris wheel")
	assert_eq(MemoryBookScreen.entry_text({"type": "date", "data": {"first": true, "spot": "night_market"}}), "First date on the night market")
