extends "res://tests/test_case.gd"
## "People from this match" (Step 2.7) against a fake server: only this match, connect, vouch, results button.

const MATE := "11111111-1111-1111-1111-111111111111"
const FOE := "22222222-2222-2222-2222-222222222222"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var empty_times := 0

	func recently_played() -> Dictionary:
		calls.append(["recent"])
		if empty_times > 0:
			empty_times -= 1
			return {"ok": true, "data": {"players": []}}
		return {"ok": true, "data": {"players": [
			{"user_id": "11111111-1111-1111-1111-111111111111", "username": "nova", "role": "teammate", "match_id": "lc-7-abcd1234", "connected": false, "can_request": true},
			{"user_id": "22222222-2222-2222-2222-222222222222", "username": "moth", "role": "opponent", "match_id": "lc-7-abcd1234", "connected": true, "can_request": false},
			{"user_id": "33333333-3333-3333-3333-333333333333", "username": "old", "role": "teammate", "match_id": "lc-1-ffff0000", "connected": false, "can_request": true}]}}

	func connection_request(target: String, match_id := "") -> Dictionary:
		calls.append(["request", target, match_id])
		return {"ok": true, "data": {"ok": true}}

	func vouch_give(target: String, match_id: String, category: String) -> Dictionary:
		calls.append(["vouch", target, match_id, category])
		return {"ok": true, "data": {"ok": true}}


func _screen(api: FakeApi) -> AfterMatchScreen:
	var s := AfterMatchScreen.new()
	s.api = api
	s.match_id = "lc-7-abcd1234"
	s.retry_wait = 0.0
	add_child(s)
	await get_tree().process_frame
	return s


func test_only_people_from_this_match() -> void:
	var s := await _screen(FakeApi.new())
	assert_eq(s.players.map(func(p: Dictionary) -> String: return p.username), ["nova", "moth"])
	s.free()


func test_waits_for_the_report() -> void:
	var api := FakeApi.new()
	api.empty_times = 2
	var s := await _screen(api)
	await get_tree().process_frame
	assert_eq(s.players.size(), 2, "found once the report arrived")
	assert_eq(api.calls.filter(func(c: Array) -> bool: return c[0] == "recent").size(), 3)
	s.free()


func test_connect_and_vouch_carry_the_match() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	await s.connect_to(MATE)
	assert_true(api.calls.has(["request", MATE, "lc-7-abcd1234"]))
	await s.vouch(FOE, "respectful")
	assert_true(api.calls.has(["vouch", FOE, "lc-7-abcd1234", "respectful"]))
	assert_eq(s.vouched[FOE], "respectful")
	var texts := s.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has("You vouched: Respectful ✓"))
	s.free()


func test_results_button_only_online() -> void:
	var results := {"time": 900.0, "teams": [{"place": 1, "cash": 100, "members": [{"name": "You", "status": "Extracted",
		"kills": 1, "downs": 0, "revives": 0, "damage": 10, "cash": 100, "xp": {"total": 1, "extracted": 1, "cash": 0,
		"eliminations": 0, "revives": 0, "damage": 0}}]}]}
	for online in [false, true]:
		var r := ResultsScreen.new()
		r.show_people = online
		add_child(r)
		r.show_results(results, "You")
		var buttons := r.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
		assert_eq(buttons.has("People from this match"), online)
		r.free()
