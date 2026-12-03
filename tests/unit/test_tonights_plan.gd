extends "res://tests/test_case.gd"
## DR-015 tonight's plan and the role call (Stage A cut, D-1048): the card, the planning table and the phone.

const TEST_PATH := "user://test_tonights_plan_settings.cfg"


class FakeApi:
	extends RefCounted
	var role := "member"
	var calls: Array = []
	var plan := {}
	var suggestion = null
	var fail := false

	func crew_plan_get() -> Dictionary:
		if fail:
			return {"ok": false, "error": "No connection.", "data": {}}
		return {"ok": true, "error": "", "data": {"plan": plan if not plan.is_empty() else null, "suggestion": suggestion,
			"my_role": role, "targets": ["clue_hunt", "last_call"], "history": []}}

	func crew_plan_pin(p: Dictionary) -> Dictionary:
		calls.append(["pin", p])
		return {"ok": true, "error": "", "data": {}}

	func crew_plan_suggest(p: Dictionary) -> Dictionary:
		calls.append(["suggest", p])
		return {"ok": true, "error": "", "data": {}}

	func crew_plan_approve() -> Dictionary:
		calls.append(["approve"])
		return {"ok": true, "error": "", "data": {}}

	func crew_plan_answer(what: String, sid := "") -> Dictionary:
		calls.append(["answer", what, sid])
		var p := plan.duplicate(true)
		for s in p.slots:
			if s.id == sid and what == "in":
				s.user = {"username": "me"}
				s.mine = true
				p.my_slot = sid
		return {"ok": true, "error": "", "data": {"plan": p}}

	func crew_plan_cancel() -> Dictionary:
		calls.append(["cancel"])
		return {"ok": true, "error": "", "data": {}}

	func crew_plan_finish(outcome: String, _s := "") -> Dictionary:
		calls.append(["finish", outcome])
		return {"ok": true, "error": "", "data": {}}


static func _plan(start_in_s := 3600) -> Dictionary:
	return {"id": "p1", "target": "clue_hunt", "status": "pinned", "note": "Meet at the pier", "rev": 1,
		"start_at": int(Time.get_unix_time_from_system() + start_in_s) * 1000, "filled": 1, "my_slot": "", "i_cant": false,
		"locked": start_in_s < 300, "slots": [
			{"id": "s1", "role": "scout", "note": "", "user": {"username": "Rafi"}, "mine": false},
			{"id": "s2", "role": "carrier", "note": "fast hands", "user": null, "mine": false},
			{"id": "s3", "role": "cover", "note": "", "user": null, "mine": false}]}


func _texts(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_card_says_what_the_crew_needs_and_im_in_takes_it_in_one_tap() -> void:
	var card := RoleCallCard.new(_plan(), true)
	add_child(card)
	var texts := _texts(card)
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("Tonight: Clue Hunt at ") and t.ends_with("1 of 3 roles")))
	assert_true(texts.has("The crew needs you: Carrier"), "the first open role")
	var got := []
	card.answered.connect(func(a: String, s: String) -> void: got.append([a, s]))
	(card.find_child("ImIn", true, false) as Button).pressed.emit()
	(card.find_child("CantTonight", true, false) as Button).pressed.emit()
	assert_eq(got, [["in", "s2"], ["cant", ""]])
	assert_true(card.find_child("StartJob", true, false) == null, "no start button an hour before")
	card.free()


func test_offline_card_is_read_only_with_its_age() -> void:
	var card := RoleCallCard.new(_plan())
	card.read_only = true
	card.cached_at = int(Time.get_unix_time_from_system())
	card.render()
	add_child(card)
	assert_true(card.find_children("*", "Button", true, false).is_empty(), "no buttons offline (AC10)")
	assert_true(_texts(card).any(func(t: String) -> bool: return t.begins_with("No signal: last updated")))
	card.free()


func test_start_button_appears_at_the_start_and_names_the_target() -> void:
	var card := RoleCallCard.new(_plan(30))
	add_child(card)
	var got := []
	card.start_job.connect(func(t: String) -> void: got.append(t))
	(card.find_child("StartJob", true, false) as Button).pressed.emit()
	assert_eq(got, ["clue_hunt"])
	card.free()


