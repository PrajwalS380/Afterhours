class_name KvSurvive
extends RefCounted
## The rules of one night (chapter 58, S-01). Only rules: no picture, no place, no sound. Phone and server run the same.
## The weather comes in waves, shelters fail after signs, at 3:17 everything hangs still, then the great storm and one last
## shelter with too few places. Whoever is inside when its doors close goes up a level.

signal wave(name_: String)                ## "first", "second", "bell", "still", "storm", "call", "closed"
signal sign_of(shelter: String, nth: int)  ## 1 to 3: it's going to fail
signal failed(shelter: String)
signal went_down(who: String)
signal went_out(who: String)
signal stands_again(who: String)         ## helped up, or a computer player who left their place in there to somebody real
signal came_in(who: String, taken: int)

const FILE := "res://game/kv/survive/levels.json"
# parts of the whole night; a 20-minute night gives 4:00, 9:00, 12:00 and 14:00
const FIRST := 0.20
const SECOND := 0.45
const BELL := 0.60
const STILL := 0.70
const STILL_S := 17.0
const EARLY := 21                        ## the level on which the Stopped walk before their time
const SIGNS := [60.0, 35.0, 12.0]         ## s before a shelter fails
const FAIL_OVER := 0.10                   ## of the night: not all at the same moment
const COLD_LOSS := 0.5                    ## life each second at warmth 0: 200 s from full to nothing
const DOWN_S := 60.0
const LIFT_S := 6.0
const HANDS_OFF_S := 0.25                ## so long without hands on them, and nobody is helping any more
const LIFTED_LIFE := 25.0
const LAST_CALL_S := 20.0                 ## a last call of the bell before the doors close

class Person:
	var id := ""
	var team := ""
	var bot := false
	var life := 100.0
	var warmth := 100.0
	var state := "up"                      ## up, down, out, in
	var down_s := 0.0
	var lifted := 0.0                      ## s somebody has been lifting
	var helped := -1.0                     ## when somebody last had their hands on them, and who
	var helper := ""
	var out_at := -1.0
	var in_at := -1.0
	var by := ""                           ## who felled them, "": nobody did
	var with := ""                         ## … and with what: a KvArms kind, "fist", "cold", "sea", "wreck", "pale"
	var head := false

class Shelter:
	var id := ""
	var kind := "room"                     ## corner, room, strong
	var holds := 4
	var fails_at := INF
	var signs := 0
	var stands := true

var level := 1
var places := 8
var long := 480.0                         ## s
var t := 0.0
var phase := "search"                     ## search, first, second, still, storm, closed
var bell := false
var called := false
var people := {}                          ## id → Person
var shelters := {}                        ## id → Shelter
var taken := 0
var winner := ""
var endless := false                      ## a match of a room that isn't a night: no waves, no shelter, who falls comes back
var stretch := 1.0                        ## × how long this night is
var hard := 1.0                           ## × what people do to each other
var friendly := true                      ## can one hurt one's own team?
var _safe := {}                           ## id → until when nobody can hurt them
var follows := false                      ## a phone in a shared night: the clock goes on here, what happens to people is told
var _rng := RandomNumberGenerator.new()
static var _levels: Array = []


static func of_level(n: int) -> Dictionary:
	if _levels.is_empty():
		_levels = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _levels[clampi(n, 1, _levels.size()) - 1]


## `houses`: [{id, kind, holds}]
func begin(n: int, seed_: int, houses: Array) -> void:
	var l := of_level(n)
	level = n
	places = int(l.places)
	long = float(l.minutes) * 60.0 * stretch
	t = 0.0
	phase = "search"
	bell = false
	called = false
	taken = 0
	winner = ""
	people = {}
	shelters = {}
	_rng.seed = seed_
	for h: Dictionary in houses:
		var s := Shelter.new()
		s.id = h.id
		s.kind = h.get("kind", "room")
		s.holds = int(h.get("holds", 4))
		shelters[s.id] = s
	_plan()


func add(id: String, team := "", bot := false) -> Person:
	var p := Person.new()
	p.id = id
	p.team = team if team != "" else id
	p.bot = bot
	people[id] = p
	return p


## Which shelter goes when. Corners in the first wave, one in three of the rest in the second, two in three of what is
## left in the great storm. Weak ones first, chance decides between equals.
func _plan() -> void:
	var weak := []
	for s: Shelter in shelters.values():
		if s.kind == "corner":
			_fail(s, FIRST)
		else:
			weak.append([(0.0 if s.kind == "room" else 1.0) + _rng.randf() * 0.9, s.id])
	weak.sort()
	var second := roundi(weak.size() * KvNightKind.breaks(level))
	var storm := roundi((weak.size() - second) * 2.0 / 3.0)
	for i in weak.size():
		if i < second:
			_fail(shelters[weak[i][1]], SECOND)
		elif i < second + storm:
			_fail(shelters[weak[i][1]], STILL + STILL_S / long)


