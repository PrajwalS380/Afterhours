class_name HideoutLife
extends RefCounted
## The hideout's rules as pure logic (DR-010): the first life, its job twist, Meera's tips and the city session clock.
## Stage A keeps the life on the phone (the server's lives need a World, DR-020, Stage B); the ids are the server's
## lives catalogue ids, so moving it to the server later is a straight copy.

const ORDER := ["crew_shooter", "police", "reporter"]


## Who offers each life in the lane, what they say, and the life's Clue Hunt twist. Text goes through tr().
static func info(id: String) -> Dictionary:
	match id:
		"crew_shooter":
			return {"giver": tr_s("The crew fixer"), "line": tr_s("Need a shooter for a dock job. You in?"),
				"name": tr_s("Crew"), "path": tr_s("Criminal path: jobs, crews, heists."),
				"twist": tr_s("Get the clue out and sell it to the fixer."), "done": tr_s("Sold to the fixer")}
		"police":
			return {"giver": tr_s("Inspector Pawar"), "line": tr_s("We're short-staffed. Bring me evidence, not bodies."),
				"name": tr_s("Police"), "path": tr_s("Police path: patrols, evidence, arrests."),
				"twist": tr_s("Get the clue out and log it as evidence."), "done": tr_s("Logged as evidence")}
		"reporter":
			return {"giver": tr_s("Zoya, with a camera"), "line": tr_s("Someone's covering up the Mehra story. Help me prove it."),
				"name": tr_s("Reporter"), "path": tr_s("Reporter path: stories, sources, the front page."),
				"twist": tr_s("Get the clue out and photograph it for the paper."), "done": tr_s("Photographed for the front page")}
	return {}


static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)

## Meera's tips (AC9): one per session in week 1, none after week 2 unless asked; never the same one twice.
const TIP_COUNT := 7


static func tip_text(i: int) -> String:
	match i:
		0: return tr_s("Tap the door when you're ready. One job a night is enough to matter.")
		1: return tr_s("Your phone has everyone you've met. Wave back, it's how crews start.")
		2: return tr_s("Smoke before you cross open ground. Every time.")
		3: return tr_s("The evidence board keeps your clues. Lines between cards are how cases get solved.")
		4: return tr_s("Change your face at the wardrobe whenever you like. It's free.")
		5: return tr_s("If someone makes the night worse, block them. You'll never be matched again.")
		6: return tr_s("The window shows what happened out there tonight.")
	return ""
const WEEK_S := 7 * 24 * 3600

static var _session := 0


## This app start's number (1, 2, 3…), counted on the phone so "one tip per session" means per app start.
static func this_session() -> int:
	if _session == 0:
		_session = int(Settings.get_value("profile", "app_sessions")) + 1
		Settings.set_value("profile", "app_sessions", _session)
	return _session

## Stage A has fixed sessions instead of a night clock (AC8, D-201): every day, 20:00 to 04:00 local time.
const SESSION_START_H := 20
const SESSION_END_H := 4


static func life() -> String:
	var id := str(Settings.get_value("profile", "life"))
	return id if id in ORDER else ""


## Choose or change the life (AC4: changeable at the hideout). Saved now; the server copy waits for Stage B.
static func set_life(id: String, now := 0) -> bool:
	if not id in ORDER:
		return false
	Settings.set_value("profile", "life", id)
	Settings.set_value("profile", "life_set_at", now if now > 0 else int(Time.get_unix_time_from_system()))
	return true


## The life's twist on the Clue Hunt objective (AC6: objective and wording only; combat stays the same for all).
static func twist(id: String) -> String:
	return str(info(id).get("twist", ""))


static func done_text(id: String) -> String:
	return str(info(id).get("done", ""))


## The tip Meera texts now, or "" (AC9). `now` in unix seconds; `session` is a number that changes per app start.
static func next_tip(now: int, session: int, asked := false) -> String:
	var first := int(Settings.get_value("profile", "first_open"))
	if first <= 0:
		first = now
		Settings.set_value("profile", "first_open", now)
	var age := now - first
	var seen: Array = Settings.get_value("profile", "tips_seen")
	if not asked:
		if age >= 2 * WEEK_S:
			return ""
		if age >= WEEK_S and seen.size() % 2 == 1:   # week 2: tapering off (every other session)
			if int(Settings.get_value("profile", "tip_session")) == session - 1:
				return ""
		if int(Settings.get_value("profile", "tip_session")) == session:
			return ""                                 # one per session
	for i in TIP_COUNT:
		if not i in seen:
			seen = seen.duplicate()
			seen.append(i)
			Settings.set_value("profile", "tips_seen", seen)
			Settings.set_value("profile", "tip_session", session)
			return tip_text(i)
	return ""


## City session (Stage A): {open, seconds_to_change, text}. `hour`/`minute` in local time.
static func session(hour: int, minute: int) -> Dictionary:
	var mins := hour * 60 + minute
	var start := SESSION_START_H * 60
	var end := SESSION_END_H * 60
	var open := mins >= start or mins < end
	var to_change := 0
	if open:
		to_change = (end - mins) if mins < end else (24 * 60 - mins + end)
	else:
		to_change = start - mins
	var h := to_change / 60
	var m := to_change % 60
	var text := (tr_s("The city is awake · LAST CALL in %dh %02dm") if open else tr_s("The city sleeps · wakes at 8:00 PM, in %dh %02dm")) % [h, m]
	return {"open": open, "seconds_to_change": to_change * 60, "text": text}