func test_members_suggest_and_officers_pin_from_the_table() -> void:
	Settings.load_from_disk(TEST_PATH)
	for role in ["member", "officer"]:
		var api := FakeApi.new()
		api.role = role
		var t := PlanningTableScreen.new()
		t.api = api
		add_child(t)
		await get_tree().process_frame
		var go: Button = t.find_child("PinPlan", true, false)
		assert_eq(go.text, "Suggest it" if role == "member" else "Pin the plan")
		t.note = "Back gate"
		await t.pin()
		var sent: Dictionary = api.calls[0][1]
		assert_eq(api.calls[0][0], "suggest" if role == "member" else "pin")
		assert_eq(sent.slots.map(func(s: Dictionary) -> String: return s.role), ["scout", "carrier", "cover"])
		assert_eq(sent.note, "Back gate")
		assert_true(sent.start_at > Time.get_unix_time_from_system() * 1000.0 + 50 * 60000, "an hour ahead by default")
		t.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_roles_are_added_and_removed_in_the_editor() -> void:
	Settings.load_from_disk(TEST_PATH)
	var api := FakeApi.new()
	api.role = "leader"
	var t := PlanningTableScreen.new()
	t.api = api
	add_child(t)
	await get_tree().process_frame
	(t.find_child("AddRole_medic", true, false) as Button).pressed.emit()
	assert_eq(t.roles, ["scout", "carrier", "cover", "medic"])
	await get_tree().process_frame
	(t.find_child("Role_0", true, false) as Button).pressed.emit()
	assert_eq(t.roles, ["carrier", "cover", "medic"])
	t.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_officers_see_suggestions_cancel_and_finish() -> void:
	Settings.load_from_disk(TEST_PATH)
	var api := FakeApi.new()
	api.role = "officer"
	api.plan = _plan()
	api.suggestion = _plan()
	api.suggestion.by = {"username": "Nia"}
	var t := PlanningTableScreen.new()
	t.api = api
	add_child(t)
	await get_tree().process_frame
	var ok: Button = t.find_child("ApproveSuggestion", true, false)
	assert_true(ok != null and ok.text.contains("Nia"), "officers see the suggestion and who made it (AC1)")
	assert_true(t.find_child("CancelPlan", true, false) != null, "can call it off before the lock")
	await t.answer("in", "s2")
	assert_eq(api.calls.back(), ["answer", "in", "s2"])
	assert_eq(PlanningTableScreen.cached_plan().get("my_slot"), "s2", "the offline copy follows the answer")
	t.free()
	api.plan = _plan(-60)
	api.suggestion = null
	var t2 := PlanningTableScreen.new()
	t2.api = api
	add_child(t2)
	await get_tree().process_frame
	assert_true(t2.find_child("FinishSuccess", true, false) != null, "after the start: close it for the post-plan card (AC7)")
	assert_true(t2.find_child("PinPlan", true, false) == null, "no editing once it's locked")
	t2.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_table_shows_the_cached_plan_read_only_offline() -> void:
	Settings.load_from_disk(TEST_PATH)
	PlanningTableScreen.save_cache(_plan())
	var api := FakeApi.new()
	api.fail = true
	var t := PlanningTableScreen.new()
	t.api = api
	add_child(t)
	await get_tree().process_frame
	assert_true(t.offline)
	assert_true(t.find_child("PinPlan", true, false) == null and t.find_child("ImIn", true, false) == null)
	assert_true(_texts(t).any(func(x: String) -> bool: return x.begins_with("Tonight: Clue Hunt")))
	t.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_phone_opens_on_the_role_call() -> void:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	PlanningTableScreen.save_cache(_plan())
	var phone: Control = lobby.open_phone()
	var card: RoleCallCard = phone.find_child("RoleCallCard", true, false)
	assert_true(card != null and card.visible, "the plan is the first thing on the phone")
	assert_true(card.read_only, "offline here: the last copy, read-only")
	lobby._start_planned_job("last_call")
	assert_eq(Settings.get_value("profile", "mode"), "online", "the plan's mode")
	assert_true(lobby._page is PartyScreen, "the party's ready check launches it (AC6)")
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_alert_text_for_a_pinned_plan() -> void:
	assert_true(NotificationsScreen.describe({"type": "crew_plan", "data": {"kind": "pinned"}}).contains("role call"))
	assert_true(NotificationsScreen.describe({"type": "crew_plan", "data": {"kind": "cancelled"}}).contains("called off"))


func test_trial_members_answer_but_do_not_plan() -> void:
	Settings.load_from_disk(TEST_PATH)
	var api := FakeApi.new()
	api.role = "trial"
	api.plan = _plan()
	var t := PlanningTableScreen.new()
	t.api = api
	add_child(t)
	await get_tree().process_frame
	assert_true(t.find_child("PinPlan", true, false) == null, "DR-014 AC5: plans are read-only on a trial")
	assert_true(t.find_child("ImIn", true, false) != null, "but the trial job needs them in a role")
	t.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)
