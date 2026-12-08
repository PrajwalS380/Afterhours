extends "res://tests/test_case.gd"
## DATE-007 (D-1065): gentle paired emotes on dates — only when both switched on, stop at once when either switches
## off, the hands reach towards the partner's side, and the poses are never anything but gentle.


class Api:
	extends "res://tests/unit/test_rooftop_date.gd".Api
	var mine := false
	var theirs := false

	func date_room_gentle(id: String, on: bool) -> Dictionary:
		calls.append(["gentle", on])
		mine = on
		room["gentle"] = {"me": mine, "on": mine and theirs}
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


func _shown(d: Node, name: String) -> bool:
	var n := d.find_child(name, true, false) as Control
	return n != null and n.is_visible_in_tree()


func test_needs_both_and_stops_at_once() -> void:
	var api := Api.new()
	api.room.state = "live"
	var d := await _open(api)
	api.them_at = {"x": 1.0, "z": 3.0, "yaw": 0.0, "pose": "stand", "emote": ""}
	await d.sync()
	d.gentle_emote("hold_hands")
	assert_eq(d.player.emote, "", "off by default")
	assert_false(_shown(d, "GentleRow"))
	await d.toggle_gentle()
	assert_eq(api.calls[-1], ["gentle", true])
	assert_true(d.gentle_mine())
	assert_false(d.gentle_on(), "only me so far")
	assert_true(d._status.text.begins_with("Gentle interactions are on for you."), d._status.text)
	d.gentle_emote("hold_hands")
	assert_eq(d.player.emote, "", "still needs both")
	api.theirs = true
	api.room["gentle"] = {"me": true, "on": true}
	await d.sync()
	await get_tree().process_frame
	assert_true(_shown(d, "GentleRow"), "both on: the gentle buttons appear")
	d.player.global_position = Vector3(0.0, 0.0, 3.0)
	d.gentle_emote("hold_hands")
	assert_eq(d.player.emote, "hold_hands")
	await d.sync()
	assert_eq(str(api.moves[-1].emote), "hold_hands", "sent to the server")
	api.room["gentle"] = {"me": true, "on": false}   # they switched off
	await d.sync()
	assert_eq(d.player.emote, "", "stops at once (AC2)")
	await get_tree().process_frame
	assert_false(_shown(d, "GentleRow"))
	d.free()


func test_lets_go_when_apart_and_lean_needs_a_seat() -> void:
	var api := Api.new()
	api.room.state = "live"
	api.room["gentle"] = {"me": true, "on": true}
	var d := await _open(api)
	api.them_at = {"x": 1.0, "z": 3.0, "yaw": 0.0, "pose": "stand", "emote": ""}
	await d.sync()
	d.player.global_position = Vector3(0.0, 0.0, 3.0)
	d.gentle_emote("lean")
	assert_eq(d.player.emote, "", "lean only when sitting")
	d.gentle_emote("hold_hands")
	await get_tree().process_frame
	assert_eq(d.player.emote, "hold_hands")
	d.player.global_position = Vector3(-4.0, 0.0, 3.0)
	d.partner.global_position = Vector3(1.0, 0.0, 3.0)
	await get_tree().process_frame
	assert_eq(d.player.emote, "", "too far apart: hands let go")
	d.free()


func test_hand_reaches_to_the_partner_side() -> void:
	var h := StandInHuman.new()
	add_child(h)
	h.emote = "hold_hands"
	h.reach_side = 1.0
	for i in 30:
		await get_tree().process_frame
	assert_true(float(h._cur.arm_out_r) > 0.4, "right arm out towards a partner on my right")
	assert_true(absf(float(h._cur.arm_out_l)) < 0.05)
	h.reach_side = -1.0
	for i in 30:
		await get_tree().process_frame
	assert_true(float(h._cur.arm_out_l) < -0.4, "left arm when they're on my left")
	h.free()


func test_only_gentle_emotes() -> void:
	assert_eq(RooftopDate.GENTLE.keys(), ["hold_hands", "lean", "high_five"], "the full list; nothing else pairs (AC3)")
