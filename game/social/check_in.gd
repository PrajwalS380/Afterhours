class_name CheckIn
extends RefCounted
## Date check-in (DATE-012, D-1175). Before or during a date a player asks "check on me in 30/60/90 minutes". At that
## time the app shows a quiet "Are you okay?" card; no answer in 10 minutes → a second, firmer card (edge case). All of
## it lives only on this phone: the time, and an optional trusted contact (name + number) the player types in. Nothing
## goes to the server, and no location is ever read (AC3). The help screen works offline (AC4).
## While the app is closed, the AfterhoursPhone plugin shows the same question as a phone notification (PhoneReminders,
## D-1208); builds without the plugin keep the in-app card only.

const SECOND_AFTER_S := 600              ## no answer → a second prompt 10 minutes later
const CHOICES := [30, 60, 90]            ## minutes
const SECTION := "safety"


static func now_s() -> int:
	return int(Time.get_unix_time_from_system())


## Schedules a check-in `minutes` from `now`.
static func schedule(minutes: int, now := -1) -> void:
	now = now_s() if now < 0 else now
	Settings.set_value(SECTION, "check_in_at", now + minutes * 60)
	Settings.set_value(SECTION, "check_in_second", false)
	PhoneReminders.ask_permission()
	PhoneReminders.set_check_in(now + minutes * 60, SECOND_AFTER_S)
	_count("scheduled")


static func cancel() -> void:
	Settings.set_value(SECTION, "check_in_at", 0)
	Settings.set_value(SECTION, "check_in_second", false)
	PhoneReminders.clear_check_in()


## When the next check-in is (unix seconds), 0 = none.
static func scheduled_at() -> int:
	var v = Settings.get_value(SECTION, "check_in_at")
	return int(v) if v != null else 0


## "none", "first" (time's up) or "second" (time's up and 10 minutes without an answer).
static func due(now := -1) -> String:
	now = now_s() if now < 0 else now
	var at := scheduled_at()
	if at <= 0 or now < at:
		return "none"
	return "second" if now >= at + SECOND_AFTER_S else "first"


## "I'm fine": the check-in is over.
static func answer_fine() -> void:
	cancel()
	_count("answered")


static func trusted() -> Dictionary:
	var n = Settings.get_value(SECTION, "trusted_name")
	var p = Settings.get_value(SECTION, "trusted_number")
	return {"name": str(n) if n != null else "", "number": str(p) if p != null else ""}


## Keeps a trusted contact on this phone only. The number is cleaned to digits and a leading +.
static func set_trusted(contact_name: String, number: String) -> void:
	Settings.set_value(SECTION, "trusted_name", contact_name.strip_edges().left(40))
	Settings.set_value(SECTION, "trusted_number", clean_number(number))


static func clean_number(number: String) -> String:
	var out := ""
	for i in number.length():
		var ch := number[i]
		if ch.is_valid_int() or (ch == "+" and out == ""):
			out += ch
	return out.left(16)


## Telemetry: counts only (scheduled, answered), never times or people.
static func _count(what: String) -> void:
	var key := "check_ins_" + what
	var v = Settings.get_value(SECTION, key)
	Settings.set_value(SECTION, key, (int(v) if v != null else 0) + 1)
