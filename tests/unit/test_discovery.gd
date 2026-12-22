extends "res://tests/test_case.gd"
## Discovery modes (PRO-003, B-20 client) against a fake server.

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var mode := "just_play"

	func discovery_get() -> Dictionary:
		return {"ok": true, "data": {"mode": mode, "prefs": {}}}

	func discovery_set(m: String, prefs := {}) -> Dictionary:
		calls.append(["set", m])
		if m == "dating":
			return {"ok": false, "error": "Open to dating needs selfie verification, which is coming soon."}
		mode = m
		return {"ok": true, "data": {"ok": true, "mode": m}}

	func discovery_browse(m: String, cursor: Variant = null) -> Dictionary:
		calls.append(["browse", m, cursor])
		if cursor == null:
			return {"ok": true, "data": {"people": [{"user_id": NOVA, "username": "nova", "level": 7, "vibe": ["chill"],
				"favorite_mode": "last_call"}], "cursor": 10}}
		return {"ok": true, "data": {"people": [{"user_id": "x", "username": "kite", "level": 2, "vibe": []}], "cursor": null}}

	func connection_request(target: String, match_id := "") -> Dictionary:
		calls.append(["connect", target])
		return {"ok": true, "data": {"ok": true, "connected": false}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _open(api: FakeApi) -> DiscoveryScreen:
	var s := DiscoveryScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_person_line() -> void:
	assert_eq(DiscoveryScreen.person_line({"level": 7, "vibe": ["chill", "strategic"], "favorite_mode": "last_call"}),
		"Lv 7 · chill, strategic · likes LAST CALL")
	assert_eq(DiscoveryScreen.person_line({}), "Lv 1")


func test_just_play_lists_nobody() -> void:
	var api := FakeApi.new()
	var s := await _open(api)
	assert_true(_labels(s).has(DiscoveryScreen.mode_hint("just_play")))
	assert_false(api.calls.any(func(c: Array) -> bool: return c[0] == "browse"), "no browsing in Just play")
	s.queue_free()


func test_open_to_meet_browse_more_and_connect() -> void:
	var api := FakeApi.new()
	var s := await _open(api)
	await s.set_mode("friends")
	assert_true(_labels(s).has("nova"))
	await s.browse(true)
	assert_true(_labels(s).has("kite"))
	assert_eq(s.cursor, null)
	await s.connect_to(NOVA)
	assert_true(api.calls.has(["connect", NOVA]))
	assert_eq(s._message.text, "Request sent.")
	s.queue_free()


func test_dating_refusal_is_shown() -> void:
	var api := FakeApi.new()
	var s := await _open(api)
	s.rules_confirmed = true   # the SAF-014 rules step is tested in test_guidelines.gd
	await s.set_mode("dating")
	assert_eq(s._message.text, "Open to dating needs selfie verification, which is coming soon.")
	assert_eq(s.mode, "just_play")
	var verify := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Verify to use Dates")
	assert_eq(verify.size(), 1, "SAF-008: the way to the selfie check")
	s.queue_free()
