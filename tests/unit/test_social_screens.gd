extends "res://tests/test_case.gd"
## Social screens (Step 2.2) against a fake server: username picker, profile and privacy, delete account.


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var taken := ["nova"]
	var profile := {"found": true, "has_username": true, "username": "night_owl", "vibe": ["chill"],
		"joined": 1764547200000, "privacy": {"online_status": "connections", "connection_requests": "played_with",
		"match_history": "connections", "crew": "everyone"}}

	func username_check(name: String) -> Dictionary:
		calls.append(["username_check", name])
		if taken.has(name.to_lower()):
			return {"ok": true, "data": {"available": false, "reason": "taken", "message": "Someone already has that name."}}
		return {"ok": true, "data": {"available": true}}

	func username_set(name: String) -> Dictionary:
		calls.append(["username_set", name])
		return {"ok": true, "data": {"ok": true, "username": name}}

	func profile_get(_user_id := "") -> Dictionary:
		calls.append(["profile_get"])
		return {"ok": true, "data": profile}

	func privacy_set(fields: Dictionary) -> Dictionary:
		calls.append(["privacy_set", fields])
		return {"ok": true, "data": {"ok": true}}

	func profile_update(fields: Dictionary) -> Dictionary:
		calls.append(["profile_update", fields])
		return {"ok": true, "data": {"ok": true}}

	func account_delete() -> Dictionary:
		calls.append(["account_delete"])
		return {"ok": true, "data": {"ok": true}}


func _picker(api: FakeApi) -> UsernamePicker:
	var p := UsernamePicker.new()
	p.api = api
	add_child(p)
	return p


func test_picker_checks_and_saves() -> void:
	var api := FakeApi.new()
	var p := _picker(api)
	p.type_name("ab")
	await p.check_now()
	assert_true(p._save.disabled, "too short")
	assert_eq(api.calls.size(), 0, "no server call for an obviously short name")
	p.type_name("Nova")
	await p.check_now()
	assert_true(p._save.disabled, "taken")
	assert_true(p._status.text.contains("already"), p._status.text)
	p.type_name("moth_99")
	await p.check_now()
	assert_false(p._save.disabled)
	var got := [""]
	p.saved.connect(func(n: String) -> void: got[0] = n)
	await p.save()
	assert_eq(got[0], "moth_99")
	assert_eq(api.calls.back(), ["username_set", "moth_99"])
	p.free()


func test_first_time_picker_has_no_back_button() -> void:
	var p := UsernamePicker.new()
	p.api = FakeApi.new()
	p.first_time = true
	add_child(p)
	var back: Button = p.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.contains("Back"))[0]
	assert_false(back.visible, "a name is needed before going on")
	p.free()


func test_profile_shows_and_saves_privacy() -> void:
	var api := FakeApi.new()
	var s := ProfileScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := s.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(labels.has("night_owl"), "username shown")
	await s.set_privacy("online_status", "nobody")
	assert_eq(api.calls.back(), ["privacy_set", {"online_status": "nobody"}])
	s.free()


func test_vibes_limited_to_three() -> void:
	var api := FakeApi.new()
	var s := ProfileScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	for v in SocialApi.VIBES:
		(s._vibe_buttons[v] as Button).set_pressed_no_signal(true)
	await s._save_vibes()
	assert_false(api.calls.any(func(c: Array) -> bool: return c[0] == "profile_update"), "4 tags are refused before asking the server")
	(s._vibe_buttons["talker"] as Button).set_pressed_no_signal(false)
	await s._save_vibes()
	assert_eq(api.calls.back(), ["profile_update", {"vibe": ["chill", "tryhard", "night owl"]}])
	s.free()


func test_delete_needs_the_exact_word() -> void:
	var api := FakeApi.new()
	var s := ProfileScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	s.type_delete("delete")
	await s.delete_account()
	assert_false(api.calls.any(func(c: Array) -> bool: return c[0] == "account_delete"), "lowercase isn't enough")
	var deleted := [false]
	s.account_deleted.connect(func() -> void: deleted[0] = true)
	s.type_delete("DELETE")
	await s.delete_account()
	assert_true(deleted[0])
	s.free()
