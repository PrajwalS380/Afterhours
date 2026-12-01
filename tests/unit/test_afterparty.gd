extends "res://tests/test_case.gd"
## Afterparty room (CON-001/002, B-19 client) against a fake server.

const NOVA := "11111111-1111-1111-1111-111111111111"
const KITE := "33333333-3333-3333-3333-333333333333"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var open := true
	var reactions: Array = []

	func _room() -> Dictionary:
		return {"ok": true, "data": {"match_id": "m1", "open": open, "closes_at": int(Time.get_unix_time_from_system() * 1000.0) + 150000,
			"members": [{"user_id": BackendService.user_id, "username": "me"}, {"user_id": NOVA, "username": "nova"},
				{"user_id": KITE, "username": "kite"}], "reactions": reactions,
			"emotes": ["gg", "wave", "thanks"]}}

	func afterparty_join(match_id: String) -> Dictionary:
		calls.append(["join", match_id])
		return _room()

	func afterparty_get(match_id: String) -> Dictionary:
		return _room()

	func afterparty_react(match_id: String, emote: String, to := "") -> Dictionary:
		calls.append(["react", emote, to])
		if emote == "nope":
			return {"ok": false, "error": "Pick one of the emotes."}
		reactions.append({"from": BackendService.user_id, "emote": emote, "to": to, "at": 1})
		return {"ok": true, "data": {"ok": true}}

	func afterparty_leave(match_id: String) -> Dictionary:
		calls.append(["leave", match_id])
		return {"ok": true, "data": {"ok": true}}

	func connection_request(target: String, match_id := "") -> Dictionary:
		calls.append(["connect", target, match_id])
		return {"ok": true, "data": {"ok": true, "connected": false}}

	func vouch_give(target: String, match_id: String, category: String) -> Dictionary:
		calls.append(["vouch", target, category])
		return {"ok": true, "data": {"ok": true}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _open(api: FakeApi) -> AfterpartyScreen:
	var s := AfterpartyScreen.new()
	s.api = api
	s.match_id = "m1"
	s.poll_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_reaction_lines_in_words() -> void:
	var room := {"members": [{"user_id": "a", "username": "nova"}, {"user_id": "b", "username": "kite"}],
		"reactions": [{"from": "a", "emote": "gg"}, {"from": "b", "emote": "thanks", "to": "me"}, {"from": "me", "emote": "wave", "to": "a"}]}
	assert_eq(AfterpartyScreen.reaction_lines(room, "me"), ["You to nova: Wave", "kite to you: Thanks", "nova: GG"])


func test_join_shows_people_and_reacts() -> void:
	var api := FakeApi.new()
	var s := await _open(api)
	assert_eq(api.calls[0], ["join", "m1"])
	var labels := _labels(s)
	assert_true(labels.has("nova") and labels.has("kite"))
	assert_false(labels.has("me"), "you aren't listed as someone else")
	await s.react("gg", "")
	assert_true(_labels(s).has("You: GG"))
	await s.react("nope", "")
	assert_eq(s._message.text, "Pick one of the emotes.")
	s.queue_free()


func test_connect_vouch_and_leave() -> void:
	var api := FakeApi.new()
	var s := await _open(api)
	await s.connect_to(NOVA)
	assert_true(api.calls.has(["connect", NOVA, "m1"]))
	assert_eq(s._message.text, "Request sent.")
	await s.vouch(KITE, "respectful")
	assert_true(_labels(s).has("You vouched: Respectful"))
	await s.leave()
	assert_true(api.calls.has(["leave", "m1"]))
	s.queue_free()


func test_ended_room() -> void:
	var api := FakeApi.new()
	api.open = false
	var s := await _open(api)
	assert_eq(s._message.text, "This afterparty has ended. See you next match!")
	s.queue_free()
