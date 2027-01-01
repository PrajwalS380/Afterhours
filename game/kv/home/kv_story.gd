class_name KvStory
extends RefCounted
## Everything a person has done so far: level, ring of Embers, the season, and the numbers of My Story. Kept on the phone
## until accounts keep it (the server's word will count then). Broken or foreign values in the file count as nothing.

const FILE := "user://kv_survive.cfg"
const NAME_LONG := 14
const COUNTS := ["nights", "survived", "won", "beaten", "downs", "hits", "blows", "shots", "shots_hit", "heads", "seconds", "best_beaten", "best_place", "coats"]

static var news := {}                    ## the night that just ended, for the home page: it takes it away
var file := FILE
var level := 1
var ring := 0                            ## Embers of this level
var in_once := false                     ## survived at least one night of this level
var tide := 1
var tide_embers := 0
var tide_best := 0                       ## the highest hour of this tide
var past := {}                           ## tide → its highest hour (13 = 3:17)
var n := {}                              ## COUNTS → int
var arms := {}                           ## thing in the hand → people beaten with it
var who := "p_ishan"                      ## one of KvBody.PLAYERS
var wear := {"body": "", "legs": "", "head": "", "face": "", "hands": "", "feet": "", "back": "rucksack"}
var called := ""                         ## what you call yourself; empty = the word below
var frame := {"face": "driftwood", "name": "driftwood", "card": "driftwood"}
var newborn := false                     ## nothing written yet
var number := 0                          ## …and its number, drawn once
var carry := "rifle"                       ## what stands beside you at home
var sky := "storm"
var chests := {}                         ## what the chests gave (KvPurse.owned): clothes among it as "wear/oilskin"
var owned := {}                          ## what the Lantern Trail gave, for good
var last := {}                           ## the last night, as the home page shows it: once
var today := []                          ## the last 20 nights: [level, up, beaten, embers]


static func kept(from := FILE, now := -1.0) -> KvStory:
	var s := KvStory.new()
	s.file = from
	if from == FILE:
		var p := KvPurse.kept()
		s.chests = p.owned
		p.trail = s.owned
	var c := ConfigFile.new()
	c.load(from)                             # none yet: a new story
	s.level = clampi(_int(c, "night", "level", 1), 1, 720)
	s.ring = clampi(_int(c, "embers", "ring", 0), 0, KvEmbers.needs(s.level))
	s.in_once = c.get_value("embers", "in_once", false) is bool and c.get_value("embers", "in_once", false)
	s.tide_embers = maxi(_int(c, "embers", "tide_embers", 0), 0)
	s.tide_best = clampi(_int(c, "embers", "tide_best", 0), 0, 13)
	for k: String in COUNTS:
		s.n[k] = maxi(_int(c, "story", k, 0), 0)
	s.arms = _numbers(c.get_value("story", "arms", {}))
	s.past = _numbers(c.get_value("embers", "past", {}))
	var t: Variant = c.get_value("story", "today", [])
	if t is Array:
		s.today = t.filter(func(e: Variant) -> bool: return e is Array and e.size() == 4)
	var w: Variant = c.get_value("home", "who", s.who)
	s.who = w if w is String and w in KvBody.PLAYERS else s.who
	for k: Variant in _numbers(c.get_value("home", "owned", {})):
		s.owned[k] = 1
	var on: Variant = c.get_value("home", "wear", {})
	if on is Dictionary:
		for slot: String in KvWardrobe.SLOTS:
			var p: Variant = on.get(slot)
			if p is String and (p == "" or s.has(p) and KvWardrobe.of(p).get("slot", "") == slot):
				s.wear[slot] = p
	var nm: Variant = c.get_value("home", "called", "")
	s.name_yourself(nm if nm is String else "")
	s.number = clampi(_int(c, "home", "number", 0), 0, 9999)
	if s.number < 1000:
		s.number = randi_range(1000, 9999)
		s.newborn = true
	var round_: Variant = c.get_value("home", "frame", {})
	if round_ is Dictionary:
		for kind: String in KvFrames.KINDS:
			var f: Variant = round_.get(kind)
			if f is String and KvFrames.has(s, kind, f):
				s.frame[kind] = f
	var hand: Variant = c.get_value("home", "carry", s.carry)
	s.carry = hand if hand is String and (hand == "" or KvArms.KINDS.has(hand)) else s.carry
	var up: Variant = c.get_value("home", "sky", s.sky)
	s.sky = up if up is String and KvFireside.SKIES.has(up) and s.has(up) else s.sky
	var unix := now if now >= 0.0 else Time.get_unix_time_from_system()
	s.tide = maxi(_int(c, "embers", "tide", KvEmbers.tide(unix)), 1)
	s.turn_tide(KvEmbers.tide(unix))
	if from == FILE and KvPurse.kept().line:
		KvPurse.kept().line.over(s)          # with a server its word counts
	return s


static func _int(c: ConfigFile, a: String, b: String, other: int) -> int:
	var v: Variant = c.get_value(a, b, other)
	return int(v) if (v is int or v is float and is_finite(v)) else other


static func _numbers(v: Variant) -> Dictionary:
	var out := {}
	if v is Dictionary:
		for k: Variant in v:
			if v[k] is int and v[k] > 0:
				out[str(k)] = v[k]
	return out


