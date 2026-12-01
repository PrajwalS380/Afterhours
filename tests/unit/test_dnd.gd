extends "res://tests/test_case.gd"
## Do not disturb and quiet hours in the profile screen (PHN-008, B-24 client).


class FakeApi:
	extends RefCounted
	var calls: Array = []

	func dnd_get() -> Dictionary:
		return {"ok": true, "data": {"dnd": false, "until": 0, "quiet": null, "tz_offset_min": 330, "calls_off": [], "active": false}}

	func dnd_set(fields: Dictionary) -> Dictionary:
		calls.append(fields)
		if fields.has("quiet") and typeof(fields.quiet) == TYPE_DICTIONARY and fields.quiet.start == "bad":
			return {"ok": false, "error": "Use a time like 22:00."}
		return {"ok": true, "data": {"dnd": fields.get("dnd", false), "quiet": fields.get("quiet"), "active": fields.get("dnd", false)}}


func _screen(api: FakeApi) -> ProfileScreen:
	var s := ProfileScreen.new()
	s.api = api
	s._message = Label.new()
	return s


func test_quiet_value() -> void:
	assert_eq(ProfileScreen.quiet_value(null), "off")
	assert_eq(ProfileScreen.quiet_value({"start": "22:00", "end": "08:00"}), "22:00-08:00")


func test_switch_and_quiet_hours() -> void:
	var api := FakeApi.new()
	var s := _screen(api)
	await s.set_dnd({"dnd": true, "until": 0})
	assert_eq(s._message.text, "Saved. Do not disturb is on right now.")
	await s.set_quiet("23:00-07:00")
	var last: Dictionary = api.calls[api.calls.size() - 1]
	assert_eq(last.quiet, {"start": "23:00", "end": "07:00"})
	assert_true(last.has("tz_offset_min"), "quiet hours follow the phone's clock")
	await s.set_quiet("off")
	assert_eq(api.calls[api.calls.size() - 1], {"quiet": null})
	await s.set_dnd({"quiet": {"start": "bad", "end": "x"}})
	assert_eq(s._message.text, "Use a time like 22:00.")
	s._message.free()
	s.free()
