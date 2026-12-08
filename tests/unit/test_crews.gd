extends "res://tests/test_case.gd"
## Crews (B-16 client) against a fake server: create, invites, roles, requests, chat.

const NOVA := "11111111-1111-1111-1111-111111111111"
const MOTH := "22222222-2222-2222-2222-222222222222"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var crew := {}
	var msgs: Array = []

	func crew_get(_id := "") -> Dictionary:
		return {"ok": true, "data": {"crew": crew if not crew.is_empty() else null}}

	func notifications_list() -> Dictionary:
		return {"ok": true, "data": {"unread": 1, "items": [
			{"id": "n1", "type": "crew_invite", "from": {"user_id": NOVA, "username": "nova"}, "data": {"crew_id": "c9", "name": "Dock Rats"}},
			{"id": "n2", "type": "message", "from": {"user_id": NOVA, "username": "nova"}, "data": {}}]}}

	func crew_create(name: String, join: String) -> Dictionary:
		calls.append(["create", name, join])
		if name.length() < 3:
			return {"ok": false, "error": "Crew names are 3 to 20 letters or numbers."}
		crew = {"crew_id": "c1", "name": name, "join": join, "size": 1, "max": 30, "my_role": "leader",
			"members": [{"user_id": "", "username": "me", "role": "leader"}, {"user_id": NOVA, "username": "nova", "role": "member"}]}
		return {"ok": true, "data": {"ok": true}}

	func crew_invite_respond(id: String, accept: bool) -> Dictionary:
		calls.append(["invite_respond", id, accept])
		return {"ok": true, "data": {"ok": true}}

	func crew_requests() -> Dictionary:
		return {"ok": true, "data": {"requests": [{"user": {"user_id": MOTH, "username": "moth"}, "at": 0}]}}

	func crew_request_respond(user: String, accept: bool) -> Dictionary:
		calls.append(["request_respond", user, accept])
		return {"ok": true, "data": {"ok": true}}

	func crew_role(user: String, role: String) -> Dictionary:
		calls.append(["role", user, role])
		return {"ok": true, "data": {"ok": true}}

	func crew_kick(user: String) -> Dictionary:
		calls.append(["kick", user])
		return {"ok": true, "data": {"ok": true}}

	func crew_leave() -> Dictionary:
		calls.append(["leave"])
		crew = {}
		return {"ok": true, "data": {"ok": true}}

	func crew_chat_history(_before := 0) -> Dictionary:
		return {"ok": true, "data": {"messages": msgs, "more": false}}

	var offers: Array = [{"offer_id": "o1", "crew": {"crew_id": "c7", "name": "Night Shift", "size": 6}, "pitch": "We run the docks"}]

	func crew_offers_list() -> Dictionary:
		return {"ok": true, "data": {"offers": offers, "pref": "played_with"}}

	func crew_offer_respond(id: String, accept: bool) -> Dictionary:
		calls.append(["offer_respond", id, accept])
		if accept:
			crew = {"crew_id": "c7", "name": "Night Shift", "join": "invite", "size": 6, "max": 30, "my_role": "trial",
				"members": [{"user_id": NOVA, "username": "nova", "role": "leader"}]}
		return {"ok": true, "data": {"ok": true}}

	func crew_offers_pref(v: String) -> Dictionary:
		calls.append(["pref", v])
		return {"ok": true, "data": {"ok": true, "offers": v}}

	func crew_recruit_list() -> Dictionary:
		return {"ok": true, "data": {"people": [{"user_id": MOTH, "username": "moth", "level": 4, "why": "played_with"}]}}

	func crew_offer_send(target: String, pitch: String) -> Dictionary:
		calls.append(["offer_send", target, pitch])
		return {"ok": true, "data": {"ok": true}}

	func crew_trial_decide(keep: bool, user := "") -> Dictionary:
		calls.append(["trial_decide", keep, user])
		return {"ok": true, "data": {"ok": true, "result": "waiting"}}

	func crew_chat_send(text: String) -> Dictionary:
		calls.append(["send", text])
		msgs.append({"id": "m", "from_me": true, "at": 0, "text": text})
		return {"ok": true, "data": {"ok": true}}


