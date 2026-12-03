extends "res://tests/test_case.gd"
## CON-003: the rematch vote in the Afterparty and queueing the agreed rematch.


class Api:
	extends "res://tests/unit/test_afterparty.gd".FakeApi
	var rematch: Variant = null
	var votes: Array = []

	func afterparty_get(match_id: String) -> Dictionary:
		var r: Dictionary = super.afterparty_get(match_id)
		r.data["rematch"] = rematch
		return r

	func afterparty_join(match_id: String) -> Dictionary:
		var r: Dictionary = super.afterparty_join(match_id)
		r.data["rematch"] = rematch
		return r

	func afterparty_rematch(match_id: String, yes: bool) -> Dictionary:
		votes.append(yes)
		var ends := int(Time.get_unix_time_from_system() * 1000.0) + 50000
		rematch = {"yes": 2 if yes else 1, "needed": 2, "ends_at": ends, "my_vote": yes, "result": "requeued" if yes else ""}
		return {"ok": true, "data": {"ok": true, "rematch": rematch}}


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _open(api: Api) -> AfterpartyScreen:
	var s := AfterpartyScreen.new()
	s.api = api
	s.match_id = "m1"
	s.mode = "clue_hunt"
	s.poll_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_vote_in_progress_shows_the_count() -> void:
	var api := Api.new()
	api.rematch = {"yes": 1, "needed": 2, "ends_at": int(Time.get_unix_time_from_system() * 1000.0) + 40000, "my_vote": null, "result": ""}
	var s := await _open(api)
	assert_true(_labels(s).any(func(t: String) -> bool: return t.begins_with("Rematch vote: 1 of 2 yes needed")), str(_labels(s)))
	assert_true(_buttons(s).has("Vote yes") and _buttons(s).has("Vote no"))
	await s.vote_rematch(false)
	await get_tree().process_frame
	assert_eq(api.votes, [false])
	assert_true(_buttons(s).has("Vote yes") and not _buttons(s).has("Vote no"), "can change to yes")
	s.free()


func test_agreed_rematch_queues_the_same_mode() -> void:
	var api := Api.new()
	var s := await _open(api)
	assert_true(_buttons(s).has("Vote rematch"))
	await s.vote_rematch(true)
	await get_tree().process_frame
	assert_true(_buttons(s).has("Queue the rematch"), "majority reached")
	var asked := [false]
	s.rematch_requested.connect(func() -> void: asked[0] = true)
	s.queue_rematch()
	assert_true(asked[0])
	assert_eq(AfterpartyScreen.requeue_mode, "clue_hunt", "the lobby queues the same mode")
	AfterpartyScreen.requeue_mode = ""
	s.free()


func test_failed_vote() -> void:
	var api := Api.new()
	api.rematch = {"yes": 1, "needed": 2, "ends_at": 0, "my_vote": true, "result": "failed"}
	var s := await _open(api)
	assert_true(_labels(s).has("No rematch this time: not enough yes votes in time."), "AC4 / tie")
	assert_false(_buttons(s).has("Queue the rematch"))
	s.free()
