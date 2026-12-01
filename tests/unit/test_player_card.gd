extends "res://tests/test_case.gd"
## Player card (Step 2.9): someone else's profile with badges and actions; blocked/unknown = not found.

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var found := true
	var connected := false

	func profile_get(user_id := "") -> Dictionary:
		calls.append(["profile_get", user_id])
		if not found:
			return {"ok": true, "data": {"found": false}}
		return {"ok": true, "data": {"found": true, "user_id": user_id, "username": "nova", "avatar_id": "v1-s2-h4-c0-f2-t1-p2-b2",
			"level": 4, "vibe": ["chill", "talker"], "joined": "2026-11-20", "status": "online",
			"vouches": {"great_teammate": 3, "clutch": 0, "respectful": 1}, "connected": connected, "can_request": not connected}}

	func connection_request(target: String, match_id := "") -> Dictionary:
		calls.append(["request", target, match_id])
		connected = true
		return {"ok": true, "data": {"ok": true, "connected": true}}


func _card(api: FakeApi, match_id := "") -> PlayerCard:
	var c := PlayerCard.new()
	c.api = api
	c.user_id = NOVA
	c.match_id = match_id
	add_child(c)
	await get_tree().process_frame
	await get_tree().process_frame
	return c


func _texts(c: Control) -> Array:
	return c.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _buttons(c: Control) -> Array:
	return c.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func test_shows_profile_badges_and_connect() -> void:
	var c := await _card(FakeApi.new())
	var t := _texts(c)
	assert_true(t.has("nova"))
	assert_true(t.has("Level 4 · Online · Joined 2026-11-20"), str(t))
	assert_true(t.has("Vibe: Chill, Talker"))
	assert_true(t.has("3 people: Great teammate") and t.has("1 person: Respectful"), "counts, most first, never who")
	assert_false(t.any(func(x: String) -> bool: return x.contains("Clutch")), "zero counts hidden")
	assert_true(_buttons(c).has("Connect") and not _buttons(c).has("Message"))
	c.free()


func test_connect_carries_match_and_then_offers_message() -> void:
	var api := FakeApi.new()
	var c := await _card(api, "lc-7-abcd1234")
	await c.connect_to()
	assert_true(api.calls.has(["request", NOVA, "lc-7-abcd1234"]))
	await get_tree().process_frame
	assert_true(_buttons(c).has("Message"), "connected → Message")
	c.free()


func test_blocked_or_unknown_is_not_found() -> void:
	var api := FakeApi.new()
	api.found = false
	var c := await _card(api)
	assert_true(_texts(c).has("This player can't be found."))
	assert_false(_buttons(c).has("Report"), "nothing to act on")
	c.free()
