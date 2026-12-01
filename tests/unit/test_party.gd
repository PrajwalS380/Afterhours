extends "res://tests/test_case.gd"
## Party screen + ready check (MM-004) and "Play again" (MM-005) against a fake server.

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var party := {}
	var invites: Array = []
	var partner_tapped := false

	func party_get() -> Dictionary:
		calls.append(["get"])
		return {"ok": true, "data": {"party": party if not party.is_empty() else null, "invites": invites}}

	func connection_list() -> Dictionary:
		return {"ok": true, "data": {"connections": [{"user_id": NOVA, "username": "nova"}]}}

	func recently_played() -> Dictionary:
		return {"ok": true, "data": {"players": [
			{"user_id": NOVA, "username": "nova", "role": "teammate", "match_id": "m"},
			{"user_id": "22222222-2222-2222-2222-222222222222", "username": "moth", "role": "opponent", "match_id": "m"},
			{"user_id": "33333333-3333-3333-3333-333333333333", "username": "kite", "role": "teammate", "match_id": "m"}]}}

	func party_invite(target: String) -> Dictionary:
		calls.append(["invite", target])
		return {"ok": true, "data": {"ok": true}}

	func party_accept(id: String) -> Dictionary:
		calls.append(["accept", id])
		invites = []
		party = {"id": "p", "max": 2, "members": [{"user_id": NOVA, "username": "nova", "ready": false},
			{"user_id": "me", "username": "me", "ready": false}]}
		return {"ok": true, "data": {"ok": true}}

	func party_decline(id: String) -> Dictionary:
		calls.append(["decline", id])
		return {"ok": true, "data": {"ok": true}}

	func party_ready(ready: bool) -> Dictionary:
		calls.append(["ready", ready])
		for m in party.members:
			m.ready = ready if m.user_id == "me" else true
		return {"ok": true, "data": {"ok": true}}

	func party_leave() -> Dictionary:
		calls.append(["leave"])
		party = {}
		return {"ok": true, "data": {"ok": true}}

	func play_again(target: String) -> Dictionary:
		calls.append(["play_again", target])
		return {"ok": true, "data": {"ok": true} if partner_tapped else {"waiting": true}}


func _party(api: FakeApi) -> PartyScreen:
	var s := PartyScreen.new()
	s.api = api
	s.poll_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func test_everyone_ready_needs_a_full_party() -> void:
	var one := {"max": 2, "members": [{"ready": true}]}
	assert_false(PartyScreen.everyone_ready(one), "alone isn't a party")
	assert_false(PartyScreen.everyone_ready({"max": 2, "members": [{"ready": true}, {"ready": false}]}))
	assert_true(PartyScreen.everyone_ready({"max": 2, "members": [{"ready": true}, {"ready": true}]}))
	assert_false(PartyScreen.everyone_ready({}))


func test_invite_list_is_connections_and_teammates_once() -> void:
	var api := FakeApi.new()
	var s := await _party(api)
	var names := s.people.map(func(p: Dictionary) -> String: return p.username)
	assert_eq(names, ["nova", "kite"], "no duplicates, no opponents")
	await s.invite(NOVA)
	assert_eq(api.calls.back(), ["invite", NOVA])
	s.free()


func test_accept_ready_check_starts_matchmaking() -> void:
	var api := FakeApi.new()
	api.invites = [{"invite_id": "i1", "from": {"user_id": NOVA, "username": "nova"}}]
	var s := await _party(api)
	assert_true(_buttons(s).has("Join"))
	var started := [false]
	s.start.connect(func() -> void: started[0] = true)
	await s.accept("i1")
	assert_true(_buttons(s).has("Ready"))
	assert_false(started[0], "not before everyone is ready")
	await s.set_ready(true)
	assert_true(started[0], "both ready → matchmaking starts on its own")
	await s.leave()
	assert_eq(api.calls.back(), ["get"])
	assert_true(_buttons(s).has("Invite"), "back to the invite list after leaving")
	s.free()


func test_play_again_with_teammate() -> void:
	var api := FakeApi.new()
	var m := AfterMatchScreen.new()
	m.api = api
	m.match_id = "m"
	m.retry_wait = 0.0
	m.play_again_poll = 0.0
	add_child(m)
	await get_tree().process_frame
	assert_eq(_buttons(m).filter(func(t: String) -> bool: return t == "Play again").size(), 2, "only for teammates")
	await m.play_again(NOVA)
	assert_eq(m.waiting_for, NOVA, "still waiting: they haven't tapped")
	api.partner_tapped = true
	var formed := [false]
	m.party_formed.connect(func() -> void: formed[0] = true)
	await m.play_again(NOVA)
	assert_true(formed[0])
	assert_true(PartyScreen.open_on_menu, "the lobby opens the party screen next")
	PartyScreen.open_on_menu = false
	m.free()
