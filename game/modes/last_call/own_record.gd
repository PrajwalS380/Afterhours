class_name OwnRecord
extends RefCounted
## L-526 (D-1598): skill you can feel. After a match the results show, for each number, what it was last time and
## whether it is your best yet, and one line for the thing that went better. Honest: it only ever compares you with you,
## it says nothing when nothing was better, and it never scolds. Matches against bots and online matches are kept apart.
## On this phone only; no reward hangs on it.

const PATH := "user://own_record.cfg"
const NUMBERS := ["kills", "downs", "revives", "damage", "cash"]
const CAP := 1000000

var path := PATH
var kinds := {}                      ## kind → {n: int, last: {number: int}, best: {number: int}}


static func open(at := PATH) -> OwnRecord:
	var r := OwnRecord.new()
	r.path = at
	var c := ConfigFile.new()
	if c.load(at) != OK:
		return r
	for kind: String in c.get_sections():
		var k := {"n": maxi(0, int(_num(c.get_value(kind, "n", 0)))), "last": {}, "best": {}}
		for set_name: String in ["last", "best"]:
			var saved: Variant = c.get_value(kind, set_name, {})
			for n: String in NUMBERS:
				k[set_name][n] = clampi(int(_num(saved.get(n, 0))), 0, CAP) if saved is Dictionary else 0
		if k.n > 0:
			r.kinds[kind] = k
	return r


static func _num(v: Variant) -> float:
	return float(v) if v is int or v is float else 0.0


static func kind_of(mode: String, online: bool) -> String:
	return ("online_" if online else "bots_") + (mode if mode != "" else "last_call")


## Compares this match with the ones before it, then remembers it. {} the first time (there is nothing to compare).
## Otherwise {last: {number: int}, best_yet: [number], line: String}.
func add(kind: String, mine: Dictionary) -> Dictionary:
	var now := {}
	for n: String in NUMBERS:
		now[n] = clampi(int(mine.get(n, 0)), 0, CAP)
	var before: Dictionary = kinds.get(kind, {})
	var out := {}
	if not before.is_empty():
		out = {"last": before.last.duplicate(), "best_yet": [], "line": ""}
		var gain := 0.0
		var pick := ""
		for n: String in NUMBERS:
			if now[n] > int(before.best[n]):
				out.best_yet.append(n)
			if now[n] > int(before.last[n]):
				# How big a step it was, so 1 → 3 knocks counts for more than 300 → 310 damage; a best yet comes first.
				var g := float(now[n] - int(before.last[n])) / maxf(float(before.last[n]), 200.0 if n in ["damage", "cash"] else 1.0)
				g += 100.0 if n in out.best_yet else 0.0
				if g > gain:
					gain = g
					pick = n
		if pick != "":
			out.line = line(pick, now[pick], int(before.best[pick] if pick in out.best_yet else before.last[pick]), pick in out.best_yet)
	var best := now.duplicate()
	for n: String in NUMBERS:
		best[n] = maxi(now[n], int(before.best[n]) if not before.is_empty() else 0)
	kinds[kind] = {"n": int(before.get("n", 0)) + 1, "last": now, "best": best}
	_save()
	return out


static func line(number: String, now: int, was: int, best_yet: bool) -> String:
	if best_yet:
		return UiKit.t("Your best yet: %s %d (it was %d)") % [what(number), now, was]
	return UiKit.t("Better than last time: %s %d (last time %d)") % [what(number), now, was]


static func what(number: String) -> String:
	return {"kills": UiKit.t("eliminations"), "downs": UiKit.t("knocks"), "revives": UiKit.t("revives"),
		"damage": UiKit.t("damage"), "cash": UiKit.t("Cash carried out")}[number]


func _save() -> void:
	var c := ConfigFile.new()
	for kind: String in kinds:
		for key: String in ["n", "last", "best"]:
			c.set_value(kind, key, kinds[kind][key])
	c.save(path)
