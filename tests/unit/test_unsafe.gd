extends "res://tests/test_case.gd"
## "I feel unsafe" button (B-36 client) against a fake server.


class FakeApi:
	extends RefCounted
	var calls: Array = []

	func i_feel_unsafe(with_user := "", context := "chat", note := "") -> Dictionary:
		calls.append([with_user, context])
		return {"ok": true, "data": {"ok": true, "ended": true, "blocked": true, "reported": true, "help": [
			{"name": "Emergency (police, ambulance, fire)", "number": "112"}, {"name": "Cyber crime helpline", "number": "1930", "web": "https://cybercrime.gov.in"}]}}


func test_help_lines() -> void:
	var lines := UnsafeButton.help_lines({"blocked": true, "help": [{"name": "Women's helpline", "number": "181"}]})
	assert_eq(lines.size(), 2)
	assert_eq(lines[1], "181  ·  Women's helpline")


func test_two_taps() -> void:
	var api := FakeApi.new()
	var b := UnsafeButton.new(api, "11111111-1111-1111-1111-111111111111", "date")
	b.confirm_s = 0.0
	add_child(b)
	await get_tree().process_frame
	var got := []
	b.done.connect(func(r: Dictionary) -> void: got.append(r.blocked))
	b.press()                        # first tap: only arms it
	assert_eq(api.calls, [])
	assert_eq(b._button.text, UnsafeButton.CONFIRM)
	await b.press()                  # second tap: acts
	assert_eq(api.calls, [["11111111-1111-1111-1111-111111111111", "date"]])
	assert_eq(got, [true])
	await get_tree().process_frame
	var labels := b.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(labels.has("If you are in danger, call 112 now."))
	assert_true(labels.has("1930  ·  Cyber crime helpline  ·  https://cybercrime.gov.in"))
	b.queue_free()
