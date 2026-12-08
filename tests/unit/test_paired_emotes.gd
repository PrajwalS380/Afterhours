extends "res://tests/test_case.gd"
## CON-002: toast and high five go to one person and only happen once that person accepts.

const NOVA := "11111111-1111-1111-1111-111111111111"


class Api:
	extends "res://tests/unit/test_afterparty.gd".FakeApi
	var accepted: Array = []

	func _room() -> Dictionary:
		var r: Dictionary = super._room()
		r.data["emotes"] = ["gg", "wave", "toast", "high_five"]
		return r

	func afterparty_react(match_id: String, emote: String, to := "") -> Dictionary:
		calls.append(["react", emote, to])
		var rx := {"from": BackendService.user_id, "emote": emote, "to": to, "at": 1}
		if emote in ["toast", "high_five"]:
			rx["reaction_id"] = "r%d" % reactions.size()
			rx["pending"] = true
		reactions.append(rx)
		return {"ok": true, "data": {"ok": true}}

	func afterparty_accept(match_id: String, reaction_id: String) -> Dictionary:
		accepted.append(reaction_id)
		for r in reactions:
			if r.get("reaction_id", "") == reaction_id:
				r["pending"] = false
		return {"ok": true, "data": {"ok": true}}


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion()) \
		.map(func(b: Button) -> String: return b.text)


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


func _open(api: Api) -> AfterpartyScreen:
	var s := AfterpartyScreen.new()
	s.api = api
	s.match_id = "m1"
	s.poll_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_paired_emotes_go_to_one_person_and_wait() -> void:
	var api := Api.new()
	var s := await _open(api)
	assert_eq(_buttons(s).count("Toast"), 2, "on each other person's card, not the room bar")
	assert_eq(_buttons(s).count("High five"), 2)
	await s.react("high_five", NOVA)
	assert_eq(api.calls[-1], ["react", "high_five", NOVA])
	assert_true(_labels(s).has("You to nova: High five (waiting for them to accept)"), str(_labels(s)))
	s.free()


func test_offer_to_me_needs_accept() -> void:
	var api := Api.new()
	api.reactions = [{"from": NOVA, "emote": "toast", "to": BackendService.user_id, "at": 1, "reaction_id": "x1", "pending": true}]
	var s := await _open(api)
	assert_true(_labels(s).has("nova offers you a Toast"), str(_labels(s)))
	assert_false(_labels(s).any(func(t: String) -> bool: return t.begins_with("nova to you")), "not shown as done yet")
	assert_true(_buttons(s).has("Accept"))
	await s.accept("x1")
	await get_tree().process_frame
	assert_eq(api.accepted, ["x1"])
	assert_false(_buttons(s).has("Accept"))
	assert_true(_labels(s).any(func(t: String) -> bool: return t.begins_with("nova") and t.ends_with(": Toast")), "happens once accepted")
	s.free()


func test_offers_helper_ignores_others() -> void:
	var rm := {"members": [{"user_id": NOVA, "username": "nova"}], "reactions": [
		{"from": NOVA, "emote": "toast", "to": "someone-else", "reaction_id": "a", "pending": true},
		{"from": NOVA, "emote": "high_five", "to": "me", "reaction_id": "b", "pending": false},
		{"from": NOVA, "emote": "high_five", "to": "me", "reaction_id": "c", "pending": true}]}
	var o := AfterpartyScreen.offers_for(rm, "me")
	assert_eq(o.size(), 1)
	assert_eq(o[0].reaction_id, "c")
