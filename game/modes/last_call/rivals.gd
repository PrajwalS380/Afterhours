class_name Rivals
extends RefCounted
## D-1570: the city remembers who beat you. In matches against bots, whoever takes you out becomes a rival: the next
## match says they are back, and taking them out settles it. Kept on this phone only. Bots only, by name: a real
## person is never turned into a target. A rival gives no reward and never gets harder or easier: it is a story.

const PATH := "user://rivals.cfg"
const KEEP := 6                      ## the oldest settled ones are forgotten first

var path := PATH
var list := {}                       ## name → {lost: int, won: int, place: String, weapon: String, at: int}
var match_no := 0


static func open(at := PATH) -> Rivals:
	var r := Rivals.new()
	r.path = at
	var c := ConfigFile.new()
	if c.load(at) == OK:
		r.match_no = maxi(0, int(c.get_value("rivals", "match_no", 0)))
		var saved: Variant = c.get_value("rivals", "list", {})
		if saved is Dictionary:
			for n: Variant in saved:
				if n is String and n in LastCallMatch.BOT_NAMES and saved[n] is Dictionary:
					var s: Dictionary = saved[n]
					r.list[n] = {"lost": maxi(0, int(s.get("lost", 0))), "won": maxi(0, int(s.get("won", 0))),
						"place": str(s.get("place", "")).left(40), "weapon": str(s.get("weapon", "")).left(40), "at": int(s.get("at", 0))}
	return r


## "Raven (bot)" → "Raven"; "" for anyone who is not one of the match's rival bots.
static func bot_name(display_name: String) -> String:
	if not display_name.ends_with(" (bot)"):
		return ""
	var n := display_name.trim_suffix(" (bot)")
	return n if n in LastCallMatch.BOT_NAMES else ""


func start_match() -> void:
	match_no += 1
	_save()


## They took you out. True if they are remembered for it.
func lost_to(display_name: String, place: String, weapon: String) -> bool:
	var n := bot_name(display_name)
	if n == "":
		return false
	var r: Dictionary = list.get(n, {"lost": 0, "won": 0})
	r.merge({"place": place.left(40), "weapon": weapon.left(40), "at": match_no}, true)
	r.lost += 1
	list[n] = r
	while list.size() > KEEP:
		var drop := ""
		for k: String in list:
			if k != n and (drop == "" or _order(k) < _order(drop)):
				drop = k
		list.erase(drop)
	_save()
	return true


## You took them out. True if that settles an open score.
func beat(display_name: String) -> bool:
	var n := bot_name(display_name)
	if n == "" or not list.has(n):
		return false
	var was_open := is_open(n)
	list[n].won += 1
	list[n].at = match_no
	_save()
	return was_open and not is_open(n)


func is_open(n: String) -> bool:
	return list.has(n) and int(list[n].lost) > int(list[n].won)


## The rival to talk about among the people in this match: the longest-running open score, then the newest.
func in_match(display_names: Array) -> String:
	var best := ""
	for d: Variant in display_names:
		var n := bot_name(str(d))
		if n != "" and is_open(n) and (best == "" or _owed(n) > _owed(best) or (_owed(n) == _owed(best) and int(list[n].at) > int(list[best].at))):
			best = n
	return best


func briefing(n: String) -> String:
	if not is_open(n):
		return ""
	var r: Dictionary = list[n]
	if _owed(n) > 1:
		return UiKit.t("%s is here tonight. They are %d ahead of you.") % [n, _owed(n)]
	if str(r.place) != "":
		return UiKit.t("%s is here tonight. Last time: %s.") % [n, str(r.place)]
	return UiKit.t("%s is here tonight.") % n


func result_line(lost: String, settled: Array) -> String:
	if not settled.is_empty():
		return UiKit.t("Score settled with %s.") % ", ".join(settled)
	if lost != "" and list.has(lost):
		return UiKit.t("%s will remember this. You %d, them %d.") % [lost, int(list[lost].won), int(list[lost].lost)]
	return ""


func _owed(n: String) -> int:
	return int(list[n].lost) - int(list[n].won)


## Settled ones go first, then the oldest.
func _order(n: String) -> int:
	return int(list[n].at) + (1000000 if is_open(n) else 0)


func _save() -> void:
	var c := ConfigFile.new()
	c.set_value("rivals", "match_no", match_no)
	c.set_value("rivals", "list", list)
	c.save(path)
