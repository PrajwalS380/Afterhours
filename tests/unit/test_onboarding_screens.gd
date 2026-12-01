extends "res://tests/test_case.gd"
## Onboarding screens (Step 2.4): age gate (ACC-004) and consent (ACC-005) against a fake server.


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var adult_years := 18

	func age_confirm(dob: String) -> Dictionary:
		calls.append(["age_confirm", dob])
		var year := int(dob.substr(0, 4))
		var adult := int(Time.get_date_dict_from_system().year) - year > adult_years
		return {"ok": true, "data": {"ok": true, "adult": adult, "blocked_until": 0 if adult else 999}}

	func consent_set(versions: Dictionary, analytics: bool, marketing: bool) -> Dictionary:
		calls.append(["consent_set", versions, analytics, marketing])
		return {"ok": true, "data": {"ok": true}}


func test_age_gate_needs_a_full_date() -> void:
	var api := FakeApi.new()
	var g := AgeGate.new()
	g.api = api
	add_child(g)
	await g.submit()
	assert_eq(api.calls.size(), 0, "nothing picked → nothing sent")
	g.pick(5, 4, "1995")
	assert_eq(g.chosen_date(), "1995-04-05")
	var ok := [false]
	g.passed.connect(func() -> void: ok[0] = true)
	await g.submit()
	assert_true(ok[0])
	assert_eq(api.calls[0], ["age_confirm", "1995-04-05"])
	g.free()


func test_age_gate_blocks_minors() -> void:
	var api := FakeApi.new()
	var g := AgeGate.new()
	g.api = api
	add_child(g)
	var this_year := int(Time.get_date_dict_from_system().year)
	g.pick(1, 1, str(this_year - 15))
	var blocked := [false]
	g.blocked.connect(func(_u: int) -> void: blocked[0] = true)
	await g.submit()
	assert_true(blocked[0])
	g.free()


func test_age_gate_year_list_starts_at_13_years_ago() -> void:
	var g := AgeGate.new()
	g.api = FakeApi.new()
	add_child(g)
	var this_year := int(Time.get_date_dict_from_system().year)
	assert_eq(g._year.get_item_text(1), str(this_year - 13), "nobody younger can even be picked")
	g.free()


func test_consent_requires_agreement_and_keeps_optional_choices_off() -> void:
	var api := FakeApi.new()
	var c := ConsentScreen.new()
	c.api = api
	c.versions = {"terms": "v1", "privacy": "v1", "guidelines": "v1"}
	add_child(c)
	assert_false(c._analytics.button_pressed, "optional statistics off by default")
	assert_false(c._marketing.button_pressed, "news off by default")
	await c.submit()
	assert_eq(api.calls.size(), 0, "not agreed → nothing sent")
	c.set_choices(true, true, false)
	var ok := [false]
	c.accepted.connect(func() -> void: ok[0] = true)
	await c.submit()
	assert_true(ok[0])
	assert_eq(api.calls[0], ["consent_set", {"terms": "v1", "privacy": "v1", "guidelines": "v1"}, true, false])
	c.open_reader(LegalTexts.PRIVACY)
	assert_true(c._reader != null and c._reader.is_inside_tree(), "full text one tap away")
	c.free()
