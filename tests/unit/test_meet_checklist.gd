extends "res://tests/test_case.gd"
## DATE-011 (D-1066): the meeting checklist comes before "we plan to meet" every time, warns when someone isn't
## verified, links to the safety center, and never asks for a location.


class Api:
	extends RefCounted
	var calls: Array = []
	var st := {"me": false, "both": false, "verified": {"me": true, "them": false},
		"checks": ["verified", "video_call", "public_place", "trusted_contact"]}

	func meet_plan_status(w: String) -> Dictionary:
		return {"ok": true, "data": st.duplicate(true)}

	func meet_plan_set(w: String, checks: Array) -> Dictionary:
		calls.append(["set", checks.duplicate()])
		st.me = true
		return {"ok": true, "data": st.duplicate(true)}

	func meet_plan_clear(w: String) -> Dictionary:
		calls.append(["clear"])
		st.me = false
		return {"ok": true, "data": st.duplicate(true)}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


func _open(api: Api) -> MeetChecklist:
	var m := MeetChecklist.new()
	m.api = api
	m.other_id = "x"
	m.other_name = "nova"
	add_child(m)
	await get_tree().process_frame
	await get_tree().process_frame
	return m


func test_checklist_before_the_mark() -> void:
	var api := Api.new()
	var m := await _open(api)
	assert_true(_labels(m).has("nova hasn't verified their selfie yet. Be extra careful: they may not be who they say they are."))
	var go := m.find_child("MarkMeet", true, false) as Button
	assert_true(go.disabled, "not until every box is ticked")
	await m.mark()
	assert_true(api.calls.is_empty(), "skipping does nothing")
	for k in MeetChecklist.CHECKS:
		(m.find_child("Check_" + k, true, false) as CheckButton).button_pressed = true
	assert_false(go.disabled)
	await m.mark()
	assert_eq(api.calls[-1][0], "set")
	assert_eq((api.calls[-1][1] as Array).size(), 4)
	await get_tree().process_frame
	assert_true(_labels(m).has("You've marked it. If nova marks it too, it goes in your Memory Book."))
	assert_true(m.ticked.is_empty(), "the checklist starts fresh next time (shown again)")
	await m.unmark()
	assert_eq(api.calls[-1], ["clear"])
	m.free()


func test_safety_center_link_and_no_location() -> void:
	var m := await _open(Api.new())
	var sc := m.open_safety()
	await get_tree().process_frame
	assert_true(sc is SafetyCenter, "links to the safety center (AC2)")
	sc.closed.emit()
	var text := " ".join(_labels(m)).to_lower() + " ".join(MeetChecklist.CHECKS.map(func(k: String) -> String: return MeetChecklist.check_text(k))).to_lower()
	assert_false(text.contains("share your location") and not text.contains("never share"), "never asks for a location")
	assert_true(_labels(m).any(func(l: String) -> bool: return l.begins_with("Never share your live location")))
	m.free()


func test_memory_book_line() -> void:
	assert_eq(MemoryBookScreen.entry_text({"type": "planning_to_meet", "data": {}}), "You both planned to meet")


func test_translated() -> void:
	var was := TranslationServer.get_locale()
	TranslationServer.set_locale("hi")
	var hi := MeetChecklist.check_text("public_place")
	TranslationServer.set_locale(was)
	assert_true(hi.begins_with("हम"), "Hindi checklist (AC4): %s" % hi)
