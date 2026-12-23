extends "res://tests/test_case.gd"
## The first minute: it goes on with a touch, goes on without one, and ends with you awake in your room.


func _night() -> KvNight:
	KvWake.wanted = true
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_wake.json"
	get_tree().root.add_child(n)
	return n


func _tidy(n: KvNight) -> void:
	KvWake.wanted = false
	n.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_kv_wake.json"))


func test_touching_leads_through() -> void:
	await get_tree().process_frame
	var n := _night()
	await get_tree().process_frame
	await get_tree().process_frame
	var w := n.wake
	assert_true(w.is_on() and w.step == "ring" and not KvWake.wanted, "it begins once")
	assert_true(not n.walker.screen.enabled, "no buttons in the dark")
	assert_eq(n.case.say.text, "", "nobody speaks before the telephone")
	assert_eq(n.case.book.clues.size(), 0, "a new case")
	w.touch()
	assert_eq([w.step, n.case.say.text], ["speak", tr("Don't hang up.")])
	w.touch()
	assert_eq(n.case.say.text, tr("Don't hang up."), "one finger twice is one touch")
	w._process(0.6)
	w.touch()
	assert_eq(n.case.say.text, tr("You're the last of them."))
	w._process(0.6)
	w.touch()
	assert_eq(w.step, "flash")
	for i in 200:
		w._process(0.05)
	assert_true(not w.is_on() and not w.visible, "awake")
	assert_true(n.walker.screen.enabled and not n.walker.eye.first_person, "the controls and the view are yours again")
	assert_eq(n.case.say.text, tr("Look under the floor. Not fast. Carefully."))
	assert_true(n.lane.bulb < 0.75, "the bulb is still weak: %.2f" % n.lane.bulb)
	for i in 240:
		w._process(0.05)
	assert_eq(n.lane.bulb, 1.0, "the power is back")
	assert_true(n.minute < 0.05, "the night's clock waited")
	_tidy(n)


func test_it_goes_on_by_itself() -> void:
	await get_tree().process_frame
	var n := _night()
	var w := n.wake
	var s := 0.0
	while w.is_on() and s < 60.0:
		w._process(0.05)
		s += 0.05
	assert_true(s > KvWake.BY_ITSELF_S and s < 45.0, "nobody is stuck: %.0f s" % s)
	_tidy(n)


func test_lightning_is_safe_for_eyes() -> void:
	var ups := 0
	var was := 1.0
	for i in 100:
		var d := KvWake.dark_at(i * 0.01)
		ups += int(d < was - 0.5)
		was = d
	assert_true(ups <= 2, "never more than three flashes a second: %d" % ups)
	assert_eq(KvWake.dark_at(3.0), 1.0)


func test_the_telephone_is_on_your_left() -> void:
	var w := KvWake.ring()
	var left := 0.0
	var right := 0.0
	for i in range(0, w.data.size() >> 2, 3):
		left += absf(w.data.decode_s16(i * 4))
		right += absf(w.data.decode_s16(i * 4 + 2))
	assert_true(left > right * 2.0 and left / (w.data.size() / 12.0) > 900.0, "%.0f %.0f" % [left, right])
