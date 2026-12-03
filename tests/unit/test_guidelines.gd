extends "res://tests/test_case.gd"
## SAF-014: Community rules from Settings (AC5) and again before Open to dating (AC2).


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var mode := "just_play"

	func discovery_get() -> Dictionary:
		return {"ok": true, "data": {"mode": mode, "prefs": {}}}

	func discovery_set(m: String, prefs := {}) -> Dictionary:
		calls.append(["set", m])
		mode = m
		return {"ok": true, "data": {"ok": true, "mode": m}}

	func discovery_browse(m: String, cursor: Variant = null) -> Dictionary:
		return {"ok": true, "data": {"people": [], "cursor": null}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false)


func test_settings_has_community_rules_link() -> void:
	var holder := Control.new()
	add_child(holder)
	var panel := SettingsPanel.new()
	holder.add_child(panel)
	assert_true(_buttons(panel).any(func(b: Button) -> bool: return b.text == "Community rules"), "AC5: the link")
	var g := panel.open_rules()
	assert_false(panel.visible)
	assert_true(_labels(g).has(LegalTexts.GUIDELINES), "the current rules")
	assert_true(_labels(g).has(LegalTexts.SUMMARY), "summary first, for players who skip reading")
	assert_false(_buttons(g).any(func(b: Button) -> bool: return b.text.begins_with("I've read")), "just a reader here")
	g.closed.emit()
	assert_true(panel.visible, "back to settings")
	holder.free()


func test_rules_before_open_to_dating() -> void:
	var api := FakeApi.new()
	var s := DiscoveryScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await s.set_mode("dating")
	assert_false(api.calls.has(["set", "dating"]), "not switched before the rules")
	var views := s.find_children("*", "GuidelinesView", true, false)
	assert_eq(views.size(), 1, "AC2: the rules are shown")
	var g: GuidelinesView = views[0]
	var ok: Button = _buttons(g).filter(func(b: Button) -> bool: return b.text.begins_with("I've read"))[0]
	ok.pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(api.calls.has(["set", "dating"]), "agreeing switches the mode")
	assert_eq(s.mode, "dating")
	await s.set_mode("friends")
	assert_true(api.calls.has(["set", "friends"]), "other modes need no rules step")
	s.free()
