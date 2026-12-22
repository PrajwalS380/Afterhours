class_name OpenThread
extends RefCounted
## L-523 (D-1602): after a match, one thing that is still open, so the night feels like part of a longer story. Only
## true things already on this phone, in this order: a case with clues but no name yet, a rival who is ahead of you, a
## number close to your best. Nothing open: nothing is said. No countdown, no "come back tomorrow", nothing is lost by
## leaving it.

const CLOSE := 0.85                  ## how near your best counts as close
const WORTH := {"kills": 3, "damage": 200, "cash": 500}   ## bests smaller than this are not worth a mention


## `mentioned`: rivals the results already talk about. `record`: this match kind's {last, best} from OwnRecord.
static func pick(cases: Array, rivals: Rivals, mentioned: Array, record: Dictionary) -> String:
	for e: Dictionary in cases:
		var clues := (e.get("synced", []) as Array).size() + (e.get("pending", []) as Array).size()
		if str(e.get("status", "")) == "open" and clues > 0:
			return UiKit.t("Still open: your case has %d clue(s), and nobody is named yet.") % clues
	if rivals:
		var names: Array = rivals.list.keys().filter(func(n: String) -> bool: return not n in mentioned)
		var n := rivals.in_match(names.map(func(x: String) -> String: return x + " (bot)"))
		if n != "":
			return UiKit.t("Still open: %s is ahead of you, %d to %d.") % [n, int(rivals.list[n].lost), int(rivals.list[n].won)]
	for number: String in WORTH:
		var best := int((record.get("best", {}) as Dictionary).get(number, 0))
		var now := int((record.get("last", {}) as Dictionary).get(number, 0))
		if best >= int(WORTH[number]) and now < best and now >= int(ceil(best * CLOSE)):
			return UiKit.t("So close: %s %d, your best is %d.") % [OwnRecord.what(number), now, best]
	return ""
