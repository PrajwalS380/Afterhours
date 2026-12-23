class_name KvOptions
extends RefCounted
## What the marks of the world (contract 1) and the people in it offer to the one big button.

const VERBS := ["talk", "take", "open", "climb", "jump", "sit", "search", "light", "drink", "help", "watch"]
const SEARCH_WITH := {"hand": 0.6, "tool": 1.2, "key": 0.4, "sound": 1.0, "water": 1.0, "heat": 1.0}   ## s


## `mark` = the data of a mark, `at` = its place. {} when a hand can do nothing with it.
static func of_mark(mark: Dictionary, at: Vector3) -> Dictionary:
	var o := {"id": str(mark.get("id", "")), "at": at}
	match mark.get("kind", ""):
		"door":
			if mark.get("opens", "") == "none":
				return {}
			o.verb = "open"
			o.reach = 1.4
		"hold":
			o.verb = "climb"
			o.reach = 1.1
			if float(mark.get("strength", 0.0)) < 60.0:
				return {}                          # it wouldn't carry a grown person
		"rope":
			o.verb = "climb"
			o.reach = 1.1
		"seat":
			o.verb = "sit"
			o.reach = 1.2
			if mark.get("what", "") == "counter":
				return {}
		"spot":
			o.verb = "search"
			o.hold = maxf(float(SEARCH_WITH.get(mark.get("opens_with", "hand"), 0.6)), 0.2)
		"water":
			if mark.get("what", "") not in ["tap", "tank"]:
				return {}
			o.verb = "drink"
			o.hold = 0.8
		_:
			return {}
	return o


static func of_person(id: String, at: Vector3, hurt := false) -> Dictionary:
	if hurt:
		return {"id": id, "at": at, "verb": "help", "reach": 1.8, "hold": 1.0, "first": 2}
	return {"id": id, "at": at, "verb": "talk", "reach": 2.4}