func _screen(api: FakeApi) -> CrewScreen:
	var s := CrewScreen.new()
	s.api = api
	s.chat_refresh_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_no_crew_shows_invites_and_create() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	assert_eq(s.invites.size(), 1, "only crew invites")
	assert_true(_labels(s).has("nova invited you to Dock Rats"))
	await s.respond_invite("c9", true)
	assert_eq(api.calls[0], ["invite_respond", "c9", true])
	s.join_mode = "open"
	await s.create("x")
	assert_eq(s._message.text, "Crew names are 3 to 20 letters or numbers.")
	await s.create("  Night Owls ")
	assert_eq(api.calls.back(), ["create", "Night Owls", "open"])
	assert_true(_labels(s).has("Night Owls · Anyone can join"))
	s.free()


func test_leader_tools_requests_and_chat() -> void:
	var api := FakeApi.new()
	api.crew_create("Night Owls", "request")
	api.calls.clear()
	var s := await _screen(api)
	var b := _buttons(s)
	assert_true(b.has("Requests (1)"), "leaders see waiting requests")
	assert_true(b.has("Make officer") and b.has("Remove"))
	await s.set_role(NOVA, "officer")
	await s.open_tab(CrewScreen.Tab.REQUESTS)
	await s.respond_request(MOTH, true)
	await s.open_tab(CrewScreen.Tab.CHAT)
	await s.send("  gg everyone ")
	assert_true(_labels(s).has("You: gg everyone"))
	await s.leave_crew()
	assert_eq(api.calls, [["role", NOVA, "officer"], ["request_respond", MOTH, true], ["send", "gg everyone"], ["leave"]])
	assert_true(_buttons(s).has("Create crew"), "back to the start after leaving")
	s.free()


# ---------------------------------------------------------------- DR-014: crew offers and the trial job

func test_offers_show_without_a_crew_and_accepting_starts_a_trial() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	assert_true(_labels(s).any(func(t: String) -> bool: return t.contains("Night Shift") and t.contains("We run the docks")))
	assert_true(s.find_child("OfferPrefs", true, false) != null, "who may send offers is right there (AC4)")
	await s.respond_offer("o1", true)
	assert_eq(api.calls.back(), ["offer_respond", "o1", true])
	assert_true(s.is_trial(), "the crew page now shows the trial crew")
	await get_tree().process_frame
	assert_true(s.find_child("TrialBanner", true, false) != null, "the trial banner says what a trial member can do")
	await s.decide_trial(true)
	assert_eq(api.calls.back(), ["trial_decide", true, ""])
	s.free()


func test_declining_an_offer_and_switching_offers_off() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	await s.respond_offer("o1", false)
	assert_true(s.offers.is_empty(), "declined offers disappear, silently")
	s.offers = [{"offer_id": "o2", "crew": {"name": "X", "size": 2}, "pitch": "hi"}]
	await s.set_offers_pref("off")
	assert_eq(api.calls.back(), ["pref", "off"])
	assert_true(s.offers.is_empty(), "off: every pending offer goes at once")
	s.free()


func test_officers_recruit_and_decide_on_trial_members() -> void:
	var api := FakeApi.new()
	await (await _screen(api)).create("Rain Runners")
	api.crew.trials = [{"user_id": MOTH, "expires": 0, "job_done": true, "crew_keep": null}]
	var s := await _screen(api)
	assert_true(s.find_child("Trial_" + MOTH, true, false) != null, "officers see trial members on the Members tab")
	await s.decide_trial(false, MOTH)
	assert_eq(api.calls.back(), ["trial_decide", false, MOTH])
	await s.open_tab(CrewScreen.Tab.RECRUIT)
	await get_tree().process_frame
	assert_true(s.find_child("Recruit_" + MOTH, true, false) != null, "people the crew played with")
	s._pitch_input.text = "Run with us"
	await s.send_offer(MOTH, s._pitch_input.text)
	assert_eq(api.calls.back(), ["offer_send", MOTH, "Run with us"])
	assert_true(s.recruits.is_empty())
	s.free()
