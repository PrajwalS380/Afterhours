extends "res://tests/test_case.gd"
## SAF-002 mute in the app: player card, people-from-this-match, party lobby and the match's quick chat.
## The server keeps the list (so it persists across matches); the muted player is never told.

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var server_ids: Array = []
	var server_names: Array = []
	var known_names := ["nova"]

	func list_mutes() -> Dictionary:
		calls.append(["list"])
		return {"ok": true, "data": {"ids": server_ids.duplicate(), "names": server_names.duplicate()}}

	func mute(target: String) -> Dictionary:
		calls.append(["mute", target])
		if not server_ids.has(target):
			server_ids.append(target)
			server_names.append("nova")
		return {"ok": true, "data": {"ok": true}}

	func unmute(target: String) -> Dictionary:
		calls.append(["unmute", target])
		server_ids.erase(target)
		server_names.erase("nova")
		return {"ok": true, "data": {"ok": true}}

	func mute_name(name: String) -> Dictionary:
		calls.append(["mute_name", name])
		if not known_names.has(name):
			return {"ok": false, "error": "Unknown player."}
		return {"ok": true, "data": {"ok": true}}

	func unmute_name(name: String) -> Dictionary:
		calls.append(["unmute_name", name])
		return {"ok": true, "data": {"ok": true}}

	func profile_get(user_id := "") -> Dictionary:
		return {"ok": true, "data": {"found": true, "user_id": user_id, "username": "nova", "level": 2, "connected": false,
			"can_request": false}}

	func recently_played() -> Dictionary:
		return {"ok": true, "data": {"players": [{"user_id": NOVA, "username": "nova", "role": "teammate", "match_id": "m1"}]}}

	func party_get() -> Dictionary:
		return {"ok": true, "data": {"party": {"id": "p", "max": 2, "members": [{"user_id": NOVA, "username": "nova", "ready": false},
			{"user_id": BackendService.user_id, "username": "me", "ready": false}]}, "invites": []}}


func _buttons(c: Control) -> Array:
	return c.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _texts(c: Control) -> Array:
	return c.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func test_pings_still_show_chat_is_hidden() -> void:
	MuteList.clear()
	MuteList.names = ["nova"]
	assert_true(MuteList.hides("nova", "chat"))
	assert_false(MuteList.hides("nova", "ping"), "pings are gameplay (edge case)")
	assert_false(MuteList.hides("moth", "chat"))
	MuteList.clear()


func test_player_card_mute_unmute_and_persists() -> void:
	MuteList.clear()
	var api := FakeApi.new()
	var c := PlayerCard.new()
	c.api = api
	c.user_id = NOVA
	add_child(c)
	await _frames()
	assert_true(_buttons(c).has("Mute") and not _buttons(c).has("Unmute"))
	await c.toggle_mute()
	await _frames()
	assert_true(api.calls.has(["mute", NOVA]))
	assert_true(_buttons(c).has("Unmute"), "AC4: unmute is offered")
	assert_true(_texts(c).has("Muted. You won't see their messages. They aren't told."), "AC3")
	c.free()
	# AC2: a fresh app start (empty local copy) reads the list back from the server.
	MuteList.clear()
	var again := PlayerCard.new()
	again.api = api
	again.user_id = NOVA
	add_child(again)
	await _frames()
	assert_true(_buttons(again).has("Unmute"), "persists: the server remembers")
	assert_true(MuteList.has_name("nova"), "and the match can hide chat by name")
	await again.toggle_mute()
	assert_true(api.calls.has(["unmute", NOVA]))
	assert_false(MuteList.has_id(NOVA))
	again.free()
	MuteList.clear()


func test_after_match_row_has_mute() -> void:
	MuteList.clear()
	var api := FakeApi.new()
	var s := AfterMatchScreen.new()
	s.api = api
	s.match_id = "m1"
	s.retry_wait = 0.0
	add_child(s)
	await _frames()
	assert_true(_buttons(s).has("Mute"))
	await s.toggle_mute(NOVA, "nova")
	await _frames()
	assert_true(api.calls.has(["mute", NOVA]))
	assert_true(_buttons(s).has("Unmute"))
	assert_true(_texts(s).has("Muted nova. They aren't told."))
	s.free()
	MuteList.clear()


func test_lobby_party_member_mute_not_self() -> void:
	MuteList.clear()
	var api := FakeApi.new()
	var s := PartyScreen.new()
	s.api = api
	s.poll_s = 0.0
	add_child(s)
	await _frames()
	assert_eq(_buttons(s).filter(func(t: String) -> bool: return t == "Mute").size(), 1, "only the other member, never me")
	await s.toggle_mute(NOVA, "nova")
	await _frames()
	assert_true(api.calls.has(["mute", NOVA]))
	assert_true(_buttons(s).has("Unmute"))
	s.free()
	MuteList.clear()


func test_in_match_name_mute_hides_now_even_for_a_bot() -> void:
	MuteList.clear()
	var api := FakeApi.new()
	var r: Dictionary = await MuteList.set_muted_name(api, "Bot Rook", true)
	assert_false(r.ok, "the server doesn't know a bot")
	assert_true(MuteList.hides("Bot Rook", "chat"), "still hidden for this match")
	r = await MuteList.set_muted_name(api, "nova", true)
	assert_true(r.ok and api.calls.has(["mute_name", "nova"]), "a real player is saved on the server")
	await MuteList.set_muted_name(api, "nova", false)
	assert_false(MuteList.hides("nova", "chat"))
	MuteList.clear()
