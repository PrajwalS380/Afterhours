class_name KvHoldup
extends RefCounted
## The hold-up (piece 16, chapters 10 and 29.4). The island runs this and nobody else: phones only ask.
## Things are {name, grams, coins, kind}; kind: cash, coat, gun, food, tool, thing. `mine: true` can never be taken
## (bought looks, the watch, the case, story things).
##
## demand → 4 s: give · bluff · stall · fight · run → the robber takes, searches or lets go → 20 s of peace.

signal opened(deal: Dictionary)
signal answered(deal: Dictionary)
signal ended(deal: Dictionary)            ## deal.how: given, let_go, empty, fought, ran, broken; deal.moved = what changed hands
signal shame(who: String, victim: String) ## somebody with raised hands was hurt: the whole street wakes

const REACH := 12.0
const ANSWER_S := 4.0
const STALL_S := 4.0
const DECIDE_S := 8.0                     ## the robber can't keep somebody standing there for ever
const SEARCH_S := 6.0
const SAFE_S := 20.0
const LEVEL := 3                          ## below this no player can be robbed
const PER_WEEK := 3
const KEEP := 0.5
const DOOR_M := 6.0
const ASKS := ["cash", "coat", "bag", "left_hand"]
const ANSWERS := ["give", "bluff", "stall", "fight", "run"]

var deals := {}                           ## id → deal
var safe_until := {}                      ## who → second
var mercy := {}                           ## who → how often they let somebody keep everything
var _tonight := {}                        ## "robber>target" → true
var _week := {}                           ## "robber>target" → count, loaded from the brain at the start of a night
var _next := 1


func start_night(week := {}) -> void:
	deals.clear()
	safe_until.clear()
	_tonight.clear()
	_week = week.duplicate()


## `by`, `to`: {id, level, player, bag, room_grams, left_hand, at_door_m, busy}. Returns "" or why not.
func demand(by: Dictionary, to: Dictionary, what: String, meters: float, clear: bool, now: float) -> String:
	if what not in ASKS or by.id == to.id:
		return "wrong"
	if not (meters >= 0.0 and meters <= REACH):
		return "far"
	if not clear:
		return "blocked"
	if to.get("player", false) and int(to.get("level", 1)) < LEVEL:
		return "new_here"
	if now < float(safe_until.get(to.id, -1.0)):
		return "peace"
	if float(to.get("at_door_m", 99.0)) < DOOR_M:
		return "home"
	if deal_of(by.id) or deal_of(to.id) or to.get("busy", false):
		return "busy"
	var pair := "%s>%s" % [by.id, to.id]
	if _tonight.has(pair):
		return "tonight"
	if int(_week.get(pair, 0)) >= PER_WEEK:
		return "week"
	var d := {"id": _next, "by": by.id, "to": to.id, "what": what, "state": "asked", "ends": now + ANSWER_S, "shown": [], "stalled": false, "from": by, "at": to, "moved": []}
	_next += 1
	deals[d.id] = d
	opened.emit(d)
	return ""


func deal_of(who: String) -> int:
	for d: Dictionary in deals.values():
		if d.by == who or d.to == who:
			return d.id
	return 0


## The one who is asked. `admit`: names of things, only for a bluff. A thing they don't have isn't shown.
func answer(id: int, who: String, how: String, now: float, admit := []) -> bool:
	var d: Dictionary = deals.get(id, {})
	if d.is_empty() or d.to != who or d.state != "asked" or how not in ANSWERS or now > d.ends:
		return false
	match how:
		"fight", "run":
			_end(d, "fought" if how == "fight" else "ran", now)
		"stall":
			if d.stalled:
				return false                       # once. Then it's time to decide
			d.stalled = true
			d.ends = now + STALL_S
			answered.emit(d)
		_:
			d.how_answered = how
			d.shown = wish(d.at.bag, d.what, str(d.at.get("left_hand", "")))
			if how == "bluff":
				d.shown = d.shown.filter(func(t: Dictionary) -> bool: return t.name in admit)
			_hands_up(d, now)
	return true


## The robber: "take" what is shown, "search" (6 s, finds the rest), or "let_go".
func decide(id: int, who: String, how: String, now: float) -> bool:
	var d: Dictionary = deals.get(id, {})
	if d.is_empty() or d.by != who or d.state != "hands_up" or now > d.ends:
		return false
	match how:
		"take":
			_move(d, d.shown, now)
		"search":
			d.state = "searching"
			d.ends = now + SEARCH_S
			answered.emit(d)
		"let_go":
			mercy[d.by] = int(mercy.get(d.by, 0)) + 1
			_end(d, "let_go", now)
		_:
			return false
	return true


func tick(now: float) -> void:
	for id: int in deals.keys():
		var d: Dictionary = deals[id]
		if now <= d.ends:
			continue
		match d.state:
			"asked":                               # no answer (frozen, or the phone is gone): hands up, nothing said
				_hands_up(d, now)
			"searching":
				_move(d, wish(d.at.bag, d.what, str(d.at.get("left_hand", ""))), now)
			_:                                     # the robber never decided: they get what was held out, no more
				_move(d, d.shown, now)


## One of them is gone, down, or more than 12 m away with nothing done yet.
func broken(who: String, now: float) -> void:
	var id := deal_of(who)
	if id:
		_end(deals[id], "broken", now)


