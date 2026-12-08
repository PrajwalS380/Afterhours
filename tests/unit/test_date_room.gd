extends "res://tests/test_case.gd"
## B-35 app side (DATE-004): the shared date room — same card on both phones, turns, hidden answers, ending.


class Api:
	extends "res://tests/unit/test_dates.gd".FakeApi
	var room := {"date_id": "d1", "state": "waiting", "present": {"me": true, "them": false}, "round": 0, "turn": "me",
		"card": {"id": 1, "deck": 1, "type": "this_or_that", "text": "Chai or coffee?", "options": ["Chai", "coffee"]},
		"answers": {"me": null, "them": null}}

	func date_room_join(id: String) -> Dictionary:
		calls.append(["join", id])
		return {"ok": true, "data": room.duplicate(true)}

	func date_room_next(id: String) -> Dictionary:
		calls.append(["next", id])
		room.round += 1
		room.turn = "them"
		room.card = {"id": 2, "deck": 1, "type": "question", "text": "Best street food in your city?"}
		room.answers = {"me": null, "them": null}
		return {"ok": true, "data": room.duplicate(true)}

	func date_room_answer(id: String, choice: int) -> Dictionary:
		calls.append(["answer", choice])
		room.answers = {"me": choice, "them": "hidden"}
		return {"ok": true, "data": room.duplicate(true)}


func _texts(n: Node, cls: String) -> Array:
	return n.find_children("*", cls, true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()) \
		.map(func(c: Node) -> String: return c.text)


func _open(api: Api) -> DatesScreen:
	var s := DatesScreen.new()
	s.api = api
	s.room_poll_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await s.open_date(api.dates[0])
	await get_tree().process_frame
	return s


func test_waiting_then_live_with_hidden_answers() -> void:
	var api := Api.new()
	var s := await _open(api)
	assert_true(_texts(s, "Label").has("Waiting for nova to join…"), str(_texts(s, "Label")))
	assert_false(_texts(s, "Button").has("Chai"), "no answering before both are here")
	assert_true(_texts(s, "Button").has("End date"), "End date always visible")
	api.room.state = "live"
	api.room.present.them = true
	await s.refresh_room()
	await get_tree().process_frame
	assert_true(_texts(s, "Label").has("Your turn: go to the next card, or skip this one."))
	await s.answer(0)
	await get_tree().process_frame
	assert_true(_texts(s, "Label").has("You: Chai · nova: still choosing"), "theirs stays hidden until both answered")
	api.room.answers = {"me": 0, "them": 1}
	await s.refresh_room()
	await get_tree().process_frame
	assert_true(_texts(s, "Label").has("You: Chai · nova: coffee"), "both shown at once")
	s.free()


func test_turns_pass_and_ended_room() -> void:
	var api := Api.new()
	api.room.state = "live"
	api.room.present.them = true
	var s := await _open(api)
	await s.next_card()
	await get_tree().process_frame
	assert_true(_texts(s, "Label").has("Best street food in your city?"))
	assert_true(_texts(s, "Label").has("nova picks the next card."))
	assert_false(_texts(s, "Button").has("Next card"), "not my turn")
	api.room = {"date_id": "d1", "state": "ended", "ended_reason": "ended", "present": {"me": true, "them": false}, "round": 1}
	await s.refresh_room()
	await get_tree().process_frame
	assert_true(_texts(s, "Label").has("This date has ended."))
	assert_true(_texts(s, "Button").has("Back to dates"))
	assert_false(_texts(s, "Button").has("End date"))
	s.free()


func test_room_status_texts() -> void:
	assert_eq(DatesScreen.room_status({"state": "ended", "ended_reason": "empty"}, "nova"), "Nobody was here for a while, so the date ended.")
	assert_eq(DatesScreen.room_status({"state": "waiting", "present": {"them": true}}, "nova"), "Reconnecting…")
