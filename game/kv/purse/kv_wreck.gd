class_name KvWreck
extends RefCounted
## The wreck of the month (chapter 69): the only way to a Living look. Ten hatches in the side of a ship that lies before
## your cove, one thing behind each. You choose a hatch and pay in Mohar. What lies where is settled before you open the
## first one, every hatch is worth the same try, nothing comes twice, and ten hatches are the most it can ever cost.
## Only looks. A hatch whose thing you own already stands open and costs nothing.
## With a server (KvPurse.line) she lies there: the server says which ship, lays the ten things and opens the hatches, and this
## phone isn't told what is behind a shut one (S-37, LB-2).
## wrecks.json: "drawn" = you choose the hatch, "ordered" = the next one with its thing shown before, "off" = no ship.

const FILE := "res://game/kv/purse/wrecks.json"
const HOLDS := 10

static var _told := {}


static func told() -> Dictionary:
	if _told.is_empty():
		_told = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _told


static func test_build() -> bool:
	return OS.is_debug_build()


## What the server says about her, {} without one. {mode, id, price, days_left, holds}
static func said() -> Dictionary:
	var p := KvPurse._one
	return p.line.wreck() if p and p.line else {}


static func mode() -> String:
	var s := said()
	if s:
		return str(s.get("mode", "off")) if not of(str(s.get("id", ""))).is_empty() else "off"      # a ship this old app doesn't know: none
	return told().mode["test" if test_build() else "release"]


static func price() -> int:
	return int(said().get("price", told().price))


## Months since the first one. The same everywhere on earth.
static func month(unix: float) -> int:
	var d := Time.get_datetime_dict_from_unix_time(int(unix))
	return maxi((int(d.year) - int(told().first[0])) * 12 + int(d.month) - int(told().first[1]), 0)


static func days_left(unix: float) -> int:
	var s := said()
	if s.has("days_left"):
		return maxi(ceili(float(s.days_left) - maxf(unix - float(s.get("now", unix)), 0.0) / 86400.0), 1)
	var d := Time.get_datetime_dict_from_unix_time(int(unix))
	var next := Time.get_unix_time_from_datetime_dict({"year": int(d.year) + int(d.month) / 12, "month": int(d.month) % 12 + 1, "day": 1, "hour": 0, "minute": 0, "second": 0})
	return ceili((next - unix) / 86400.0)


static func left_word(unix: float) -> String:
	var n := days_left(unix)
	return KvHomeFace.tr_s("Last day") if n <= 1 else KvHomeFace.tr_s("%d days") % n


static func tonight(unix: float) -> Dictionary:
	if not of(str(said().get("id", ""))).is_empty():
		return of(said().id)
	return told().wrecks[month(unix) % told().wrecks.size()]


static func of(id: String) -> Dictionary:
	for w: Dictionary in told().wrecks:
		if w.id == id:
			return w
	return {}


## What lies behind the ten hatches for this player: settled once, then kept.
static func holds(id: String, p: KvPurse, rng: RandomNumberGenerator = null) -> Array:
	var w := of(id)
	var all: Array = w.with + [w.top]
	if p.line:
		var s := p.line.wreck()
		var there: Array = s.holds if s.get("id") == id and s.get("holds") is Array and s.holds.size() == HOLDS else all
		return there.map(func(x: Variant) -> String: return str(x) if p.owned.has(str(x)) or s.get("mode") == "ordered" else "")
	var was := Array(str(p.wrecks.get(id, "")).split(",", false))
	if was.size() == HOLDS and all.all(func(x: String) -> bool: return x in was):
		return was
	if mode() == "ordered":
		return all                           # the ship's best thing last, and everybody sees the order
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	for i in range(all.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var x: Variant = all[i]
		all[i] = all[j]
		all[j] = x
	p.wrecks[id] = ",".join(all)
	return all


static func is_open(id: String, i: int, p: KvPurse) -> bool:
	return p.owned.has(holds(id, p)[i])


static func shut(id: String, p: KvPurse) -> Array:
	var all := holds(id, p)
	return range(HOLDS).filter(func(i: int) -> bool: return not p.owned.has(all[i]))


## What all the hatches that are still shut cost together: the most that can still be paid here.
static func rest(id: String, p: KvPurse) -> int:
	return shut(id, p).size() * price()


## Is she the one that lies there? A test build can look at the others, and with a server open only this one.
static func here(id: String, p: KvPurse) -> bool:
	return p.line == null or p.line.wreck().get("id", "") == id and p.line.waiting("wreck").is_empty()


static func may_all(id: String, p: KvPurse) -> bool:
	return here(id, p) and mode() != "off" and not shut(id, p).is_empty() and p.mohar >= rest(id, p)


## May this hatch be opened now?
static func may(id: String, i: int, p: KvPurse) -> bool:
	var there := shut(id, p)
	return here(id, p) and mode() != "off" and i in there and (mode() != "ordered" or i == there[0]) and p.mohar >= price()


## Pays and opens one. → what lay in it, or "". The same order twice pays once.
static func open(id: String, i: int, p: KvPurse, order: String) -> String:
	if p.line or of(id).is_empty() or order in p.orders or not may(id, i, p):
		return ""
	var it: String = holds(id, p)[i]
	var was := p.remember()
	p.change(order, "wreck:%s:%d:%s" % [id, i, it], 0, 0, -1.0, -price())
	p.give(it.get_slice("/", 0), it.get_slice("/", 1))
	if not p.save():                         # no room on the phone: nothing was paid and nothing was got
		p.go_back(was)
		return ""
	return it


## The way without any chance: all that is left, at once.
static func open_all(id: String, p: KvPurse, order: String) -> Array:
	var there := shut(id, p)
	if of(id).is_empty() or mode() == "off" or p.line or there.is_empty() or order in p.orders or p.mohar < rest(id, p):
		return []
	var all := holds(id, p)
	var was := p.remember()
	p.change(order, "wreck:%s:all" % id, 0, 0, -1.0, -rest(id, p))
	var got := there.map(func(i: int) -> String: return all[i])
	for it: String in got:
		p.give(it.get_slice("/", 0), it.get_slice("/", 1))
	if not p.save():
		p.go_back(was)
		return []
	return got


static func word(id: String) -> String:
	match id:
		"rainkeeper": return KvHomeFace.tr_s("The Rainkeeper")
		"tin_circus": return KvHomeFace.tr_s("The Tin Circus")
		"paper_sail": return KvHomeFace.tr_s("The Paper Sail")
		"stopped_clock": return KvHomeFace.tr_s("The Stopped Clock")
		"last_tram": return KvHomeFace.tr_s("The Last Tram")
		"eelheart": return KvHomeFace.tr_s("The Eel")
		"moth_lantern": return KvHomeFace.tr_s("The Moth Lantern")
		"deep_well": return KvHomeFace.tr_s("The Deep Well")
	return id
