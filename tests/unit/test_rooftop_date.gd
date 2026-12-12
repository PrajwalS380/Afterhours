extends "res://tests/test_case.gd"
## DATE-002 (D-1060): the rooftop date — the roof itself, sitting on the bench, the partner's spot from the server,
## End date on screen at all times, and leaving when the date ends.


class Api:
	extends "res://tests/unit/test_date_room.gd".Api
	var moves: Array = []
	var them_at: Variant = null

	func date_room_move(id: String, spot: Dictionary) -> Dictionary:
		moves.append(spot.duplicate())
		var r: Dictionary = room.duplicate(true)
		if them_at != null:
			r["them_at"] = them_at
		return {"ok": true, "data": r}

	func date_room_space(id: String, let_close: bool) -> Dictionary:
		calls.append(["space", let_close])
		room["let_close"] = {"me": let_close, "them": room.get("let_close", {}).get("them", false)}
		return {"ok": true, "data": room.duplicate(true)}


func _open(api: Api) -> RooftopDate:
	var d := RooftopDate.new()
	d.api = api
	d.date = api.dates[0]
	d.send_every = 0.0
	d.leave_to = ""
	add_child(d)
	await get_tree().physics_frame
	await get_tree().process_frame
	return d


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(c: Node) -> bool:
		return not c.is_queued_for_deletion() and c.is_visible_in_tree()).map(func(c: Button) -> String: return c.text)


func test_roof_has_bench_for_two_and_few_lights() -> void:
	var root := Node3D.new()
	add_child(root)
	RooftopDate.build_world(root)
	var seats := root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.is_in_group(PlayerBody.SEAT_GROUP))
	assert_eq(seats.size(), 2, "one bench, two seats")
	var omni := root.find_children("*", "OmniLight3D", true, false).size()
	assert_true(omni <= 8, "mobile renderer limit: %d omni lights" % omni)
	# The parapet keeps you on the roof: a ray at chest height out past the edge hits it.
	await get_tree().physics_frame
	var space := root.get_world_3d().direct_space_state
	for dir in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(0, 0.8, 0), dir * 20.0 + Vector3(0, 0.8, 0))
		assert_false(space.intersect_ray(q).is_empty(), "parapet on side %s" % dir)
	root.free()


func test_partner_appears_and_end_date_always_on_screen() -> void:
	var api := Api.new()
	api.room.state = "live"
	api.room.present.them = true
	var d := await _open(api)
	assert_false(d.partner.visible, "not here yet")
	assert_true(_buttons(d).has("End date") and _buttons(d).has("End & block") and _buttons(d).has("End & report"))
	assert_false(_buttons(d).has("Fire"), "no combat buttons on a date")
	api.them_at = {"x": -1.0, "z": 2.0, "yaw": 0.5, "pose": "stand", "emote": "wave"}
	await d.sync()
	assert_true(d.partner.visible)
	assert_true(d.partner.global_position.distance_to(Vector3(-1, 0, 2)) < 0.01, "first update snaps")
	await get_tree().process_frame
	assert_eq(d.partner.emote, "wave")
	assert_eq(api.moves.size(), 2, "my spot went up on every sync")
	assert_eq(str(api.moves[-1].pose), "stand")
	d.open_chat()
	await get_tree().process_frame
	assert_true(_buttons(d).has("End date"), "still there with the chat open")
	d.free()


func test_sit_on_bench_and_stand_with_stick() -> void:
	var api := Api.new()
	var d := await _open(api)
	d.player.global_position = Vector3(0.5, 0.0, -2.9)   # in front of the right seat
	for i in 3:
		await get_tree().physics_frame
	assert_true(d.near_free_seat())
	d.sit_or_stand()
	for i in 3:
		await get_tree().physics_frame
	assert_true(d.player.seated, "sat down")
	await get_tree().process_frame
	assert_true(_buttons(d).has("Stand up"), "the button follows: %s" % str(_buttons(d)))
	assert_true(d.player.global_position.distance_to(Vector3(0.55, d.player.global_position.y, -4.05)) < 0.05, "on the seat")
	await d.sync()
	assert_eq(str(api.moves[-1].pose), "sit")
	d.emote("laugh")
	assert_eq(d.player.emote, "laugh")
	d.emote("dance")
	assert_eq(d.player.emote, "laugh", "unknown emotes ignored")
	d.touch.move = Vector2(0, 1)
	for i in 3:
		await get_tree().physics_frame
	assert_false(d.player.seated, "pushing the stick stands you up")
	d.free()


func test_ending_the_date() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	await d.end_date({}, true)
	assert_eq(api.calls[-1][0], "end")
	assert_true(d._left)
	d.free()
	var api2 := Api.new()
	var d2 := await _open(api2)
	api2.room = {"date_id": "d1", "state": "ended", "ended_reason": "ended", "present": {"me": true, "them": false}, "round": 1}
	await d2.sync()
	await get_tree().process_frame
	assert_true(_buttons(d2).has("Back"), "only Back once it's over")
	assert_false(_buttons(d2).has("End date"))
	d2.free()


func test_personal_space_on_by_default() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	api.them_at = {"x": 3.0, "z": 0.0, "yaw": 0.0, "pose": "stand", "emote": ""}
	await d.sync()
	assert_eq(d.player.keep_out_of, [d.partner], "their boundary applies to me")
	d.player.global_position = Vector3(0.0, 0.0, 0.0)
	d.controller.yaw = -PI / 2.0      # face +X, straight at them
	d.touch.move = Vector2(0, 1)
	var closest := 99.0
	for i in 90:
		await get_tree().physics_frame
		closest = minf(closest, Vector2(d.player.global_position.x - 3.0, d.player.global_position.z).length())
	assert_true(closest >= PlayerBody.PERSONAL_SPACE_M - 0.01, "walking straight at them never gets inside 1 m: %.2f" % closest)
	assert_true(d.player.global_position.x > 1.5, "I can still walk up to them and around them")
	d.touch.move = Vector2.ZERO
	api.room["let_close"] = {"me": false, "them": true}
	await d.sync()
	assert_true(d.player.keep_out_of.is_empty(), "they let me come close")
	assert_false(d.lets_close(), "I haven't let them close")
	await d.toggle_space()
	assert_eq(api.calls[-1], ["space", true])
	assert_true(d.lets_close(), "now I let them close: %s" % d.room)
	await get_tree().process_frame
	assert_true(_buttons(d).has("Keep my space"), str(_buttons(d)))
	d.free()


func test_boundary_never_in_a_match() -> void:
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	assert_true(b.keep_out_of.is_empty(), "off unless a social scene sets it (AC4)")
	b.free()


func test_voice_is_my_own_switch_and_stops_when_leaving() -> void:
	var api := Api.new()
	var d := await _open(api)
	d.voice_audio = false
	assert_true(_buttons(d).has("Voice: off"), "off until I switch it on")
	assert_true(d.voice == null)
	await d.toggle_voice()
	assert_true(d.voice != null)
	assert_true(_buttons(d).has("Voice: on"))
	await d.toggle_voice()
	assert_true(d.voice == null)
	await d.toggle_voice()
	d.leave()
	assert_true(d.voice == null, "leaving the date stops voice")
	d.free()
