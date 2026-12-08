class_name PlayToday
extends RefCounted
## How long this phone has had the game open today (DR-049 AC9, D-48 healthy play). Kept on the phone only, by real
## calendar day; nothing is sent anywhere. Used for one gentle line in the night report after about 3 hours —
## never for streaks, warnings or rewards.

const HEALTHY_S := 3 * 3600


static func today() -> String:
	return Time.get_date_string_from_system()


## Adds play time (called every few minutes while the app is in the foreground).
static func add(seconds: int, day := "") -> void:
	var d := day if day != "" else today()
	var saved = Settings.get_value("profile", "play_day")
	var total := int(Settings.get_value("profile", "play_today_s")) if str(saved) == d else 0
	if str(saved) != d:
		Settings.set_value("profile", "play_day", d)
	Settings.set_value("profile", "play_today_s", total + maxi(seconds, 0))


static func seconds_today(day := "") -> int:
	var d := day if day != "" else today()
	return int(Settings.get_value("profile", "play_today_s")) if str(Settings.get_value("profile", "play_day")) == d else 0


static func healthy_note(day := "") -> String:
	return UiKit.t("The city will still be here tomorrow.") if seconds_today(day) >= HEALTHY_S else ""
