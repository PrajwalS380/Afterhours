extends "res://tests/test_case.gd"
## PHN-001: the phone — Chats, Calls, Dates, Memories, Contacts, Evidence, Settings; read-only chats in a match.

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

	func case_file_templates() -> Dictionary:
		return {"ok": true, "data": {"templates": []}}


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


func test_home_has_the_seven_apps() -> void:
	var p := await _phone(Api.new())
	var b := _texts(p, "Button")
	for app in ["Chats", "Calls", "Dates", "Memories", "Contacts", "Evidence", "Settings"]:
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


func test_it_looks_like_a_phone() -> void:
	var p := await _phone(Api.new())
	assert_true(p.find_child("Handset", true, false) != null, "a handset, not a page (AC3)")
	assert_true(p.find_child("Wallpaper", true, false) != null)
	assert_true(p.find_child("HomeBar", true, false) != null)
	var clock := p.find_child("Clock", true, false) as Label
	assert_true(clock != null and RegEx.create_from_string("^\\d\\d:\\d\\d$").search(clock.text) != null, "the status bar clock")
	var chats := p.find_child("App_chats", true, false) as PhoneKit.AppIcon
	assert_true(chats != null and chats.glyph == "chat", "apps are icons with pictograms")
	assert_true(chats.get_combined_minimum_size().x < 140.0, "an icon's size never comes from its hidden text")
	for pair in [["Settings", "gear"], ["Something new", ""]]:   # unknown rows fall back to a letter
		var icon := PhoneKit.icon_for(pair[0])
		assert_eq(icon.glyph, pair[1])
		icon.free()
	p.free()


## AC1: the Evidence app opens Case Files (and from there the boards); a case started there starts the match.
func test_evidence_opens_case_files() -> void:
	var p := await _phone(Api.new())
	var cf: Control = await p.open_app("evidence")
	assert_true(cf is CaseFilesScreen)
	var got := [{}]
	p.case_play_requested.connect(func(c: Dictionary) -> void: got[0] = c)
	cf.play_requested.emit({"id": "pier4"})
	assert_eq(got[0].get("id", ""), "pier4", "the lobby gets the case to start")
	p.free()
