extends "res://tests/test_case.gd"
## PHN-001: the phone — Chats, Calls, Dates, Memories, Contacts, Settings; read-only chats in a match.

const NOVA := "11111111-1111-1111-1111-111111111111"


class Api:
	extends "res://tests/unit/test_dates.gd".FakeApi

	func chat_threads() -> Dictionary:
		return {"ok": true, "data": {"threads": [{"with": {"user_id": NOVA, "username": "nova"}, "last_at": 1,
			"last_text": "see you at the pier", "unread": 2}]}}

	func connection_list() -> Dictionary:
		return {"ok": true, "data": {"connections": [{"user_id": NOVA, "username": "nova", "kind": "friend"}]}}

	func connection_requests_incoming() -> Dictionary:
		return {"ok": true, "data": {"requests": []}}

	func memory_book(_other: String) -> Dictionary:
		return {"ok": true, "data": {"entries": []}}


func _texts(n: Node, cls: String) -> Array:
	return n.find_children("*", cls, true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()) \
		.map(func(c: Node) -> String: return c.text)


func _phone(api: Api, in_match := false) -> PhoneShell:
	var p := PhoneShell.new()
	p.api = api
	p.in_match = in_match
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	return p


func test_home_has_the_six_apps() -> void:
	var p := await _phone(Api.new())
	var b := _texts(p, "Button")
	for app in ["Chats", "Calls", "Dates", "Memories", "Contacts", "Settings"]:
		assert_true(b.any(func(t: String) -> bool: return t.begins_with(app + "\n")), app)
	p.free()


func test_apps_open_and_come_back_home() -> void:
	var api := Api.new()
	var p := await _phone(api)
	var dates: Control = await p.open_app("dates")
	assert_true(dates is DatesScreen)
	await get_tree().process_frame
	dates.closed.emit()
	await get_tree().process_frame
	assert_eq(p.app, "", "back to the home screen")
	var chats: Control = await p.open_app("chats")
	assert_true(chats is ConnectionsScreen and (chats as ConnectionsScreen).tab == ConnectionsScreen.Tab.CHATS)
	chats.closed.emit()
	await p.open_app("memories")
	await get_tree().process_frame
	assert_true(_texts(p, "Button").has("Memory Book · nova"))
	await p.open_app("calls")
	await get_tree().process_frame
	assert_true(_texts(p, "Label").any(func(t: String) -> bool: return t.begins_with("Voice calls arrive")))
	p.free()


func test_in_a_match_only_read_only_chats() -> void:
	var p := await _phone(Api.new(), true)
	await get_tree().process_frame
	assert_eq(p.app, "chats")
	assert_true(_texts(p, "Label").has("nova (2 new): see you at the pier"), str(_texts(p, "Label")))
	assert_eq(p.find_children("*", "LineEdit", true, false).size(), 0, "nothing to type in")
	assert_eq(await p.open_app("dates"), null, "other apps stay closed in a match")
	assert_eq(p.app, "chats")
	p.free()
