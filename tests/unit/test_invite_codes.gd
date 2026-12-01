extends "res://tests/test_case.gd"
## Closed-beta invite codes (B-26 client) against a fake server.


class FakeApi:
	extends RefCounted
	var calls: Array = []

	func beta_redeem(code: String) -> Dictionary:
		calls.append(["redeem", code])
		if code.strip_edges().to_upper() != "AH-7KQM-2XTP":
			return {"ok": false, "error": "That code doesn't work. Check it with the friend who sent it."}
		return {"ok": true, "data": {"ok": true}}

	func beta_my_codes() -> Dictionary:
		return {"ok": true, "data": {"left": 2, "codes": [{"code": "AH-AAAA-BBBB", "used": true, "expired": false, "expires_at": 1},
			{"code": "AH-CCCC-DDDD", "used": false, "expired": false, "expires_at": 1},
			{"code": "AH-EEEE-FFFF", "used": false, "expired": true, "expires_at": 1}]}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _open(mode: String) -> InviteCodeScreen:
	var s := InviteCodeScreen.new()
	s.api = FakeApi.new()
	s.mode = mode
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_code_line() -> void:
	assert_eq(InviteCodeScreen.code_line({"code": "AH-AAAA-BBBB", "used": true}), "AH-AAAA-BBBB · used")
	assert_eq(InviteCodeScreen.code_line({"code": "AH-CCCC-DDDD"}), "AH-CCCC-DDDD · ready to send")


func test_redeem() -> void:
	var s := await _open("redeem")
	var got := []
	s.redeemed.connect(func() -> void: got.append(true))
	await s.redeem("wrong")
	assert_eq(s._message.text, "That code doesn't work. Check it with the friend who sent it.")
	assert_eq(got, [])
	await s.redeem("ah-7kqm-2xtp")
	assert_eq(got, [true])
	s.queue_free()


func test_my_codes() -> void:
	var s := await _open("mine")
	var labels := _labels(s)
	assert_true(labels.has("AH-AAAA-BBBB · used"))
	assert_true(labels.has("AH-CCCC-DDDD · ready to send"))
	assert_true(labels.has("AH-EEEE-FFFF · expired"))
	var copies := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Copy")
	assert_eq(copies.size(), 1, "only codes you can still send")
	s.queue_free()
