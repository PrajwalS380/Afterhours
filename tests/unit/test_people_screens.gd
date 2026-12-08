extends "res://tests/test_case.gd"
## People screens (Step 2.3) against a fake server: tabs, accept/decline, connect, remove, block, report.

const A := "11111111-1111-1111-1111-111111111111"
const B := "22222222-2222-2222-2222-222222222222"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var connections := [{"user_id": "11111111-1111-1111-1111-111111111111", "username": "nova", "chemistry": 55, "status": "online"}]
	var requests := [{"request_id": "r1", "from": {"user_id": "22222222-2222-2222-2222-222222222222", "username": "moth"}}]
	var recent := [{"user_id": "22222222-2222-2222-2222-222222222222", "username": "moth", "role": "opponent",
		"match_id": "lc-1-abc", "at": 0, "connected": false, "can_request": true}]

	func connection_list() -> Dictionary:
		calls.append(["connection_list"])
		return {"ok": true, "data": {"connections": connections}}

	func connection_requests_incoming() -> Dictionary:
		calls.append(["incoming"])
		return {"ok": true, "data": {"requests": requests}}

	func recently_played() -> Dictionary:
		calls.append(["recent"])
		return {"ok": true, "data": {"players": recent}}

	func connection_respond(id: String, accept: bool) -> Dictionary:
		calls.append(["respond", id, accept])
		requests = []
		return {"ok": true, "data": {"ok": true, "connected": accept}}

	func connection_request(target: String, match_id := "") -> Dictionary:
		calls.append(["request", target, match_id])
		return {"ok": true, "data": {"ok": true, "request_id": "r9"}}

	func connection_remove(target: String) -> Dictionary:
		calls.append(["remove", target])
		connections = []
		return {"ok": true, "data": {"ok": true}}

	func block(target: String) -> Dictionary:
		calls.append(["block", target])
		return {"ok": true, "data": {"ok": true}}

	func report(target: String, category: String, note := "", match_id := "") -> Dictionary:
		calls.append(["report", target, category, note, match_id])
		return {"ok": true, "data": {"ok": true, "id": "rep1"}}


func _screen(api: FakeApi) -> ConnectionsScreen:
	var s := ConnectionsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	return s


func test_tabs_load_their_lists() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	assert_eq(s.rows.size(), 1)
	assert_eq(s.rows[0].username, "nova")
	await s.show_tab(ConnectionsScreen.Tab.REQUESTS)
	assert_eq(s.rows[0].request_id, "r1")
	await s.show_tab(ConnectionsScreen.Tab.RECENT)
	assert_eq(s.rows[0].role, "opponent")
	var texts := s.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("Opponent")), "role shown")
	s.free()


func test_accept_connect_remove() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	await s.show_tab(ConnectionsScreen.Tab.REQUESTS)
	await s.respond("r1", true)
	assert_true(api.calls.has(["respond", "r1", true]))
	assert_true(s._message.text.contains("Connected"))
	assert_eq(s.rows.size(), 0, "request gone after answering")
	await s.show_tab(ConnectionsScreen.Tab.RECENT)
	await s.connect_to(B, "lc-1-abc")
	assert_true(api.calls.has(["request", B, "lc-1-abc"]), "request carries the match it came from")
	assert_true(s._message.text.contains("Request sent"))
	await s.show_tab(ConnectionsScreen.Tab.CONNECTIONS)
	await s.remove(A)
	assert_true(api.calls.has(["remove", A]))
	s.free()


func test_report_needs_a_reason_and_can_also_block() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	var d := s.open_dialog(B, "moth", "lc-1-abc", false)
	await get_tree().process_frame
	await d.submit()
	assert_false(api.calls.any(func(c: Array) -> bool: return c[0] == "report"), "no reason picked → nothing sent")
	d.category = "harassment"
	d.set_note("kept following me")
	await d.submit()
	assert_true(api.calls.has(["report", B, "harassment", "kept following me", "lc-1-abc"]))
	assert_true(api.calls.has(["block", B]), "'Also block' is on by default")
	s.free()


func test_block_only_dialog() -> void:
	var api := FakeApi.new()
	var s := await _screen(api)
	var d := s.open_dialog(A, "nova", "", true)
	await get_tree().process_frame
	await d.submit()
	assert_true(api.calls.has(["block", A]))
	assert_false(api.calls.any(func(c: Array) -> bool: return c[0] == "report"))
	s.free()


class DndApi:
	extends FakeApi
	var off: Array = []

	func dnd_get() -> Dictionary:
		return {"ok": true, "data": {"dnd": false, "calls_off": off.duplicate(), "active": false}}

	func dnd_set(fields: Dictionary) -> Dictionary:
		calls.append(["dnd_set", fields])
		if fields.has("calls_off_add"):
			off.append(fields.calls_off_add)
		if fields.has("calls_off_remove"):
			off.erase(fields.calls_off_remove)
		return {"ok": true, "data": {"dnd": false, "calls_off": off.duplicate(), "active": false}}


func _button_texts(s: Control) -> Array:
	return s.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func test_calls_off_per_contact() -> void:   # PHN-008 AC1
	var api := DndApi.new()
	var s := await _screen(api)
	assert_true(_button_texts(s).has("Calls off"), "each connection has a Calls off switch")
	await s.set_calls_off(A, true)
	assert_true(api.calls.has(["dnd_set", {"calls_off_add": A}]), "saved on the server")
	assert_eq(s.calls_off, [A])
	assert_true(s._message.text.contains("won't be told"))
	await get_tree().process_frame
	assert_true(_button_texts(s).has("Allow calls"), "the switch shows it is off")
	await s.set_calls_off(A, false)
	assert_true(api.calls.has(["dnd_set", {"calls_off_remove": A}]))
	assert_eq(s.calls_off, [])
	s.free()
