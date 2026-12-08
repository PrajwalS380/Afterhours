class_name OnboardingFlow
extends RefCounted
## Enter the Night (DR-004): which scenes a player still needs, in a fixed order that can't be skipped or
## reordered (AC1). The server decides (DR-005, DR-006); this only reads its answers. Also keeps the phone's copy
## of the under-18 lock so a second try goes straight to the lock screen, even offline (AC3).

enum Step { LOCKED, DOOR, TABLE, MIRROR, WALL, JACKET }
const ORDER := [Step.DOOR, Step.TABLE, Step.MIRROR, Step.WALL, Step.JACKET]
const LOCK_PATH := "user://age_lock.cfg"
const LOCK_DAYS := 30
const PAPERS := ["terms", "privacy", "guidelines"]

static var lock_path := LOCK_PATH          ## tests use their own file


## `status`: {blocked_until (ms), adult, need: [papers still to accept], has_name, has_look}.
## Returns the steps to play, in order. Returning players with everything done get [] (AC11); when only a paper
## changed, just the table (AC12). The jacket only closes a first-time walk through the mirror or the wall.
static func steps(status: Dictionary, now_ms := -1) -> Array:
	if now_ms < 0:
		now_ms = int(Time.get_unix_time_from_system() * 1000.0)
	if locked_until(now_ms) > now_ms or int(status.get("blocked_until", 0)) > now_ms:
		return [Step.LOCKED]
	var out: Array = []
	if not bool(status.get("adult", false)):
		out.append(Step.DOOR)
	if not (status.get("need", []) as Array).is_empty() or not bool(status.get("adult", false)):
		out.append(Step.TABLE)
	if not bool(status.get("has_look", false)):
		out.append(Step.MIRROR)
	if not bool(status.get("has_name", false)):
		out.append(Step.WALL)
	if Step.MIRROR in out or Step.WALL in out:
		out.append(Step.JACKET)
	return out


## Papers to show at the table: only the changed ones for a returning player (AC12), all three otherwise.
static func papers_to_show(status: Dictionary) -> Array:
	var need: Array = status.get("need", [])
	if need.is_empty() or not bool(status.get("adult", false)):
		return PAPERS.duplicate()
	return PAPERS.filter(func(p: String) -> bool: return p in need)


# ---------------------------------------------------------------- dates (AC2)

static func is_leap(y: int) -> bool:
	return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


static func days_in(month: int, year: int) -> int:
	if month == 2:
		return 29 if is_leap(year) else 28
	return 30 if month in [4, 6, 9, 11] else 31


## Only real calendar dates, not in the future, not before 1900.
static func valid_date(y: int, m: int, d: int, now_year := -1) -> bool:
	if now_year < 0:
		now_year = int(Time.get_datetime_dict_from_system().year)
	return y >= 1900 and y <= now_year and m >= 1 and m <= 12 and d >= 1 and d <= days_in(m, y)


static func iso(y: int, m: int, d: int) -> String:
	return "%04d-%02d-%02d" % [y, m, d]


## Parses "YYYY-MM-DD" typed into the plain date field (screen readers); [] if it isn't a real date.
static func parse_iso(text: String) -> Array:
	var p := text.strip_edges().split("-")
	if p.size() != 3 or not (p[0].is_valid_int() and p[1].is_valid_int() and p[2].is_valid_int()):
		return []
	var y := int(p[0])
	var m := int(p[1])
	var d := int(p[2])
	return [y, m, d] if valid_date(y, m, d) else []


## The order of the wheels for the phone's locale: "dmy", "mdy" or "ymd".
static func locale_order(locale: String) -> String:
	var l := locale.to_lower()
	if l in ["en_us", "en_ph", "en_ca"] or l.begins_with("en_us"):
		return "mdy"
	for p in ["ja", "zh", "ko", "hu", "lt", "mn"]:
		if l == p or l.begins_with(p + "_"):
			return "ymd"
	return "dmy"


# ---------------------------------------------------------------- under-18 lock (AC3)

static func save_lock(until_ms: int) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("age", "locked_until", until_ms)   # only a time: no date of birth, nothing about the person
	cfg.save(lock_path)


static func locked_until(_now_ms := 0) -> int:
	var cfg := ConfigFile.new()
	if cfg.load(lock_path) != OK:
		return 0
	return int(cfg.get_value("age", "locked_until", 0))


static func lock_from_server(blocked_until: int, now_ms: int) -> int:
	return blocked_until if blocked_until > now_ms else now_ms + LOCK_DAYS * 24 * 3600 * 1000
