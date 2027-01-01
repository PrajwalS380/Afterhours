class_name KvNightBook
extends RefCounted
## What each player did in a shared night, counted by the server that saw it (LB-3). When their night ends it is said to the
## brain once (kv_night_said): Embers, coins and takedowns come from there, not from what a phone says. Lost calls are said
## again until there is an answer; the brain pays each night once.

const AGAIN_S := 5.0
const MOST := 10                         ## players in one call
const GIVE_UP_S := 1800.0

var name_ := ""                          ## this night's name: only so that the brain knows it again
var ask := Callable()                    ## KvBrain.ask. None: nobody is told (tests, a server of one's own)
var host: KvSurviveHost
var waits: Array = []                    ## [{ticket, token, night, at (ms), name}]
var said := 0
var _of := {}                            ## who → {id, deeds: KvDeeds, held: {gun → s}, there: s, from_ms, wore, in_: bool, done: bool, ticket, token}
var _next_ms := 0
var _busy := false


func begin(h: KvSurviveHost) -> void:
	host = h
	_of = {}
	name_ = "n-" + Crypto.new().generate_random_bytes(10).hex_encode()
	h.rules.went_down.connect(func(who: String) -> void: _each(func(_id: String, b: Dictionary) -> void: b.deeds.went_down(h.rules.t, _as(who, b))))
	h.rules.went_out.connect(func(who: String) -> void:
		_each(func(_id: String, b: Dictionary) -> void: b.deeds.went_out(h.rules.t, _as(who, b)))
		_ends.call_deferred(h, who))         # the blow that did it is heard a moment later
	h.rules.came_in.connect(func(who: String, _n: int) -> void:
		if _of.has(who):
			_of[who].in_ = not (h.others[who] as KvGuest).gone())
	h.struck.connect(func(who: String, by: String, how: Dictionary) -> void:
		_each(func(_id: String, b: Dictionary) -> void: b.deeds.hit(h.rules.t, _as(who, b), _as(by, b), how, h._with(by))))
	h.fired.connect(func(who: String, kind: String, _from: Vector3, _way: Vector3, _hits: Array) -> void:
		if _of.has(who) and _by_hand(who):
			_of[who].deeds.shots += 1
			_of[who].held[kind] = float(_of[who].held.get(kind, 0.0)) + KvWakings.USED_S)
	h.wears.connect(func(who: String) -> void:
		if _of.has(who) and h.others[who].wear != "" and h.others[who].wear != _of[who].wore and _by_hand(who):
			_of[who].deeds.coats += 1
		if _of.has(who):
			_of[who].wore = h.others[who].wear)
	h.rules.wave.connect(func(what: String) -> void:
		if what == "closed":
			for who: String in _of:
				_ends(h, who))


## A player has come, or is back: the same book goes on.
func came(g: KvGuest, token: String) -> void:
	if host == null or g.ticket == "" or host.room:
		return
	if not _of.has(g.id):
		_of[g.id] = {"id": g.id, "deeds": KvDeeds.new(), "held": {}, "there": host.rules.t, "from_ms": Time.get_ticks_msec(), "in_": false, "done": false, "wore": g.wear, "ticket": g.ticket, "token": token}


## They left on purpose and play their own.
func leaves(g: KvGuest) -> void:
	if _of.has(g.id):
		_ends(host, g.id, true)
		_of.erase(g.id)


func blow(g: KvGuest) -> void:
	if _of.has(g.id):
		_of[g.id].deeds.blows += 1


func step(dt: float) -> void:
	if not is_instance_valid(host):          # between two nights
		_of = {}
	for who: String in _of:
		var g := host.others.get(who) as KvGuest
		if g and not g.gone():
			_of[who].there = host.rules.t
			if g.fists.gun:
				_of[who].held[g.fists.arm] = float(_of[who].held.get(g.fists.arm, 0.0)) + dt
	if waits and not _busy and ask.is_valid() and Time.get_ticks_msec() >= _next_ms:
		_say()


# ---------------------------------------------------------------- one player's night

func _each(f: Callable) -> void:
	for who: String in _of:
		if not _of[who].done:
			f.call(who, _of[who])


func _as(who: String, b: Dictionary) -> String:
	return "me" if who == b.id else who


func _by_hand(who: String) -> bool:
	return not (host.others[who] as KvGuest).gone()


## Once for each: out, in when the doors closed, or gone. What the computer did while nobody was there isn't theirs.
func _ends(h: KvSurviveHost, who: String, quit := false) -> void:
	if h != host or not _of.has(who) or _of[who].done:
		return
	var b: Dictionary = _of[who]
	b.done = true
	var r := host.rules
	var p: KvSurvive.Person = r.people[who]
	var up: bool = p.state == "in" and b.in_
	var at := minf(p.out_at if p.out_at >= 0.0 and not up else r.t, r.t if up else b.there + KvGuest.AWAY_S)
	var d: KvDeeds = b.deeds
	var before := r.people.values().filter(func(o: KvSurvive.Person) -> bool: return o.id != who and o.state == "out" and (up or o.out_at < at)).size()
	waits.append({"ticket": b.ticket, "token": b.token, "name": name_, "at": Time.get_ticks_msec(), "night": {
		"level": r.level, "stayed": (Time.get_ticks_msec() - b.from_ms) / 1000, "before": before, "seconds": roundi(at), "up": up, "won": up and r.winner != "" and r.winner == p.team, "quit": quit or p.state == "up",
		"beaten": d.beaten(), "downs": d.downs, "hits": d.hits, "blows": d.blows, "shots": d.shots, "shots_hit": d.shots_hit, "heads": d.heads, "coats": d.coats, "arms": d.arms(),
		"with": b.held.keys().filter(func(k: String) -> bool: return b.held[k] >= KvWakings.USED_S)}})


# ---------------------------------------------------------------- to the brain

func _say() -> void:
	_busy = true
	var first: Dictionary = waits[0]
	var some := waits.filter(func(w: Dictionary) -> bool: return w.token == first.token and w.name == first.name).slice(0, MOST)
	var now := Time.get_ticks_msec()
	var r: Dictionary = await ask.call("kv_night_said", {"token": first.token, "night": first.name,
		"of": some.map(func(w: Dictionary) -> Dictionary: return {"ticket": w.ticket, "ago": (now - w.at) / 1000, "night": w.night})})
	_busy = false
	var of: Variant = r.get("of")
	if of is Array and of.size() == some.size():
		for i in some.size():
			if of[i] is Dictionary and of[i].get("why") != "busy":
				waits.erase(some[i])
				said += 1 if of[i].get("ok") == true else 0
		if waits:
			_next_ms = Time.get_ticks_msec() + (0 if some.any(func(w: Dictionary) -> bool: return not w in waits) else int(AGAIN_S * 1000))
		print("SURVIVE said: %d nights, %d wait" % [some.size(), waits.size()])
		return
	_next_ms = Time.get_ticks_msec() + int(AGAIN_S * 1000)
	waits = waits.filter(func(w: Dictionary) -> bool: return now - w.at < GIVE_UP_S * 1000)
