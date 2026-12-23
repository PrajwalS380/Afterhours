class_name KvResident
extends RefCounted
## The mind of one person who lives here (piece 15, chapter 13): a timetable, a bag with real things, a mood, up to 20
## memories. No body: `where()` answers for any minute, so 1,400 of them can sleep in memory and be right when met.

const PACE := 1.15                       ## m/s of somebody going to work
const KEEP := 0.5                       ## m from the middle of the lane
const INSIDE := 2.3                     ## m from the middle: one step behind a house front
const MEMORIES := 20
const GOSSIP_AFTER := 3.0                ## minutes until friends have heard
const GOSSIP := 0.5
const DEEDS := {                         ## what a deed does to trust. Bad things weigh more, as in life
	"talked": 2, "bought": 3, "gave": 10, "helped": 20, "returned": 25,
	"lied": -8, "shot_near": -15, "accused_wrongly": -25, "saw_theft": -30, "threatened": -40, "robbed": -60,
}

var id := ""
var data := {}
var bag: Array = []                      ## [{name, grams, coins, odd}]
var calm := 100.0                        ## 0 panics
var memory: Array = []                   ## [{deed, who, minute, weight, heard}]
var _away := {}                          ## {from, until, to}: pulled out of the timetable


func _init(d := {}) -> void:
	data = d
	id = str(d.get("id", ""))
	bag = (d.get("bag", []) as Array).duplicate(true)


# ---------------------------------------------------------------- where

## Where this person is at a minute of the night: {at, doing, walking, facing}. Pure: same answer on every phone.
func where(minute: float) -> Dictionary:
	if not _away.is_empty() and minute >= _away.from:
		if minute < _away.until:
			return _between(_away.start, _away.to, minute - _away.from, str(_away.doing), _away.get("way", PackedVector2Array()))
		return _between(_away.to, _planned(minute).at, minute - _away.until, str(_planned(minute).doing))
	return _planned(minute)


func _planned(minute: float) -> Dictionary:
	var day: Array = data.day
	var i := 0
	while i + 1 < day.size() and minute >= float(day[i + 1][0]):
		i += 1
	var here: Vector2 = day[i][1]
	if i == 0:
		return {"at": here, "doing": day[0][2], "walking": false, "facing": Vector2.ZERO}
	return _between(day[i - 1][1], here, minute - float(day[i][0]), str(day[i][2]))


## `way`: the corners, when somebody goes where no street is.
func _between(from: Vector2, to: Vector2, since: float, doing: String, way := PackedVector2Array()) -> Dictionary:
	if way.is_empty():
		way = path(from, to, data.get("gates", []))
	var left := maxf(since, 0.0) * 60.0 * float(data.get("pace", PACE))
	for i in way.size() - 1:
		var part := way[i].distance_to(way[i + 1])
		if left < part:
			return {"at": way[i].lerp(way[i + 1], left / part), "doing": "walk", "walking": true, "facing": (way[i + 1] - way[i]).normalized()}
		left -= part
	return {"at": to, "doing": doing, "walking": false, "facing": Vector2.ZERO}


## In the lane nobody walks through houses: out to the street, along it, in again. (metres uphill, metres from the middle)
## `gates`: [from x, to x, side (1 north, −1 south), x of the door]. Whoever is in there comes and goes by that door.
static func path(from: Vector2, to: Vector2, gates := []) -> PackedVector2Array:
	if from.distance_to(to) < 0.01:
		return PackedVector2Array([to])
	var g1 := _gate(from, gates)
	var g2 := _gate(to, gates)
	if g1 == g2 and (not g1.is_empty() or (absf(from.x - to.x) < 1.5 and signf(from.y) == signf(to.y))):
		return PackedVector2Array([from, to])
	var x1: float = from.x if g1.is_empty() else float(g1[3])
	var x2: float = to.x if g2.is_empty() else float(g2[3])
	var keep := KEEP if x2 > x1 else -KEEP             # everyone keeps left, so they don't walk through each other
	var way := PackedVector2Array([from])
	if not g1.is_empty():
		way.append(Vector2(x1, INSIDE * g1[2]))
	way.append(Vector2(x1, keep))
	way.append(Vector2(x2, keep))
	if not g2.is_empty():
		way.append(Vector2(x2, INSIDE * g2[2]))
	way.append(to)
	return way


