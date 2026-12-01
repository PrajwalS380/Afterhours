extends "res://tests/test_case.gd"
## Memory Book (PRO-006, B-21 client) against a fake server.


class FakeApi:
	extends RefCounted
	var fail := false

	func memory_book(with_user: String) -> Dictionary:
		if fail:
			return {"ok": false, "error": "Not found."}
		return {"ok": true, "data": {"with": {"user_id": with_user, "username": "nova"}, "since": 1796000000000,
			"chemistry": {"percent": 55, "matches": 12, "extractions": 9},
			"matches": [{"match_id": "m2", "at": 1796100000000, "placement": 2, "teams": 6, "extracted": {"me": true, "them": false}}],
			"entries": [{"type": "chemistry", "at": 1796100000000, "data": {"percent": 50}},
				{"type": "connected", "at": 1796000000000, "data": {"matches": 2, "extractions": 1}}]}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_entry_and_match_text() -> void:
	assert_eq(MemoryBookScreen.entry_text({"type": "connected", "data": {"matches": 2}}), "You connected after 2 matches together")
	assert_eq(MemoryBookScreen.entry_text({"type": "connected", "data": {"matches": 0}}), "You connected")
	assert_eq(MemoryBookScreen.entry_text({"type": "date", "data": {"first": true, "spot": "rooftop"}}), "First date on the rooftop")
	assert_eq(MemoryBookScreen.entry_text({"type": "extractions_together", "data": {"count": 1}}), "First extraction together")
	assert_eq(MemoryBookScreen.entry_text({"type": "matches_together", "data": {"count": 25}}), "25 matches together")
	assert_eq(MemoryBookScreen.match_text({"placement": 2, "teams": 6, "extracted": {"me": true, "them": true}}), "#2 of 6 · both got out")
	assert_eq(MemoryBookScreen.match_text({"placement": 5, "teams": 6, "extracted": {"me": false, "them": false}}), "#5 of 6 · neither got out")


func test_shows_the_book() -> void:
	var s := MemoryBookScreen.new()
	s.api = FakeApi.new()
	s.other_id = "11111111-1111-1111-1111-111111111111"
	s.other_name = "nova"
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := _labels(s)
	assert_true(labels.has("Chemistry 55% · 12 matches · 9 extractions together"))
	assert_true(labels.any(func(l: String) -> bool: return l.ends_with("Chemistry reached 50%")))
	assert_true(labels.any(func(l: String) -> bool: return l.ends_with("#2 of 6 · you got out")))
	s.queue_free()


func test_not_found() -> void:
	var api := FakeApi.new()
	api.fail = true
	var s := MemoryBookScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(s._message.text, "Not found.")
	s.queue_free()
