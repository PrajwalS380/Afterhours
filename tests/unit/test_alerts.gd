extends "res://tests/test_case.gd"
## Alerts (Step 2.11): notification text, mark-read on open, lobby unread count and level badge.

const TEST_PATH := "user://test_alerts_settings.cfg"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var unread := 2

	func notifications_list() -> Dictionary:
		calls.append(["list"])
		return {"ok": true, "data": {"unread": unread, "items": [
			{"id": "n1", "type": "connection_request", "at": 0, "read": false, "from": {"user_id": "u1", "username": "nova"}, "data": {}},
			{"id": "n2", "type": "message", "at": 0, "read": false, "from": {"user_id": "u2", "username": "moth"}, "data": {"count": 3}}]}}

	func notifications_read_all() -> Dictionary:
		calls.append(["read_all"])
		unread = 0
		return {"ok": true, "data": {"ok": true, "unread": 0}}

	func wallet_get() -> Dictionary:
		return {"ok": true, "data": {"balance": 120, "ledger": []}}

	func progress_get() -> Dictionary:
		calls.append(["progress"])
		return {"ok": true, "data": {"xp": 2400, "level": 5, "rank": "", "level_xp": 100, "next_level_xp": 600, "matches": 7}}


func test_describe_every_kind() -> void:
	var d := NotificationsScreen.describe
	assert_eq(d.call({"type": "connection_request", "from": {"username": "nova"}}), "nova wants to connect")
	assert_eq(d.call({"type": "connection_accepted", "from": {"username": "nova"}}), "You and nova are now connected")
	assert_eq(d.call({"type": "message", "from": {"username": "moth"}, "data": {"count": 3}}), "moth sent you 3 messages")
	assert_eq(d.call({"type": "vouch_received", "data": {"category": "clutch"}}), "Someone vouched for you: Clutch",
		"vouches never say who")
	assert_eq(d.call({"type": "report_outcome", "data": {"outcome": "action_taken"}}), "Update on your report: action taken")


func test_opening_marks_read_and_routes() -> void:
	var api := FakeApi.new()
	var s := NotificationsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	assert_eq(s.items.size(), 2)
	assert_true(api.calls.has(["read_all"]), "opening the list marks it read")
	var got := [""]
	s.open_requested.connect(func(kind: String, _it: Dictionary) -> void: got[0] = kind)
	var opens := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Open")
	(opens[1] as Button).pressed.emit()
	assert_eq(got[0], "message")
	s.free()


func test_lobby_shows_unread_and_level() -> void:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	var api := FakeApi.new()
	lobby.api = api
	add_child(lobby)
	await get_tree().process_frame
	lobby._set_me("nova")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(lobby._alerts_button.text, "Alerts (2)")
	assert_eq(lobby._me_button.text, "nova · Lv 5")
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)