static func _gate(p: Vector2, gates: Array) -> Array:
	for g: Array in gates:
		if absf(p.y) > 1.6 and signf(p.y) == float(g[2]) and p.x >= g[0] and p.x <= g[1]:
			return g
	return []


## Something makes them leave: a shot, a flood, a promise to meet. The timetable takes over again by itself.
func send(minute: float, to: Vector2, doing: String, minutes: float) -> void:
	var start: Vector2 = where(minute).at
	_away = {"from": minute, "until": minute + minutes, "to": to, "doing": doing, "start": start}


# ---------------------------------------------------------------- mood and memory

## Something was done to them, or near them. `heard`: told by a friend, it counts half.
func remember(deed: String, who: String, minute: float, heard := false) -> void:
	var w := float(DEEDS.get(deed, 0)) * (GOSSIP if heard else 1.0)
	if w == 0.0 or who == "":
		return
	for m: Dictionary in memory:              # the same small thing ten times isn't ten friendships
		if m.deed == deed and m.who == who and absf(float(m.weight)) < 15.0:
			m.minute = minute
			return
		if heard and m.deed == deed and m.who == who:
			return                             # they know already
	memory.append({"deed": deed, "who": who, "minute": minute, "weight": w, "heard": heard, "told": false})
	if w < -10.0:
		calm = maxf(calm + w, 0.0)
	if memory.size() > MEMORIES:              # bigger things push out smaller ones
		var small := 0
		for i in memory.size():
			if absf(float(memory[i].weight)) < absf(float(memory[small].weight)):
				small = i
		memory.remove_at(small)


## −100 … 100
func trust(who: String) -> float:
	var t := 0.0
	for m: Dictionary in memory:
		if m.who == who:
			t += float(m.weight)
	return clampf(t, -100.0, 100.0)


## How they meet you: what the body, the voice and the words are chosen by.
func manner(who: String) -> String:
	var t := trust(who)
	if t <= -50.0:
		return "flees"
	if t <= -20.0:
		return "avoids"
	if t < 5.0:
		return "polite"
	return "warm" if t >= 25.0 else "open"


## Call now and then with everybody. News travels to friends, once, after a few minutes.
static func gossip(all: Dictionary, minute: float) -> void:
	for r: KvResident in all.values():
		for m: Dictionary in r.memory:
			if m.heard or m.told or minute - float(m.minute) < GOSSIP_AFTER or absf(float(m.weight)) < 15.0:
				continue
			m.told = true
			for f: String in r.data.friends:
				if all.has(f) and f != m.who:
					all[f].remember(m.deed, m.who, minute, true)


func rest(minutes: float) -> void:
	calm = minf(calm + 12.0 * maxf(minutes, 0.0), 100.0)


# ---------------------------------------------------------------- the bag

func bag_grams() -> int:
	var g := 0
	for t: Dictionary in bag:
		g += int(t.grams)
	return g


## Hands a thing over. {} when it isn't there any more (somebody was faster).
func hand_over(thing: String) -> Dictionary:
	for i in bag.size():
		if bag[i].name == thing:
			return bag.pop_at(i)
	return {}


func save() -> Dictionary:
	return {"memory": memory.duplicate(true), "bag": bag.duplicate(true), "calm": roundi(calm)}


## The timetable begins again. What you did to them stays.
func new_night() -> void:
	_away = {}
	calm = 100.0


func restore(d: Dictionary) -> void:
	memory = []
	for m: Variant in d.get("memory", []):
		if m is Dictionary and DEEDS.has(m.get("deed")) and m.get("who") is String and memory.size() < MEMORIES:
			var heard := bool(m.get("heard", false))
			memory.append({"deed": m.deed, "who": m.who, "minute": float(m.get("minute", 0.0)), "weight": float(DEEDS[m.deed]) * (GOSSIP if heard else 1.0), "heard": heard, "told": bool(m.get("told", true))})
	calm = clampf(float(d.get("calm", 100)), 0.0, 100.0)
	if d.get("bag") is Array:
		bag = (d.bag as Array).filter(func(t: Variant) -> bool: return t is Dictionary and t.has("name") and t.has("grams"))
