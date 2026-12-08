extends "res://tests/test_case.gd"
## MM-004 AC1: party invites from the Afterparty (carrying the room's match id) and from the crew member list.

const NOVA := "11111111-1111-1111-1111-111111111111"


class AfterpartyApi:
	extends "res://tests/unit/test_afterparty.gd".FakeApi

	func party_invite(target: String, match_id := "") -> Dictionary:
		calls.append(["party_invite", target, match_id])
		return {"ok": true, "data": {"ok": true}}


class CrewApi:
	extends "res://tests/unit/test_crews.gd".FakeApi

	func party_invite(target: String, match_id := "") -> Dictionary:
		calls.append(["party_invite", target, match_id])
		if target == "blocked":
			return {"ok": false, "error": "You can invite your connections, recent teammates, crewmates and people from your Afterparty."}
		return {"ok": true, "data": {"ok": true}}


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_from_the_afterparty() -> void:
	var api := AfterpartyApi.new()
	var s := AfterpartyScreen.new()
	s.api = api
	s.match_id = "m1"
	s.poll_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(_buttons(s).filter(func(t: String) -> bool: return t == "Invite to party").size(), 2, "one per other person")
	await s.invite_to_party(NOVA)
	assert_true(api.calls.has(["party_invite", NOVA, "m1"]), "carries the room so the server can check it")
	assert_true(_labels(s).has("Party invite sent."))
	s.free()


func test_from_the_crew_list() -> void:
	var api := CrewApi.new()
	api.crew_create("Night Owls", "request")
	api.calls.clear()
	var s := CrewScreen.new()
	s.api = api
	s.chat_refresh_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_buttons(s).has("Invite to party"), "crewmates can be invited")
	await s.invite_to_party(NOVA)
	assert_eq(api.calls, [["party_invite", NOVA, ""]])
	await s.invite_to_party("blocked")
	assert_true(_labels(s).any(func(t: String) -> bool: return t.begins_with("You can invite")), "AC4: the server's refusal is shown")
	s.free()
