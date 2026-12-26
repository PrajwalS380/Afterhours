class_name KvMatch
extends RefCounted
## One match of a room (chapter 66): which mode, who is with whom, what counts and when it ends. Only rules, as KvSurvive:
## no picture, no place, no sound. KvSurviveNight asks it; with no match everything is as it always was.

signal scored(who: String, team: String)
signal rung(who: String, to: int)        ## Gun Ladder: another gun for this one
signal round_over(team: String)          ## Duel: this side has won the round, "" = nobody; everybody stands up again
signal ended(team: String)               ## the team, or on the ladder the one person, that won

## mode → most people, teams (0: everybody for themselves, or as many teams as needed), team sizes. As in server/src/rooms_kv.ts
const MODES := {
	"kv_survive": {"most": 50, "teams": 0, "sizes": [1, 2, 4]},
	"kv_deathmatch": {"most": 16, "teams": 2, "sizes": [8]},
	"kv_ladder": {"most": 16, "teams": 0, "sizes": [1]},
	"kv_armoury": {"most": 10, "teams": 1, "sizes": [10]},
	"kv_duel": {"most": 4, "teams": 2, "sizes": [1, 2]},
	"kv_snipers": {"most": 16, "teams": 2, "sizes": [8]},
	"kv_hardcore": {"most": 50, "teams": 0, "sizes": [1, 2, 4]},
}
## rule → what it may be, the first one is as usual. `for`: the modes it means something in. `all`: only with a Master Key. As in server/src/rooms_kv.ts
const RULES := {
	"level": {"of": [1], "for": ["kv_survive", "kv_hardcore"]},
	"team_size": {"of": [1, 2, 4], "for": ["kv_survive", "kv_hardcore", "kv_duel"]},
	"bots": {"of": ["fill", "off", "only"], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel", "kv_ladder"]},
	"bots_skill": {"of": ["normal", "easy", "hard"], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel", "kv_ladder"]},
	"view": {"of": ["free", "tpp", "fpp"], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel", "kv_ladder"]},
	"friendly_fire": {"of": [false, true], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel"]},
	"length": {"of": [1, 0.5, 0.75, 1.5], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel"]},
	"guns": {"of": ["all", "pistol", "smg", "ar", "shotgun", "sniper", "none"], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_duel"], "all": true},
	"crates": {"of": [1, 0, 0.5, 2, 3], "for": ["kv_survive", "kv_hardcore"], "all": true},
	"damage": {"of": [1, 0.5, 0.75, 1.5, 2], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel", "kv_ladder"], "all": true},
	"weather": {"of": ["level", "clear", "rain", "fog", "snow", "storm"], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel", "kv_ladder"], "all": true},
	"start": {"of": ["empty", "dressed", "armed"], "for": ["kv_survive", "kv_hardcore"], "all": true},
	"assist": {"of": [true, false], "for": ["kv_survive", "kv_hardcore", "kv_deathmatch", "kv_snipers", "kv_duel", "kv_ladder"], "all": true},
	"crosshair": {"of": [true, false], "for": ["kv_survive", "kv_deathmatch", "kv_snipers", "kv_duel", "kv_ladder"], "all": true},
}
const TO := {"kv_snipers": 30, "kv_duel": 4}      ## what a team needs, 40 takedowns where nothing stands here; the duel counts rounds: best of 7
const ROUND_S := 90.0                    ## of a duel, then whoever stands better has it
const LONG_S := 600.0                    ## and then it ends anyway
const BACK_S := 3.0                      ## s on the ground
const SAFE_S := 2.5                      ## s after it in which nobody can hurt you, unless you shoot first
## From small to large; the last is a stick. Who is felled with one loses a rung.
const LADDER := ["vesper", "revolver", "khatmal", "bagula", "shotgun", "breaker", "kestrel", "shikra", "rifle", "longshot", "winch", "bamboo"]
const EACH := 2                           ## takedowns for the next rung; the last one needs only one
const SHORT := ["vesper", "revolver", "khatmal", "bagula", "shotgun", "breaker"]
const LONG := ["kestrel", "shikra", "rifle", "longshot", "longeye", "winch"]
const KINDS := {"pistol": ["vesper", "revolver"], "smg": ["khatmal"], "ar": ["kestrel", "shikra"], "shotgun": ["bagula", "shotgun", "breaker"], "sniper": ["longshot", "rifle", "longeye"], "none": []}
const STICKS := ["bamboo", "bat", "umbrella", "knife"]
const BOTS := {"easy": 2, "normal": 8, "hard": 22}      ## in a fight without levels: as good as at this one
const WEATHER := {"clear": ["clear"], "rain": ["rain"], "fog": ["fog"], "snow": ["frost"], "storm": ["gale"]}

static var wanted := {}                  ## the next night belongs to a room: {mode, level, team_size, rules, seats: [{id, name, team, bot}]}. The first one is you
static var together := false            ## the night that begins is a room's match on the server
static var last := {}                    ## what came out of it, for the table in the room

var mode := "kv_survive"
var rules := {}
var level := 1
var team_size := 1
var seats: Array = []
var seed_ := 1
var teams := {}                          ## who → team
var names := {}
var points := {}                         ## team → takedowns
var rungs := {}                          ## who → rung
var halves := {}                         ## who → takedowns on this rung
var all := {}                            ## who → {downs, falls, hurt}
var t := 0.0
var over := false
var round_t := 0.0                       ## s of this round
var rounds := 0                          ## of the duel, those that are over
var _out := {}                           ## who is out in this round
var _harm := {}                          ## who → harm done in this round
var _rests := 0.0                        ## s until the next round
var winner := ""


## The way back from a match on the server: the line isn't needed any more, and the next night is your own.
static func go_home() -> void:
	together = false
	KvSurviveNight.online = false
	NetService.disconnect_from_server()


static func of(d: Dictionary, seed__: int) -> KvMatch:
	var m := KvMatch.new()
	m.mode = str(d.get("mode", "kv_survive")) if MODES.has(str(d.get("mode", ""))) else "kv_survive"
	m.level = maxi(int(d.get("level", 1)), 1)
	var sizes: Array = MODES[m.mode].sizes
	m.team_size = int(d.get("team_size", 0)) if int(d.get("team_size", 0)) in sizes else int(sizes[0])
	m.rules = checked(d.get("rules", {}))
	m.seats = _two_sides(d.get("seats", [])) if m.two_sides() and str(m.rule("bots")) == "off" else d.get("seats", [])
	if m.mode == "kv_duel":                  # as many on the other side as the fuller one has
		for side in 2:
			m.team_size = clampi(m.seats.filter(func(s: Dictionary) -> bool: return int(s.get("team", 0)) == side).size(), m.team_size, 2)
	m.seed_ = seed__
	return m


## Two or more friends who all sit on one side have nobody to fight when no computer comes: the last one goes over.
static func _two_sides(seats_: Array) -> Array:
	var here := seats_.map(func(s: Dictionary) -> int: return clampi(int(s.get("team", 0)), 0, 1))
	if seats_.size() < 2 or here.min() != here.max():
		return seats_
	var out := seats_.duplicate(true)
	out[-1].team = 1 - here[0]
	return out


## Every rule with a value it may have.
static func checked(asked: Dictionary) -> Dictionary:
	var out := {}
	for r: String in RULES:
		if r not in ["level", "team_size"]:
			out[r] = asked[r] if asked.has(r) and same_in(asked[r], RULES[r].of) else RULES[r].of[0]
	return out


## A number out of a message may be 1 or 1.0, and "all" is not the same kind of thing as true.
static func same_in(v: Variant, of_: Array) -> bool:
	return of_.any(func(o: Variant) -> bool: return same(v, o))


static func same(a: Variant, b: Variant) -> bool:
	var numbers := [TYPE_INT, TYPE_FLOAT]
	return (typeof(a) == typeof(b) or typeof(a) in numbers and typeof(b) in numbers) and a == b


## Back after a moment, and no night that comes to its end?
func fights() -> bool:
	return mode in ["kv_deathmatch", "kv_ladder", "kv_armoury", "kv_duel", "kv_snipers"]


## Two sides against each other, yellow and black?
func two_sides() -> bool:
	return sides_of(mode)


static func sides_of(mode_: String) -> bool:
	return int(MODES[mode_].teams) == 2


## Without a point in the middle, a map and names.
func hard() -> bool:
	return mode == "kv_hardcore"


## Nobody to fight, no clock: only to try things.
func visits() -> bool:
	return mode == "kv_armoury"


func rule(r: String) -> Variant:
	return rules.get(r, RULES[r].of[0])


## How many people there are, those with a phone and the computer's.
func people(of_level: int) -> int:
	var n := maxi(seats.size(), 1)
	if visits() or str(rule("bots")) == "off":
		return n
	return maxi(n, {"kv_survive": of_level, "kv_hardcore": of_level, "kv_deathmatch": 12, "kv_snipers": 12, "kv_ladder": 10, "kv_duel": team_size * 2}.get(mode, 1))


## Everybody gets a seat: who sat down in the room keeps it, the others fill the teams that have fewest.
func seat(who: String, i: int) -> String:
	var team := ""
	if i < seats.size():
		names[who] = str(seats[i].get("name", ""))
		if mode != "kv_ladder":
			team = "team%d" % int(seats[i].get("team", 0))
	if team == "" and mode == "kv_ladder":
		team = who
	elif team == "":
		team = _least()
	teams[who] = team
	points[team] = int(points.get(team, 0))
	all[who] = {"downs": 0, "falls": 0, "hurt": 0.0}
	if mode == "kv_ladder":
		rungs[who] = 0
	return team


func _least() -> String:
	var most := int(MODES[mode].teams) if int(MODES[mode].teams) > 0 else ceili(50.0 / team_size)
	var taken := {}
	for s: Dictionary in seats:              # a seat somebody chose is theirs, also when they come later
		taken["team%d" % int(s.get("team", 0))] = 0
	for w: String in teams:
		taken[teams[w]] = int(taken.get(teams[w], 0)) + 1
	var best := ""
	var fewest := 99
	for k in most:
		var n := int(taken.get("team%d" % k, 0))
		if int(MODES[mode].teams) > 0:
			if n < fewest:
				fewest = n
				best = "team%d" % k
		elif n < team_size:                  # fill one team after the other: nobody is alone who needn't be
			return "team%d" % k
	return best if best != "" else "team%d" % most


func mates(a: String, b: String) -> bool:
	return a != b and teams.has(a) and teams.get(a) == teams.get(b)


func may_hurt(by: String, who: String) -> bool:
	return not visits() and (by == who or not mates(by, who) or bool(rule("friendly_fire")))


## The guns this match may have.
func guns() -> Array:
	var k := str(rule("guns")) if mode != "kv_snipers" else "sniper"
	return SHORT + LONG if k == "all" else KINDS[k]


## What is on your strap when you come back: the same lot for both sides, another one with each life.
func kit(who: String, life: int) -> Array:
	if visits():
		return ["kestrel", "vesper"]
	if mode == "kv_ladder":
		return [LADDER[clampi(int(rungs.get(who, 0)), 0, LADDER.size() - 1)]]
	var may := guns()
	if may.is_empty():
		return [STICKS[(seed_ + life) % STICKS.size()]]
	var long := may.filter(func(g: String) -> bool: return g in LONG)
	var short := may.filter(func(g: String) -> bool: return g in SHORT)
	var out := []
	for l: Array in [long, short]:
		if not l.is_empty():
			out.append(l[posmod(seed_ + life * 5, l.size())])
	return out


func hurt(who: String, by: String, much: float) -> void:
	if by != who and all.has(by) and not mates(by, who):
		all[by].hurt += much
		_harm[by] = float(_harm.get(by, 0.0)) + much


## Somebody is out. "" = the cold, the sea, their own tin.
func felled(who: String, by: String, with := "") -> void:
	if over or not all.has(who):
		return
	all[who].falls += 1
	var counts := by != "" and by != who and all.has(by) and not mates(by, who)
	if counts:
		all[by].downs += 1
	match mode:
		"kv_duel":
			if _rests <= 0.0:
				_out[who] = true
				var side: String = teams[who]
				if teams.keys().all(func(w: String) -> bool: return teams[w] != side or _out.has(w)):
					_round(_other(side))
		"kv_deathmatch", "kv_snipers":
			if counts:
				points[teams[by]] += 1
				scored.emit(by, teams[by])
				if points[teams[by]] >= to():
					_end(teams[by])
		"kv_ladder":
			if counts:
				if with in STICKS or with == "fist":
					_step(who, -1)
				if int(rungs[by]) == LADDER.size() - 1:
					_end(by)
				elif with == LADDER[int(rungs[by])] or with == "fist":
					halves[by] = int(halves.get(by, 0)) + 1
					if halves[by] >= EACH or with == "fist":
						_step(by, 1)
				scored.emit(by, teams[by])
		_:
			if counts:
				points[teams[by]] += 1


## Out in this round of a duel, also while the next one is about to begin?
func sits_out(who: String) -> bool:
	return mode == "kv_duel" and (_out.has(who) or _rests > 0.0)


static func _other(side: String) -> String:
	return "team1" if side == "team0" else "team0"


func _round(side: String) -> void:
	rounds += 1
	round_t = 0.0
	_rests = BACK_S
	_out = {}
	_harm = {}
	if side != "":
		points[side] = int(points.get(side, 0)) + 1
		scored.emit("", side)
		if points[side] >= to():
			_end(side)
			return
	round_over.emit(side)


## The time of a round is over: more people standing, then more harm done; the same of both: nobody has it.
func _better() -> String:
	var n := {"team0": [0, 0.0], "team1": [0, 0.0]}
	for w: String in teams:
		if n.has(teams[w]):
			n[teams[w]][0] += int(not _out.has(w))
			n[teams[w]][1] += float(_harm.get(w, 0.0))
	return "" if n.team0 == n.team1 else "team0" if n.team0 > n.team1 else "team1"


func _step(who: String, by: int) -> void:
	halves[who] = 0
	var now := clampi(int(rungs[who]) + by, 0, LADDER.size() - 1)
	if now != int(rungs[who]):
		rungs[who] = now
		rung.emit(who, now)


## How many takedowns a team needs.
func to() -> int:
	return maxi(roundi(float(TO.get(mode, 40)) * float(rule("length"))), 1)


func left() -> float:
	return maxf(ROUND_S - round_t if mode == "kv_duel" else LONG_S * float(rule("length")) - t, 0.0)


func step(dt: float) -> void:
	if over or not fights():
		return
	t += dt
	if mode == "kv_duel":
		_rests = maxf(_rests - dt, 0.0)
		if _rests > 0.0:
			return
		round_t += dt
		if left() <= 0.0:
			_round(_better())
		if not over and rounds >= to() * 4:  # two who only hide
			_end(leader())
		return
	if left() <= 0.0 and not visits():
		_end(leader())


## Who is ahead. The same number: whoever took less harm for it.
func leader() -> String:
	var best := ""
	var most := [-1, -INF]
	for w: String in all:
		var k := w if mode == "kv_ladder" else str(teams[w])
		var n := int(rungs[w]) if mode == "kv_ladder" else int(points[k])
		var falls := 0
		for o: String in all:
			if o == w or mode != "kv_ladder" and teams[o] == k:
				falls += int(all[o].falls)
		if n > most[0] or n == most[0] and -falls > most[1]:
			most = [n, -falls]
			best = k
	return best


func _end(who: String) -> void:
	if over:
		return
	over = true
	winner = who
	ended.emit(who)


func won(who: String) -> bool:
	return winner != "" and (winner == who or winner == str(teams.get(who, "-")))


## Everybody, the best first: [{who, name, team, place, downs, falls, hurt, rung, won}]
func table(order: Array = []) -> Array:
	var out := []
	for w: String in all:
		out.append({"who": w, "name": str(names.get(w, "")), "team": teams[w], "downs": int(all[w].downs), "falls": int(all[w].falls), "hurt": roundi(all[w].hurt), "rung": int(rungs.get(w, 0)) + 1, "won": won(w)})
	if not order.is_empty():                 # survival: who stayed longest
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return order.find(a.who) < order.find(b.who))
	elif mode == "kv_ladder":
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a.won, a.rung, a.downs, -a.falls] > [b.won, b.rung, b.downs, -b.falls])
	else:
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return [a.downs, a.hurt] > [b.downs, b.hurt])
	for i in out.size():
		out[i].place = i + 1
	return out
