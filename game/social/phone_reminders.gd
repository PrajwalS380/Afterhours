class_name PhoneReminders
extends RefCounted
## Local reminders on this phone (DATE-012, D-1208), through the AfterhoursPhone Android plugin
## (tools/android/plugins/afterhours_phone, packed into release builds by addons/afterhours_phone).
## The date check-in sets two: "Are you okay?" at the chosen time and "Checking again" 10 minutes later, so the
## question reaches the player even with the app closed. Answering or cancelling removes both.
## Without the plugin (debug APKs, desktop, tests) every call does nothing and the in-app card still works.
## The text is discreet: it never names a date, a person or a place.

const PLUGIN := "AfterhoursPhone"
const CHECK_IN_FIRST := 4101
const CHECK_IN_SECOND := 4102

static var plugin_override: Object       ## tests


static func _plugin() -> Object:
	if plugin_override:
		return plugin_override
	return Engine.get_singleton(PLUGIN) if Engine.has_singleton(PLUGIN) else null


static func available() -> bool:
	return _plugin() != null


## True when a reminder would really show (the player allowed notifications). False without the plugin.
static func can_notify() -> bool:
	var p := _plugin()
	return p != null and bool(p.call("canNotify"))


## Shows Android's "Allow notifications?" question if it hasn't been answered yet (Android 13+).
static func ask_permission() -> void:
	var p := _plugin()
	if p and not bool(p.call("canNotify")):
		p.call("askNotify")


## The check-in reminders for a check-in due at `at` (unix seconds). Returns true if they were set.
static func set_check_in(at: int, second_after_s: int) -> bool:
	var p := _plugin()
	if p == null:
		return false
	var ok := bool(p.call("scheduleReminder", CHECK_IN_FIRST, at, "AFTERHOURS", UiKit.t("Quick check: are you okay? Tap to answer.")))
	ok = bool(p.call("scheduleReminder", CHECK_IN_SECOND, at + second_after_s, "AFTERHOURS", UiKit.t("Checking again: are you okay? Tap to answer."))) and ok
	return ok


static func clear_check_in() -> void:
	var p := _plugin()
	if p == null:
		return
	p.call("cancelReminder", CHECK_IN_FIRST)
	p.call("cancelReminder", CHECK_IN_SECOND)
