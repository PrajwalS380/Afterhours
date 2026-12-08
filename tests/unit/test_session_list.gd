extends "res://tests/test_case.gd"
## ACC-008: where I'm signed in, and "Sign out everywhere".


class Api:
	extends "res://tests/unit/test_account_screen.gd".FakeApi
	var signed_out := 0

	func sessions_list() -> Dictionary:
		var two_days := int(Time.get_unix_time_from_system() * 1000.0) - 2 * 86400000 - 60000
		return {"ok": true, "data": {"sessions": [{"label": "Pixel 7", "last_seen": two_days + 1, "current": true},
			{"label": "Android phone", "last_seen": two_days, "current": false}]}}

	func sign_out_everywhere() -> Dictionary:
		signed_out += 1
		return {"ok": true, "data": {"ok": true}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion()) \
		.map(func(b: Button) -> String: return b.text)


func _press(n: Node, text: String) -> void:
	for b in n.find_children("*", "Button", true, false):
		if b.text == text and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	assert_true(false, "no button " + text)


func test_lists_sessions_and_signs_out_everywhere_after_confirming() -> void:
	var api := Api.new()
	var s := AccountScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var l := _labels(s)
	assert_true(l.has("Pixel 7 · this phone"), str(l))
	assert_true(l.has("Android phone · last used 2 days ago"))
	_press(s, "Sign out everywhere")
	assert_eq(api.signed_out, 0, "asks first")
	assert_true(_buttons(s).has("Yes, sign out everywhere") and _buttons(s).has("Cancel"))
	var token := BackendService.session_token
	var uid := BackendService.user_id
	var st: int = BackendService.status
	await s.sign_out_everywhere()
	assert_eq(api.signed_out, 1)
	assert_eq(BackendService.session_token, "", "this phone is signed out too")
	assert_true(_labels(s).has("Signed out everywhere. Restart the app to sign in again on this phone."))
	BackendService.session_token = token
	BackendService.user_id = uid
	BackendService.status = st
	s.free()


func test_device_label_is_short_and_safe() -> void:
	assert_eq(BackendService.device_label("Pixel 7", "Android"), "Pixel 7")
	assert_eq(BackendService.device_label("Generic", "Android"), "Android phone")
	assert_eq(BackendService.device_label("<script>☃ Phone</script>", "Android"), "script Phonescript")
	assert_eq(BackendService.device_label("x".repeat(80), "Android").length(), 32)
	assert_eq(BackendService.device_label("", "Linux"), "Linux device")


func test_install_id_is_not_the_device_secret() -> void:
	var a := BackendService.get_install_id()
	assert_true(a.length() >= 16)
	assert_eq(BackendService.get_install_id(), a, "kept")
	assert_true(a != BackendService.get_device_id())
	assert_false(BackendService.get_device_id().contains(a))
