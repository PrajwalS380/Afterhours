extends "res://tests/test_case.gd"
## Evidence board screen (SYS-M5): text helpers, ops sent to board.ts, proposal and vote flow, read-only cases.


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var board := {"case_id": "k1", "rev": 1, "status": "open", "of": 4, "attempts_left": 3, "wait_for_match": false,
		"sheet": {"title": "Pier 4", "story": "Someone broke in.", "slots": [
			{"id": "WHO", "label": "Who", "candidates": [{"id": "s1", "name": "Ravi"}, {"id": "s2", "name": "Meena"}]},
			{"id": "WHERE", "label": "Where", "candidates": [{"id": "p1", "name": "Gate"}]}]},
		"cards": [{"clueId": "c1", "kind": "phone", "text": "Call at 2 AM", "secured_by": {"username": "nova"}, "x": 10, "y": 20},
			{"clueId": "c2", "kind": "key", "text": "Gate key out", "secured_by": null, "x": 300, "y": 20}],
		"lines": [], "notes": [], "strikes": {}, "proposal": null}

	func board_get(_c: String) -> Dictionary:
		calls.append(["get"])
		return {"ok": true, "data": board.duplicate(true)}

	func board_update(_c: String, ops: Array) -> Dictionary:
		calls.append(["update", ops])
		board.rev += 1
		return {"ok": true, "data": board.duplicate(true)}

	var solo_result := {}                ## set: a solo player's proposal is the accusation (SYS-M5)

	func board_propose(_c: String, answer: Dictionary) -> Dictionary:
		calls.append(["propose", answer])
		if not solo_result.is_empty():
			var done: Dictionary = board.duplicate(true)
			done["result"] = solo_result
			return {"ok": true, "data": done}
		board.proposal = {"id": "pr1", "by": {"username": "You"}, "answer": answer, "votes": {}}
		return {"ok": true, "data": board.duplicate(true)}

	func board_vote(_c: String, id: String, yes: bool) -> Dictionary:
		calls.append(["vote", id, yes])
		board.proposal = null
		var out: Dictionary = board.duplicate(true)
		out["result"] = {"status": "open", "right": 1, "of": 2}
		return {"ok": true, "data": out}


func _open() -> Array:
	var api := FakeApi.new()
	var s := EvidenceBoardScreen.new()
	s.api = api
	s.case_id = "k1"
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return [s, api]


func test_status_and_footer_text() -> void:
	assert_eq(EvidenceBoardScreen.status_line({"cards": [1, 2], "of": 4, "attempts_left": 3}), "2 of 4 clues · 3 attempts left")
	assert_eq(EvidenceBoardScreen.status_line({"cards": [], "of": 4, "attempts_left": 2, "wait_for_match": true}),
		"0 of 4 clues · 2 attempts left · next try after your next Clue Hunt match")
	assert_eq(EvidenceBoardScreen.status_line({"status": "solved"}), "Solved")
	assert_eq(EvidenceBoardScreen.card_footer({"kind": "phone", "secured_by": {"username": "nova"}}), "Phone · secured by nova")
	assert_eq(EvidenceBoardScreen.card_footer({"kind": "key", "secured_by": null}), "Key")


func test_answer_needs_every_slot() -> void:
	var sheet := {"slots": [{"id": "WHO"}, {"id": "WHERE"}]}
	assert_eq(EvidenceBoardScreen.answer_from(sheet, {"WHO": "s1"}), {})
	assert_eq(EvidenceBoardScreen.answer_from(sheet, {"WHO": "s1", "WHERE": "p1"}), {"WHO": "s1", "WHERE": "p1"})


func test_cards_and_ops() -> void:
	var got := await _open()
	var s: EvidenceBoardScreen = got[0]
	var api: FakeApi = got[1]
	assert_eq(s._layer.get_children().filter(func(n): return n.name.begins_with("card_")).size(), 2, "secured clues are cards")
	await s.move_card("c1", Vector2(5000, -3))
	assert_eq(api.calls.back(), ["update", [{"op": "move", "clue_id": "c1", "x": 4000, "y": 0}]], "clamped like the server")
	await s.add_line("c1", "c2", "time")
	assert_eq(api.calls.back()[1][0], {"op": "line_add", "a": "c1", "b": "c2", "label": "time"})
	var n := api.calls.size()
	await s.add_line("c1", "c1", "time")
	await s.add_line("c1", "c2", "made_up")
	assert_eq(api.calls.size(), n, "no line to itself or with an unknown label")
	await s.add_note("  " + "x".repeat(200))
	assert_eq(str(api.calls.back()[1][0].text).length(), EvidenceBoardScreen.NOTE_LEN)
	await s.strike("WHO", "s2", true)
	assert_eq(api.calls.back()[1][0], {"op": "strike", "slot": "WHO", "candidate": "s2", "on": true})
	s.queue_free()


func test_propose_then_vote() -> void:
	var got := await _open()
	var s: EvidenceBoardScreen = got[0]
	var api: FakeApi = got[1]
	s.picks = {"WHO": "s1"}
	await s.propose()
	assert_false(api.calls.any(func(c): return c[0] == "propose"), "not until every row has a pick")
	s.picks["WHERE"] = "p1"
	await s.propose()
	assert_eq(api.calls.back(), ["propose", {"WHO": "s1", "WHERE": "p1"}])
	assert_true(s.board.proposal is Dictionary)
	await s.vote(true)
	assert_eq(api.calls.back(), ["vote", "pr1", true])
	assert_true(s._message.text.contains("1 of 2 right"), s._message.text)
	s.queue_free()


func test_closed_case_is_read_only() -> void:
	var api := FakeApi.new()
	api.board.status = "closed"
	api.board["answer"] = {"WHO": "s2", "WHERE": "p1"}
	api.board["missed"] = [{"text": "A torn ticket"}]
	var s := EvidenceBoardScreen.new()
	s.api = api
	s.case_id = "k1"
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(s.read_only())
	var texts: Array = s._side.get_children().filter(func(n): return n is Label).map(func(l): return l.text)
	assert_true(texts.has("Who: Meena"), str(texts))
	assert_true(texts.has("A torn ticket"))
	assert_false(s._side.get_children().any(func(n): return n is Button and n.text == "Propose accusation"))
	s.queue_free()


func test_solo_proposal_shows_the_accusation_result() -> void:
	var got := await _open()
	var s: EvidenceBoardScreen = got[0]
	var api: FakeApi = got[1]
	s.picks = {"WHO": "s1", "WHERE": "p1"}
	api.solo_result = {"status": "open", "right": 1, "of": 2, "wait_for_match": true}
	await s.propose()
	assert_true(s._message.text.contains("1 of 2 right"), "solo: the proposal was the accusation (L-5)")
	assert_true(s._message.text.contains("another Clue Hunt"))
	api.solo_result = {"status": "closed", "of": 2}
	await s.propose()
	assert_true(s._message.text.contains("Out of tries"))
	s.queue_free()
