class_name LastCallTuning
extends RefCounted
## Live tuning for LAST CALL and Clue Hunt (LC-014 AC3, D-1057). A game server reads a small JSON file at the start
## of EVERY match, so the owner can change power-cut times, loot weights, Cash amounts and so on for the next match
## without a new build. Every value is checked; one bad value and the whole file is ignored (the match plays with the
## built-in values and the server log says why). The server sends the values it used to the phones in the join, so
## timers on screen always match the server (no client/server mismatch).
##
## Same for every player in the match: tuning can never give anyone an advantage, paid or otherwise (ECO-006).
## Example file: docs/ops/tuning-example.json.

## key → [kind, ...limits]. Only these keys may be changed.
##   num: [min, max]   int: [min, max]   times: [min count, max count, min, max] (ascending)
##   ints: [count, min, max]   extractions: per id {open, close, seats}   loot: per tier {item: weight}
const SCHEMA := {
	"POWER_CUT_TIMES": ["times", 1, 6, 60.0, 900.0],
	"POWER_CUT_WARNING": ["num", 10.0, 120.0],
	"BLACKOUT_DRAIN": ["num", 0.0, 10.0],
	"EXTRACTIONS": ["extractions"],
	"EXTRACT_HOLD": ["num", 1.0, 15.0],
	"LOOT_TABLES": ["loot", 0, 20],
	"SAFE_CASH_AMOUNT": ["int", 0, 5000],
	"VAULT_HOLD": ["num", 2.0, 20.0],
	"VAULT_ALARM_TIME": ["num", 5.0, 90.0],
	"VAULT_CASH": ["ints", 2, 0, 5000],
	"BOUNTY_FROM": ["num", 60.0, 900.0],
	"BOUNTY_EVERY": ["num", 30.0, 300.0],
	"PAYPHONE_HOLD": ["num", 3.0, 30.0],
	"COURIER_TIMES": ["times", 0, 4, 30.0, 900.0],
	"COURIER_CASH": ["int", 0, 5000],
	"COURIER_SPEED": ["num", 1.0, 6.0],
	"BOT_VIEW_RANGE": ["num", 20.0, 90.0],
	"BOT_FOV_DEG": ["num", 60.0, 160.0],
	"BOT_REACTION_BONUS": ["num", 0.0, 1.0],
}

static var _defaults := {}
## The overrides in force, as given (already checked). Empty = built-in values.
static var current := {}


## Back to the built-in values.
static func reset() -> void:
	_snapshot()
	for key in _defaults:
		_config().set(key, _defaults[key].duplicate(true) if _defaults[key] is Array or _defaults[key] is Dictionary else _defaults[key])
	current = {}


## Resets, then applies `overrides` if every value is valid. Returns the problems (empty = applied).
static func apply(overrides: Dictionary) -> Array[String]:
	reset()
	var errors := validate(overrides)
	if not errors.is_empty():
		return errors
	for key: String in overrides:
		_config().set(key, _merged(key, overrides[key]))
	current = overrides.duplicate(true)
	return errors


## Reads `path` (JSON) and applies it. No path or no file = built-in values. Returns the problems.
static func load_file(path: String) -> Array[String]:
	if path == "" or not FileAccess.file_exists(path):
		reset()
		return []
	var json := JSON.new()   # quiet parse: a broken file is reported here, not as an engine error
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		reset()
		return ["%s is not a JSON object (line %d: %s)" % [path, json.get_error_line(), json.get_error_message()]]
	return apply(json.data)


## A short id for the values in force ("default" when none), for logs and the match start line.
static func tuning_id() -> String:
	if current.is_empty():
		return "default"
	return JSON.stringify(current, "", true).sha256_text().substr(0, 8)