## Call when somebody is hurt. True: it was somebody with raised hands.
func hurt(by: String, victim: String, now: float) -> bool:
	var id := deal_of(victim)
	if not id or deals[id].to != victim or deals[id].state == "asked":
		return false
	shame.emit(by, victim)
	_end(deals[id], "broken", now)
	return true


func _hands_up(d: Dictionary, now: float) -> void:
	d.state = "hands_up"
	d.ends = now + DECIDE_S
	answered.emit(d)


func _move(d: Dictionary, things: Array, now: float) -> void:
	var room := int(d.from.get("room_grams", 40000))
	for t: Dictionary in fair(d.at.bag, things):
		if int(t.grams) > room:
			continue                               # can't carry it: it stays where it is
		if not _take_out(d.at.bag, t):
			continue
		room -= int(t.grams)
		(d.from.bag as Array).append(t)
		d.moved.append(t)
	_end(d, "given" if not d.moved.is_empty() else "empty", now)


func _end(d: Dictionary, how: String, now: float) -> void:
	if not deals.has(d.id):
		return
	deals.erase(d.id)
	d.how = how
	d.state = "done"
	if how != "broken" or d.get("how_answered", "") != "":
		var pair := "%s>%s" % [d.by, d.to]
		_tonight[pair] = true
		if not d.moved.is_empty():
			_week[pair] = int(_week.get(pair, 0)) + 1
	if how not in ["fought", "ran"]:
		safe_until[d.to] = now + SAFE_S
	ended.emit(d)


# ---------------------------------------------------------------- what may change hands

## Everything that fits the words, dearest first.
static func wish(bag: Array, what: String, left_hand := "") -> Array:
	var out := bag.filter(func(t: Dictionary) -> bool:
		if t.get("mine", false):
			return false
		match what:
			"bag": return true
			"left_hand": return left_hand != "" and t.name == left_hand
		return str(t.get("kind", "thing")) == what)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.coins) > int(b.coins))
	return out


## No more than half of what the bag is worth, and one gun or coat stays. Cash can be split; an odd thing without
## a price always goes: that's what makes a stranger's pocket interesting.
static func fair(bag: Array, wanted: Array) -> Array:
	var worth := 0
	var armour := 0
	for t: Dictionary in bag:
		if t.get("mine", false):
			continue
		worth += int(t.coins)
		armour += 1 if str(t.get("kind", "")) in ["gun", "coat"] else 0
	var left := ceili(worth * KEEP)
	var out := []
	for t: Dictionary in wanted:
		if t.get("mine", false):
			continue
		var armoured := str(t.get("kind", "")) in ["gun", "coat"]
		if armoured and armour <= 1:
			continue
		var c := int(t.coins)
		if c <= left:
			out.append(t.duplicate())
			left -= c
			armour -= 1 if armoured else 0
		elif str(t.get("kind", "")) == "cash" and left > 0:
			var part := t.duplicate()
			part.coins = left
			part.grams = maxi(int(float(t.grams) * left / c), 1)
			out.append(part)
			left = 0
	return out


static func _take_out(bag: Array, t: Dictionary) -> bool:
	for i in bag.size():
		var b: Dictionary = bag[i]
		if b.name == t.name and b.get("kind", "") == t.get("kind", "") and int(b.coins) >= int(t.coins):
			if int(b.coins) == int(t.coins):
				bag.remove_at(i)
			else:
				b.coins = int(b.coins) - int(t.coins)
				b.grams = maxi(int(b.grams) - int(t.grams), 0)
			return true
	return false


# ---------------------------------------------------------------- how the people of a place answer

## What a resident does, and after how long. `near`: {friends, meters, robbers}. `roll` 0…1 comes from the island's
## numbers, so two nights with the same person differ.
static func resident_answers(r: KvResident, by: String, what: String, near: Dictionary, roll: float) -> Dictionary:
	var age := int(r.data.body.age)
	var trust := r.trust(by)
	var strong := age < 65 and float(r.data.body.heavy) >= 0.3
	var alone := int(near.get("friends", 0)) == 0
	var valued := wish(r.bag, what).filter(func(t: Dictionary) -> bool: return int(t.coins) >= 10).size()
	var w := {"give": 3.0, "bluff": 0.6 + 1.2 * valued, "stall": 0.5, "fight": 0.0, "run": 0.3}
	w.give += (100.0 - r.calm) * 0.04 + (1.5 if alone else 0.0)
	w.stall += (2.0 if not alone else 0.0) + (1.5 if trust > 10.0 else 0.0)       # friends come; a friend with a gun is talked to
	if strong and float(near.get("meters", 9.0)) < 2.0 and int(near.get("robbers", 1)) == 1:
		w.fight = 1.0
	if age < 60 and float(near.get("meters", 0.0)) > 6.0:
		w.run += 2.0
	var total := 0.0
	for k: String in w:
		total += w[k]
	var at := clampf(roll, 0.0, 0.9999) * total
	var how := "give"
	for k: String in w:
		at -= w[k]
		if at < 0.0:
			how = k
			break
	# A bluff admits the cheap things and leaves out the dearest.
	var all := wish(r.bag, what)
	var admit := all.slice(1).map(func(t: Dictionary) -> String: return t.name)
	return {"how": how, "after": lerpf(0.9, 2.8, fmod(roll * 7.31, 1.0)), "admit": admit}
