extends "res://tests/test_case.gd"
## DATE-012 (D-1175): date check-in, all on the phone.


func _reset() -> void:   # the runner has no setup hooks: each test calls this first and last
	CheckIn.cancel()
	CheckIn.set_trusted("", "")
	CheckInWatch.check()


func test_schedule_due_and_second_prompt() -> void:
	_reset()
	CheckIn.schedule(30, 1000)
	assert_eq(CheckIn.scheduled_at(), 1000 + 1800)
	assert_eq(CheckIn.due(1000 + 1799), "none")
	assert_eq(CheckIn.due(1000 + 1800), "first")
	assert_eq(CheckIn.due(1000 + 1800 + CheckIn.SECOND_AFTER_S), "second", "no answer → asked again")
	CheckIn.answer_fine()
	assert_eq(CheckIn.due(1000 + 9999), "none")
	_reset()


func test_trusted_contact_stays_on_the_phone() -> void:
	_reset()
	CheckIn.set_trusted("  Asha  ", "+91 98765-43210")
	assert_eq(CheckIn.trusted(), {"name": "Asha", "number": "+919876543210"})
	assert_eq(CheckIn.clean_number("9+1abc"), "91")
	_reset()


func test_card_asks_and_fine_clears_it() -> void:
	_reset()
	CheckIn.schedule(30, 1000)
	CheckInWatch.check(1000 + 1800)
	assert_eq(CheckInWatch.shown, "first")
	assert_true(CheckInWatch.card != null)
	CheckInWatch.check(1000 + 1800 + 600)
	assert_eq(CheckInWatch.shown, "second")
	CheckInWatch.fine()
	assert_eq(CheckInWatch.shown, "none")
	assert_eq(CheckIn.scheduled_at(), 0)
	_reset()


func test_help_works_offline_with_emergency_first() -> void:
	_reset()
	CheckIn.set_trusted("Asha", "9876543210")
	var p := CheckInPanel.new()
	p.help_only = true
	add_child(p)
	await get_tree().process_frame
	var buttons: Array = p.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text.begins_with("Call"))
	assert_true((buttons[0] as Button).text.begins_with("Call 112"), "emergency number first")
	(p.find_child("CallTrusted", true, false) as Button).pressed.emit()
	assert_eq(p.opened_links, ["tel:9876543210"])
	p.free()
	_reset()


func test_schedule_from_the_screen() -> void:
	_reset()
	var p := CheckInPanel.new()
	add_child(p)
	await get_tree().process_frame
	(p.find_child("In60", true, false) as Button).pressed.emit()
	assert_between(float(CheckIn.scheduled_at() - CheckIn.now_s()), 3590.0, 3600.0)
	p.free()
	_reset()