func _fail(s: Shelter, wave_at: float) -> void:
	s.fails_at = long * (wave_at + _rng.randf_range(0.02, FAIL_OVER))


## s until the doors close.
func left() -> float:
	return maxf(long - t, 0.0)


## 0…1, how bad the weather is now. While everything hangs still it's as bad as it was, only silent.
func rage() -> float:
	match phase:
		"search": return 0.25
		"first": return 0.5
		"second", "still": return 0.72
		"storm": return 1.0
	return 0.0


func open() -> bool:
	return phase == "storm"


func step(dt: float) -> void:
	if phase == "closed":
		return
	t += dt
	if endless:
		return
	_turn()
	for s: Shelter in shelters.values():
		if not s.stands:
			continue
		while s.signs < SIGNS.size() and s.fails_at - t <= SIGNS[s.signs]:
			s.signs += 1
			sign_of.emit(s.id, s.signs)
		if t >= s.fails_at:
			s.stands = false
			failed.emit(s.id)
	if follows:
		if phase == "storm" and not called and left() <= LAST_CALL_S:
			called = true
			wave.emit("call")
		return
	for p: Person in people.values():
		_body(p, dt)
	if phase == "storm":
		if not called and left() <= LAST_CALL_S:
			called = true
			wave.emit("call")
		var out := outside()
		if out.is_empty() or (taken >= places) or t >= long:
			_close()


## Since when the Stopped walk, in s (below 0: not yet). On level 21 they don't wait for the great storm.
func walk_s() -> float:
	return t - (long * SECOND + 12.0 if level == EARLY else long * STILL + STILL_S)


## Do they hear and hold people now?
func haunted() -> bool:
	return phase == "storm" or level == EARLY and phase in ["second", "still"] and walk_s() > 0.0


func _turn() -> void:
	var k := t / long
	if not bell and k >= BELL:
		bell = true
		wave.emit("bell")
	var now := phase
	if t >= long * STILL + STILL_S:
		now = "storm"
	elif k >= STILL:
		now = "still"
	elif k >= SECOND:
		now = "second"
	elif k >= FIRST:
		now = "first"
	if now != phase:
		phase = now
		wave.emit(phase)


func _body(p: Person, dt: float) -> void:
	if p.state == "up":
		if p.warmth <= 0.0 and phase != "still":
			hurt(p.id, COLD_LOSS * dt, "", "cold")
	elif p.state == "down":
		if p.helped >= 0.0 and t - p.helped < HANDS_OFF_S:
			return                           # while somebody helps, no time is lost
		p.lifted = 0.0                       # whoever stops begins again
		p.down_s += dt
		if p.down_s >= DOWN_S:
			_out(p)


func hurt(id: String, by: float, who := "", with := "", head := false) -> void:
	var p: Person = people.get(id)
	if p == null or p.state != "up" or not is_finite(by) or by <= 0.0 or not may_hurt(who, id):
		return
	if who != "":
		by *= hard
	p.life = maxf(p.life - by, 0.0)
	if p.life > 0.0:
		return
	p.state = "down"
	p.down_s = 0.0
	p.lifted = 0.0
	p.helped = -1.0
	p.by = who
	p.with = with
	p.head = head
	if endless:                              # nobody lies there waiting: back in a moment
		_out(p)
		return
	went_down.emit(id)
	if _standing(p.team) == 0 and people.values().all(func(o: Person) -> bool: return o.team != p.team or o.state != "in"):
		for o: Person in people.values():          # nobody of theirs is left to help
			if o.team == p.team and o.state == "down":
				_out(o)


## Their own team (unless the room allows it), and who has only just come back.
func may_hurt(who: String, id: String) -> bool:
	if t < float(_safe.get(id, -1.0)):
		return false
	return who == id or friendly or not people.has(who) or people[who].team != people[id].team


## A room's match: up again, whole.
func back(id: String, safe_s := 0.0) -> void:
	var p: Person = people.get(id)
	if p == null:
		return
	p.state = "up"
	p.life = 100.0
	p.warmth = 100.0
	p.down_s = 0.0
	p.by = ""
	p.with = ""
	p.head = false
	p.out_at = -1.0
	_safe[id] = t + safe_s


## Whoever shoots needs no peace any more.
func brave(id: String) -> void:
	_safe.erase(id)


func safe(id: String) -> bool:
	return t < float(_safe.get(id, -1.0))


func heal(id: String, by: float) -> void:
	var p: Person = people.get(id)
	if p != null and p.state == "up" and is_finite(by) and by > 0.0:
		p.life = minf(p.life + by, 100.0)


## Somebody's hands are on them: they lose no time.
func helps(id: String) -> void:
	var p: Person = people.get(id)
	if p != null and p.state == "down":
		p.helped = t


