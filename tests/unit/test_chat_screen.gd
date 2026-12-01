extends "res://tests/test_case.gd"
## Chat screen (Step 2.6) against a fake server: history, sending, scam warning, older pages, "Seen".

const NOVA := "11111111-1111-1111-1111-111111111111"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var msgs: Array = [{"id": "m1", "from_me": false, "text": "hey, good game!", "at": 1000},
		{"id": "m2", "from_me": true, "text": "gg, that vault was close", "at": 2000}]
	var read_at := 2500
	var fail_send := false

	func chat_history(with_user: String, before := "") -> Dictionary:
		calls.append(["history", with_user, before])
		if before != "":
			return {"ok": true, "data": {"messages": [{"id": "m0", "from_me": false, "text": "first!", "at": 500}],
				"their_read_at": read_at, "more": false}}
		return {"ok": true, "data": {"messages": msgs, "their_read_at": read_at, "more": true}}

	func chat_send(to: String, text: String) -> Dictionary:
		calls.append(["send", to, text])
		if fail_send:
			return {"ok": false, "error": "You're sending messages too fast."}
		msgs.append({"id": "m%d" % (msgs.size() + 1), "from_me": true, "text": text, "at": 3000})
		return {"ok": true, "data": {"ok": true, "message": {"id": "x", "at": 3000}}}


func _chat(api: FakeApi) -> ChatScreen:
	var c := ChatScreen.new()
	c.api = api
	c.other_id = NOVA
	c.other_name = "nova"
	add_child(c)
	await get_tree().process_frame
	await get_tree().process_frame
	return c


func _texts(c: Control) -> Array:
	return c.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_shows_history_and_seen() -> void:
	var c := await _chat(FakeApi.new())
	var t := _texts(c)
	assert_true(t.has("hey, good game!") and t.has("gg, that vault was close"))
	assert_true(t.has("Seen"), "they read my last message")
	assert_false(c._banner.visible, "no warning for normal talk")
	c.free()


func test_send_and_keep_text_on_error() -> void:
	var api := FakeApi.new()
	var c := await _chat(api)
	c.type_text("  rematch?  ")
	await c.send()
	assert_true(api.calls.has(["send", NOVA, "rematch?"]), "trimmed text sent")
	assert_true(_texts(c).has("rematch?"))
	api.fail_send = true
	c.type_text("again?")
	await c.send()
	assert_eq(c._input.text, "again?", "a failed message isn't lost")
	assert_true(c._message.text.contains("too fast"))
	c.free()


func test_scam_message_shows_warning_with_report() -> void:
	var api := FakeApi.new()
	api.msgs.append({"id": "m3", "from_me": false, "text": "send 500 on gpay pls", "at": 2600, "warning": "scam"})
	var c := await _chat(api)
	assert_true(c._banner.visible)
	var d := c.open_report()
	assert_eq(d.category, "scam", "report opens with Scam chosen")
	c.free()


func test_load_earlier_prepends() -> void:
	var api := FakeApi.new()
	var c := await _chat(api)
	await c.load_earlier()
	assert_eq(api.calls.back(), ["history", NOVA, "m1"], "asks for messages before the oldest shown")
	assert_eq(c.messages[0].text, "first!")
	assert_eq(c.messages.size(), 3)
	c.free()
