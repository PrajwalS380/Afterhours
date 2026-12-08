extends "res://tests/test_case.gd"
## B-36 app side: "I feel unsafe" in chat and on the player card, two taps, then helplines.

const NOVA := "11111111-1111-1111-1111-111111111111"


class Api:
	extends RefCounted
	var calls: Array = []
	var fail := false

	func chat_history(_other: String, _before := "") -> Dictionary:
		return {"ok": true, "data": {"messages": [], "more": false}}

	func i_feel_unsafe(with_id: String, context: String) -> Dictionary:
		calls.append([with_id, context])
		if fail:
			return {"ok": false, "error": "Couldn't reach the server."}
		return {"ok": true, "data": {"ok": true, "ended": true, "blocked": true, "reported": true,
			"help": [{"name": "Women's helpline", "number": "181"}, {"name": "Cyber crime helpline", "number": "1930", "web": "https://cybercrime.gov.in"}]}}


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion()) \
		.map(func(b: Button) -> String: return b.text)


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


func _press(n: Node, text: String) -> void:
	for b in n.find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	assert_true(false, "no button " + text)


func _panel(api: Api) -> UnsafePanel:
	var u := UnsafePanel.new()
	u.api = api
	u.with_id = NOVA
	u.with_name = "nova"
	u.context = "chat"
	add_child(u)
	await get_tree().process_frame
	return u


func test_first_tap_only_asks_and_shows_help() -> void:
	var api := Api.new()
	var u := await _panel(api)
	assert_true(api.calls.is_empty(), "nothing happens until the second tap")
	assert_true(_buttons(u).has("Yes, do it now") and _buttons(u).has("Cancel"))
	assert_true(_buttons(u).has("Call 112 · Emergency (police, ambulance, fire)"), "help is there before confirming")
	u.free()


func test_confirm_blocks_reports_and_lists_server_helplines() -> void:
	var api := Api.new()
	var u := await _panel(api)
	var fired := [false]
	u.done.connect(func() -> void: fired[0] = true)
	await u.confirm()
	await get_tree().process_frame
	assert_eq(api.calls, [[NOVA, "chat"]])
	assert_true(fired[0] and u.finished)
	assert_true(_labels(u).has("Done. nova is blocked and our safety team will look at this urgently."))
	assert_true(_buttons(u).has("Call 181 · Women's helpline"))
	_press(u, "Call 1930 · Cyber crime helpline")
	_press(u, "Open cybercrime.gov.in")
	assert_eq(u.opened_links, ["tel:1930", "https://cybercrime.gov.in"])
	u.free()


func test_offline_still_shows_112() -> void:
	var api := Api.new()
	api.fail = true
	var u := await _panel(api)
	await u.confirm()
	await get_tree().process_frame
	assert_false(u.finished)
	assert_true(_labels(u).any(func(t: String) -> bool: return t.ends_with("If you are in danger, call 112 now.")))
	assert_true(_buttons(u).has("Try again") and _buttons(u).has("Call 112 · Emergency (police, ambulance, fire)"))
	u.free()


func test_chat_has_the_button_and_closes_after() -> void:
	var api := Api.new()
	var chat := ChatScreen.new()
	chat.api = api
	chat.other_id = NOVA
	chat.other_name = "nova"
	add_child(chat)
	await get_tree().process_frame
	assert_true(_buttons(chat).has("I feel unsafe"))
	var closed := [false]
	chat.closed.connect(func() -> void: closed[0] = true)
	var u := chat.open_unsafe()
	await get_tree().process_frame
	await u.confirm()
	u.closed.emit()
	await get_tree().process_frame
	assert_true(closed[0], "the chat closes: they're blocked now")
	chat.free()