## Somebody kneels beside them. Whoever stops begins again, and a second pair of hands makes it no faster.
func lift(id: String, dt: float, by := "") -> void:
	var p: Person = people.get(id)
	if p == null or p.state != "down" or p.helped == t and p.helper != by and dt < LIFT_S:
		return
	p.helped = t
	p.helper = by
	p.lifted += dt
	if p.lifted >= LIFT_S:
		p.state = "up"
		p.life = LIFTED_LIFE
		p.warmth = maxf(p.warmth, 20.0)
		stands_again.emit(id)


func stop_lifting(id: String) -> void:
	if people.has(id):
		people[id].lifted = 0.0


## share of the night → share of those who won't see the storm. Until then computer players attack only while fewer are gone:
## fifty in one lane would otherwise be ten after two minutes, and the rest of the night is empty (D-1839).
const GONE := [[0.0, 0.0], [0.10, 0.08], [0.20, 0.22], [0.45, 0.60], [0.70, 1.0]]
const CLIMB_FROM := 25                   ## where a mountain is the way to the last shelter …
const AT_THE_FOOT := 0.64                ## … so many should still be there when it begins: the best fight is up there (D-1864)
const AT_THE_DOOR := 1.4                 ## × the places: so many should still be there for the last shelter


## Whoever is attacked defends themselves, always. This is only about starting it.
func dares() -> bool:
	if endless or phase in ["still", "storm", "closed"]:
		return true
	var all := people.size()
	var gone := 0
	for p: Person in people.values():
		if p.state in ["down", "out"]:
			gone += 1
	var most := maxf(all - places * AT_THE_DOOR, all * 0.34)
	if level >= CLIMB_FROM:
		most = minf(most, all * (1.0 - AT_THE_FOOT))
	var now := t / long
	for i in range(1, GONE.size()):
		if now <= GONE[i][0]:
			return gone < 1.0 + most * lerpf(GONE[i - 1][1], GONE[i][1], inverse_lerp(GONE[i - 1][0], GONE[i][0], now))
	return gone < 1.0 + most


func _out(p: Person) -> void:
	if p.state == "out" or p.state == "in":
		return
	p.state = "out"
	p.out_at = t
	went_out.emit(p.id)


func _standing(team: String) -> int:
	return people.values().filter(func(o: Person) -> bool: return o.team == team and o.state == "up").size()


## Alive and not in the last shelter.
func outside() -> Array:
	return people.values().filter(func(p: Person) -> bool: return p.state in ["up", "down"])


## One place is always kept for the last one (or the last team) that is still alive outside.
func may_enter(id: String) -> bool:
	var p: Person = people.get(id)
	if p == null or phase != "storm" or p.state not in ["up", "down"] or taken >= places:
		return false
	var free := places - 1 - taken
	if p.bot:                                # a bot never takes the place of somebody real who is still out there
		free -= outside().filter(func(o: Person) -> bool: return not o.bot).size()
	return free > 0 or outside().all(func(o: Person) -> bool: return o.team == p.team)


func enter(id: String) -> bool:
	if not may_enter(id):
		return false
	var p: Person = people[id]
	if outside().all(func(o: Person) -> bool: return o.team == p.team):
		winner = p.team                      # nobody else was still out there
	p.state = "in"
	p.in_at = t
	taken += 1
	came_in.emit(id, taken)
	return true


## Somebody leaves their place again (a bot, for somebody real).
func give_back(id: String) -> void:
	var p: Person = people.get(id)
	if p != null and p.state == "in" and phase == "storm":
		p.state = "up"
		p.in_at = -1.0
		taken -= 1
		stands_again.emit(id)


## The server says how somebody is now.
func told(id: String, state: String) -> void:
	var p: Person = people.get(id)
	if p == null or p.state == state:
		return
	p.state = state
	match state:
		"down": went_down.emit(id)
		"out":
			p.out_at = t
			went_out.emit(id)
		"in":
			p.in_at = t
			taken += 1
			came_in.emit(id, taken)


func told_closed(who_won: String) -> void:
	if phase != "closed":
		phase = "closed"
		winner = who_won
		wave.emit("closed")


func _close() -> void:
	for p: Person in outside():
		_out(p)
	phase = "closed"
	if winner == "":                         # nobody was the last one out there: who came in last was the bravest
		var late := -1.0
		for p: Person in people.values():
			if p.state == "in" and p.in_at > late:
				late = p.in_at
				winner = p.team
	wave.emit("closed")


## Goes this one up a level? Half of a team inside saves the whole team.
func goes_up(id: String) -> bool:
	var p: Person = people.get(id)
	if p == null or phase != "closed":
		return false
	var team := people.values().filter(func(o: Person) -> bool: return o.team == p.team)
	var inside := team.filter(func(o: Person) -> bool: return o.state == "in").size()
	return inside > 0 and inside * 2 >= team.size()
