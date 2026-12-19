extends "res://tests/test_case.gd"
## DATE-012 / D-1208: the check-in also reaches a closed app through the AfterhoursPhone plugin's local reminders.


class FakePhone:
	var allowed := false
	var asked := 0
	var alarms := {}                     ## id → [at, title, body]

	func canNotify() -> bool:
		return allowed

	func askNotify() -> void:
		asked += 1

	func scheduleReminder(id: int, at: int, title: String, body: String) -> bool:
		alarms[id] = [at, title, body]
		return true

	func cancelReminder(id: int) -> void:
		alarms.erase(id)


func _reset() -> void:
	PhoneReminders.plugin_override = null
	CheckIn.cancel()


func test_no_plugin_does_nothing() -> void:
	_reset()
	assert_false(PhoneReminders.available())
	assert_false(PhoneReminders.can_notify())
	assert_false(PhoneReminders.set_check_in(5000, 600))
	PhoneReminders.clear_check_in()          # no error
	CheckIn.schedule(30, 1000)
	assert_eq(CheckIn.scheduled_at(), 2800, "the in-app check-in works without the plugin")
	_reset()


func test_check_in_sets_both_reminders_and_fine_clears_them() -> void:
	_reset()
	var p := FakePhone.new()
	PhoneReminders.plugin_override = p
	CheckIn.schedule(60, 1000)
	assert_eq(p.asked, 1, "asks for notification permission when a check-in is set")
	assert_eq(p.alarms.size(), 2)
	assert_eq(p.alarms[PhoneReminders.CHECK_IN_FIRST][0], 1000 + 3600)
	assert_eq(p.alarms[PhoneReminders.CHECK_IN_SECOND][0], 1000 + 3600 + CheckIn.SECOND_AFTER_S)
	for id in p.alarms:
		var body: String = p.alarms[id][2]
		assert_eq(p.alarms[id][1], "AFTERHOURS", "discreet title")
		assert_true(body.contains("okay"))
	CheckIn.answer_fine()
	assert_eq(p.alarms.size(), 0, "I'm fine removes both reminders")
	_reset()


func test_cancel_clears_and_permission_not_asked_twice() -> void:
	_reset()
	var p := FakePhone.new()
	p.allowed = true
	PhoneReminders.plugin_override = p
	CheckIn.schedule(30, 1000)
	assert_eq(p.asked, 0, "already allowed: no question")
	assert_true(PhoneReminders.can_notify())
	CheckIn.cancel()
	assert_eq(p.alarms.size(), 0)
	_reset()


func test_panel_hint_when_notifications_are_off() -> void:
	_reset()
	var p := FakePhone.new()
	PhoneReminders.plugin_override = p
	CheckIn.schedule(30)
	var panel := CheckInPanel.new()
	add_child(panel)
	await get_tree().process_frame
	assert_true(panel.find_child("NotifyHint", true, false) != null, "tells the player to allow notifications")
	panel.queue_free()
	p.allowed = true
	var panel2 := CheckInPanel.new()
	add_child(panel2)
	await get_tree().process_frame
	assert_true(panel2.find_child("NotifyHint", true, false) == null)
	panel2.queue_free()
	_reset()