func save() -> void:
	var c := ConfigFile.new()
	c.load(file)                             # other things live there too: the view, the opening
	c.set_value("night", "level", level)
	for e: Array in [["ring", ring], ["in_once", in_once], ["tide", tide], ["tide_embers", tide_embers], ["tide_best", tide_best], ["past", past]]:
		c.set_value("embers", e[0], e[1])
	for k: String in COUNTS:
		c.set_value("story", k, n[k])
	c.set_value("story", "arms", arms)
	c.set_value("story", "today", today)
	for e: Array in [["who", who], ["wear", wear], ["carry", carry], ["sky", sky], ["owned", owned], ["frame", frame], ["called", called], ["number", number]]:
		c.set_value("home", e[0], e[1])
	c.save(file)


## A new season: the best hour is remembered, and half of the Embers go along. A clock that was set back changes nothing.
func turn_tide(now: int) -> void:
	if now <= tide:
		return
	if tide_best > 0:
		past[str(tide)] = tide_best
	tide_embers = tide_embers / 2 if now == tide + 1 else 0
	tide = now
	tide_best = _hour()


## Only letters, numbers and single spaces, and not too long. It stays on this phone until names are checked by the server.
func name_yourself(s: String) -> void:
	var out := ""
	for ch in s.strip_edges():
		var u := ch.unicode_at(0)
		if ch == " " and not out.ends_with(" ") or ch in "_-" or ch.is_valid_int() or ch.to_upper() != ch.to_lower() or u >= 0x0900 and u < 0x0E00:
			out += ch
	called = out.strip_edges().left(NAME_LONG)


func shown() -> String:
	return called if called != "" else KvHomeFace.tr_s("Survivor %d") % number


## May you wear it, or live under it?
func has(what: String) -> bool:
	return what in KvTrail.FREE or owned.has(what) or chests.has("wear/" + what)


func _hour() -> int:
	var c := KvEmbers.clock(tide_embers)
	return 13 if c.top else c.hour


func full() -> bool:
	return ring >= KvEmbers.needs(level)


## One night is over. `d` as KvEmbers.night wants it, and {downs, hits, blows, shots, shots_hit, heads, seconds, arms, coats}.
## → what the home page tells: {got, from, ring, needs, level, rose, waits (full, but not yet survived once), hour, parts}
func night(d: Dictionary) -> Dictionary:
	if file == FILE:
		d.share = KvPurseLine.share(int(d.get("level", level)))
	var parts := KvEmbers.night(d)
	var of := int(d.get("level", level))
	var up := bool(d.get("up", false))
	var got := KvEmbers.counts(of, level, parts.all)
	var was := level
	var from := ring
	var hour := _hour()
	in_once = in_once or up and of >= level
	ring = maxi(ring + got, 0)
	var needs := KvEmbers.needs(level)
	var rose := false
	if ring >= needs and in_once and level < 720:
		var more := mini(ring - needs, int(KvEmbers.CARRY))
		level += 1
		ring = more
		in_once = false
		rose = true
	else:
		ring = mini(ring, needs)
	tide_embers = maxi(tide_embers + parts.all, 0)
	tide_best = maxi(tide_best, _hour())
	var fresh := KvTrail.earned(tide_embers).filter(func(w: String) -> bool: return not owned.has(w))
	for w: String in fresh:
		owned[w] = 1
	_count(d, up)
	fresh += KvFrames.give(self)
	today.push_front([of, up, int(d.get("beaten", 0)), got])
	today = today.slice(0, 20)
	last = {"got": got, "from": from, "ring": ring, "needs": needs, "level": was, "rose": rose, "waits": not rose and full(), "hour_from": hour, "hour": _hour(),
		"parts": parts, "fresh": fresh, "up": up, "place": place(d), "beaten": int(d.get("beaten", 0)), "people": int(d.get("people", 0))}
	return last


## 1 = nobody lasted longer.
static func place(d: Dictionary) -> int:
	return maxi(int(d.get("people", 1)) - int(d.get("before", 0)), 1)


func _count(d: Dictionary, up: bool) -> void:
	n.nights += 1
	n.survived += 1 if up else 0
	n.won += 1 if up and bool(d.get("won", false)) else 0
	for k: String in ["beaten", "downs", "hits", "blows", "shots", "shots_hit", "heads", "seconds", "coats"]:
		n[k] += maxi(int(d.get(k, 0)), 0)
	n.best_beaten = maxi(n.best_beaten, int(d.get("beaten", 0)))
	n.best_place = place(d) if n.best_place == 0 else mini(n.best_place, place(d))
	var with: Dictionary = d.get("arms", {})
	for a: String in with:
		arms[a] = int(arms.get(a, 0)) + int(with[a])


## People beaten for each night you went out of (as K/D is counted): survived nights cost nothing.
func beaten_each() -> float:
	return float(n.beaten) / maxf(n.nights - n.survived, 1.0)


func aim_share() -> float:
	return clampf(float(n.shots_hit) / maxf(n.shots, 1.0), 0.0, 1.0)


func best_arm() -> String:
	var best := ""
	for a: String in arms:
		if best == "" or arms[a] > arms[best]:
			best = a
	return best