static func validate(d: Dictionary) -> Array[String]:
	_snapshot()
	var errors: Array[String] = []
	for key in d:
		if not SCHEMA.has(key):
			errors.append("%s can't be tuned" % key)
			continue
		var rule: Array = SCHEMA[key]
		var v: Variant = d[key]
		var bad := ""
		match str(rule[0]):
			"num":
				bad = _num(v, rule[1], rule[2])
			"int":
				bad = _num(v, rule[1], rule[2], true)
			"times":
				if not v is Array or v.size() < rule[1] or v.size() > rule[2]:
					bad = "needs %d–%d times" % [rule[1], rule[2]]
				else:
					for i in v.size():
						bad = _num(v[i], rule[3], rule[4])
						if bad == "" and i > 0 and float(v[i]) <= float(v[i - 1]):
							bad = "times must go up"
						if bad != "":
							break
			"ints":
				if not v is Array or v.size() != rule[1]:
					bad = "needs %d numbers" % rule[1]
				else:
					for x in v:
						bad = _num(x, rule[2], rule[3], true)
						if bad != "":
							break
			"extractions":
				bad = _extractions(v)
			"loot":
				bad = _loot(v, rule[1], rule[2])
		if bad != "":
			errors.append("%s: %s" % [key, bad])
	return errors


static func _num(v: Variant, lo: float, hi: float, whole := false) -> String:
	if not (v is float or v is int):
		return "not a number"
	if whole and float(v) != floorf(float(v)):
		return "must be a whole number"
	if float(v) < lo or float(v) > hi:
		return "%s is outside %s–%s" % [v, lo, hi]
	return ""


static func _extractions(v: Variant) -> String:
	if not v is Dictionary:
		return "must be {id: {open, close, seats}}"
	var ids := (_defaults.EXTRACTIONS as Array).map(func(e: Dictionary) -> String: return e.id)
	for id in v:
		if not ids.has(id):
			return "no extraction called %s" % id
		var e: Variant = v[id]
		if not e is Dictionary:
			return "%s must be {open, close, seats}" % id
		for k in e:
			if not ["open", "close", "seats"].has(k):
				return "%s.%s can't be tuned" % [id, k]
		var base: Dictionary = (_defaults.EXTRACTIONS as Array)[ids.find(id)]
		var open: Variant = e.get("open", base.open)
		var close: Variant = e.get("close", base.close)
		var bad := _num(open, 60.0, LastCallConfig.DURATION) + _num(close, 60.0, LastCallConfig.DURATION) \
			+ _num(e.get("seats", base.seats), 1, 4, true)
		if bad != "":
			return "%s: %s" % [id, bad]
		if float(close) - float(open) < 30.0:
			return "%s must stay open at least 30 s" % id
	return ""


static func _loot(v: Variant, lo: int, hi: int) -> String:
	if not v is Dictionary:
		return "must be {tier: {item: weight}}"
	var known := {}
	for tier in _defaults.LOOT_TABLES:
		known.merge(_defaults.LOOT_TABLES[tier])
	for tier in v:
		if not (_defaults.LOOT_TABLES as Dictionary).has(tier):
			return "no loot tier %s" % tier
		if not v[tier] is Dictionary:
			return "%s must be {item: weight}" % tier
		for item in v[tier]:
			if not known.has(item):
				return "%s: no item %s (tuning can't add new items)" % [tier, item]
			var bad := _num(v[tier][item], lo, hi, true)
			if bad != "":
				return "%s.%s: %s" % [tier, item, bad]
	return ""


## Partial overrides merge into the built-in value (extractions by id, loot weights per tier).
static func _merged(key: String, v: Variant) -> Variant:
	match key:
		"EXTRACTIONS":
			var out := []
			for e: Dictionary in _defaults.EXTRACTIONS:
				var n := e.duplicate()
				for k in v.get(e.id, {}):
					n[k] = int(v[e.id][k]) if k == "seats" else float(v[e.id][k])
				out.append(n)
			return out
		"LOOT_TABLES":
			var out: Dictionary = _defaults.LOOT_TABLES.duplicate(true)
			for tier in v:
				for item in v[tier]:
					out[tier][item] = int(v[tier][item])
			return out
		"SAFE_CASH_AMOUNT", "COURIER_CASH":
			return int(v)
		"VAULT_CASH":
			return (v as Array).map(func(x: Variant) -> int: return int(x))
		"POWER_CUT_TIMES", "COURIER_TIMES":
			return (v as Array).map(func(x: Variant) -> float: return float(x))
	return float(v)


## The config script itself: its static vars are set through it (GDScript has no static set()).
static func _config() -> GDScript:
	return load("res://game/modes/last_call/last_call_config.gd")


static func _snapshot() -> void:
	if not _defaults.is_empty():
		return
	for key in SCHEMA:
		var v: Variant = _config().get(key)
		_defaults[key] = v.duplicate(true) if v is Array or v is Dictionary else v
