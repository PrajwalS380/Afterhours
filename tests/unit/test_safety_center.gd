extends "res://tests/test_case.gd"
## SAF-015: block/report how-tos, meeting checklist, scam examples, helpline links.


class Api:
	extends RefCounted
	var ok := true

	func help_info() -> Dictionary:
		if not ok:
			return {"ok": false, "error": "offline"}
		return {"ok": true, "data": {"help": [{"name": "Women's helpline", "number": "181"},
			{"name": "Cyber crime helpline", "number": "1930", "web": "https://cybercrime.gov.in"}]}}


func _texts(n: Node, cls: String) -> Array:
	return n.find_children("*", cls, true, false).filter(func(c: Node) -> bool: return not c.is_queued_for_deletion()) \
		.map(func(c: Node) -> String: return c.text)


func _open(api: Api) -> SafetyCenter:
	var s := SafetyCenter.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_has_every_part() -> void:
	var s := await _open(Api.new())
	var l := _texts(s, "Label")
	for title in ["Block", "Mute", "Report", "I feel unsafe"]:
		assert_true(l.has(title), "how-to: " + title)
	assert_true(l.any(func(t: String) -> bool: return t.begins_with("✓ Meet in a busy public place")), "meeting checklist")
	assert_true(l.has("Money stories") and l.has("Fake staff"), "scam examples")
	var b := _texts(s, "Button")
	assert_true(b.has("Call 181 · Women's helpline"), "server helplines: " + str(b))
	assert_true(b.has("Open cybercrime.gov.in"))
	s._open("tel:181")
	assert_eq(s.opened_links, ["tel:181"])
	s.free()


func test_offline_uses_built_in_helplines() -> void:
	var api := Api.new()
	api.ok = false
	var s := await _open(api)
	assert_true(_texts(s, "Button").has("Call 112 · Emergency (police, ambulance, fire)"))
	s.free()
