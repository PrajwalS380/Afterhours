class_name KvSurviveHost
extends KvSurviveNight
## The server of a shared survival night: the same rules, the same others, and players instead of some of them. It
## decides every blow, shot, coat and place in the hall. A phone only says what its player wants, and is told only of
## people its player could see or hear. Start: -- --server --mode survive --level 1

const EVERY := 2                         ## ticks between two snapshots
const LOOK_EVERY := 6
const KEEPS_T := 30                      ## ticks somebody stays told after going out of sight
const HEARS := 10.0                      ## m
const SEES := 120.0
const LEAD := 0.35                       ## s
const ALL_LINES_M := 30.0                ## m: nearer than this everything of them is looked for at every look
const TURNS := 3                         ## farther away each line but the first is drawn in every third one
const SILENT_EVERY := 150                ## ticks
const RARE_M := 50.0                     ## m: beyond this only every second look
const ELBOW_M := 1.5                     ## m: more room than this two people never keep (_room)
const NEAR_M := 2.7                      ## m from the body to a thing it takes
const BACK_T := 14                       ## ticks a shot is looked back at the most
const JOIN_UNTIL := 0.16                 ## of the night: later you'd wake among people who have everything
const COAT_M := 45.0                     ## m from where a player wakes to a coat that waits for them
const NEXT_S := 15.0                     ## s after the doors closed

signal finished

const PALE_EVERY := 6                    ## ticks: where the Stopped are, five times a second
var tick := 0
var spent_us := 0
var worst_us := 0
var sent := 0
var closed_s := 0.0
var _held := false
var match_ := {}                         ## a room's match (KvMatch.of), {} = a night for whoever comes
var book: KvNightBook                    ## null: a room's match, or nobody counts
var near_voice := false                  ## may strangers hear each other?
var tongues: KvVoiceBook                 ## who doesn't hear whom, and the last 60 s (LB-6)
var voices := 0                          ## packets that went on
var deliver := NetService.send_packet    ## a test listens here
var say := NetService.send_event          ## and here
var clock := KvTickClock.new()           ## what a whole tick costs, everybody in it
var _by_num := {}
var _news: Array[Dictionary] = []        ## what happened in this tick: {e, near: [nums] or null}
var _past := {}                          ## tick → {id → place}
var _water := 0.0                        ## m, the flood here: no picture of it, only its cold
var _told := {}                          ## num → bytes of this tick
var _shown_at := {}                      ## num → the points of them that can be seen in this tick
var _line := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.ZERO, 1)


func _ready() -> void:
	name = "Host"
	add_child(clock)
	KvSurvivor.far_m = -1.0                  # nobody looks
	KvWarm.up()
	level = maxi(level, 1)
	if not match_.is_empty():
		room = KvMatchNight.of(self, match_)
		room.serves = true
		room.before()
		add_child(room)
	ground = KvGround.at_level(level)
	rules.begin(level, seed_, KvShelters.houses(ground))
	_world()
	for i in (room.many() if room else int(KvSurvive.of_level(level).people)):
		_somebody(i)
		others["p%d" % i].num = i
		_by_num[i] = others["p%d" % i]
		others["p%d" % i].look.unseen = true
	if room:
		room.dress()
		if not room.m.fights():
			clothes.people = room.many()
			arms.people = clothes.people
			crates.people = clothes.people
		room.begin()
		_news.clear()
	hiding()                                 # or whoever first looks for cover makes everybody wait
	rules.wave.connect(_wave)
	struck.connect(func(who: String, _by: String, _how: Dictionary) -> void:      # whoever is hit lets go of the one they help
		var o: KvGuest = others.get(who) as KvGuest
		if o and o.prying.begins_with("lift/"):
			o.prying = "")
	rules.went_down.connect(_went_down)
	rules.went_out.connect(_went_out)
	rules.went_down.connect(func(who: String) -> void: tell(_fell(who, "down")))
	rules.went_out.connect(func(who: String) -> void: tell(_fell(who, "out")))
	rules.stands_again.connect(func(who: String) -> void: tell({"k": "state", "n": others[who].num, "s": "up"}))
	rules.came_in.connect(func(who: String, _n: int) -> void: tell({"k": "state", "n": others[who].num, "s": "in"}))
	rules.wave.connect(func(what: String) -> void:
		if what == "closed":
			tell({"k": "closed", "winner": rules.winner}))
	clothes.gone.connect(func(id: String) -> void: tell({"k": "gone", "id": id}))
	arms.gone.connect(func(id: String) -> void: tell({"k": "gone", "id": id}))
	clothes.placed.connect(func(d: Dictionary) -> void: tell({"k": "coat", "d": d}))
	arms.placed.connect(func(d: Dictionary) -> void: tell({"k": "arm", "d": d}))
	crates.opened.connect(func(_at: Vector3, by: String) -> void: tell({"k": "crate", "id": crates.all.filter(func(c: Dictionary) -> bool: return c.at == _at)[0].id, "h": crates.all.filter(func(c: Dictionary) -> bool: return c.at == _at)[0].holds, "n": others[by].num if others.has(by) else -1}))
	tossed.connect(func(who: String, kind: String, from: Vector3, v: Vector3) -> void: tell({"k": "toss", "n": others[who].num, "what": kind, "from": from, "v": v}))
	burst.connect(func(_who: String, kind: String, at: Vector3) -> void: tell({"k": "burst", "what": kind, "at": at}))
	trunks.placed.connect(func(d: Dictionary) -> void: tell({"k": "trunk", "d": d}))
	trunks.opened.connect(func(d: Dictionary, by: String) -> void: tell({"k": "opened", "id": d.id, "h": d.holds, "n": others[by].num if others.has(by) else -1}))
	holds.connect(func(who: String) -> void: tell({"k": "holds", "who": who}))
	wears.connect(func(who: String) -> void: tell({"k": "wears", "who": who}))
	fired.connect(_tell_shot)
	struck.connect(func(who: String, by: String, how: Dictionary) -> void:
		var e := how.duplicate()
		e.merge({"k": "hit", "n": others[who].num, "by": others[by].num})
		tell(e, [others[who].num, others[by].num]))


## The lane, its walls, and what lies in it. No weather to look at, no sound.
func _world() -> void:
	lane.lamps = false
	lane.quarter = ground.quarter
	lane.last = ground.last
	add_child(lane)
	walker.position = Vector3(0, -80, 0)     # nobody; only so that "where do they look from" has an answer
	add_child(walker)
	walker.process_mode = Node.PROCESS_MODE_DISABLED
	walker.ways = KvWays.of(lane.plan)
	shelters.setup(lane.plan, rules)
	add_child(shelters)
	shelters.broke.connect(lane.doors.burst)
	clothes.plan = lane.plan
	clothes.seed_ = seed_
	clothes.people = int(KvSurvive.of_level(level).people)
	arms.people = clothes.people
	arms.seed_ = seed_
	arms.level = rules.level
	arms.plan = lane.plan
	crates.plan = lane.plan
	crates.people = clothes.people
	crates.seed_ = seed_
	crates.arms = arms
	crates.clothes = clothes
	crates.opened.connect(_heard)
	mind.begin(KvStopped.who(seed_, stopped_many(level), lane.plan), lane.plan)
	tosses.over.connect(_bursts)
	add_child(tosses)
	trunks.arms = arms
	trunks.clothes = clothes
	add_child(trunks)
	add_child(guns)
	add_child(crates)
	add_child(arms)
	add_child(clothes)
	hall.plan = lane.plan
	hall.rules = rules
	add_child(hall)
	_water = KvNightKind.sky(level, "search", SKY)[5]
	_new_here()
	layer.add_child(feel)
	add_child(layer)


# ---------------------------------------------------------------- who is here

func guests() -> Array:
	return others.values().filter(func(o: KvSurvivor) -> bool: return o.real)


## A player takes the place of a computer, or their own again. null: this night is too far on.
## They had their one life tonight.
func was_out(ticket: String) -> bool:
	return ticket != "" and guests().any(func(g: KvGuest) -> bool: return g.ticket == ticket and rules.people[g.id].state == "out")


## Plays this night still: who comes back gets in, though nobody new does.
func was_in(ticket: String) -> bool:
	return ticket != "" and rules.phase != "closed" and guests().any(func(g: KvGuest) -> bool: return g.ticket == ticket and rules.people[g.id].state != "out")


## `seat`: in a room's match everybody has their own.
func join(peer: int, ticket: String, seat := "") -> KvGuest:
	for g: KvGuest in guests():
		if ticket != "" and g.ticket == ticket:
			if rules.people[g.id].state == "out" and not rules.endless or rules.phase == "closed":
				return null                    # one life a night
			g.again_here(peer)
			return g
	if room == null and rules.t > rules.long * JOIN_UNTIL:
		return null
	var free := others.values().filter(func(o: KvSurvivor) -> bool: return not o.real and rules.people[o.id].state == "up" and o.fists.arm == "" and o.wear == "")
	if free.is_empty():
		free = others.values().filter(func(o: KvSurvivor) -> bool: return not o.real and rules.people[o.id].state == "up")
	if seat != "":
		if not others.has(seat) or others[seat].real or not rules.endless and rules.people[seat].state != "up":
			return null
		free = [others[seat]]
	if free.is_empty():
		return null
	var all := everybody()
	var alone := {}                          # m to the next one: counted once for each, not at every comparison
	for o: KvSurvivor in free:
		var near := INF
		for p: Array in all:
			if p[0] != o.id:
				near = minf(near, o.at().distance_squared_to(p[1]))
		alone[o.id] = near
	free.sort_custom(func(a: KvSurvivor, b: KvSurvivor) -> bool: return alone[a.id] > alone[b.id])
	var dressed := free.filter(func(o: KvSurvivor) -> bool: return o.wear != "" or not coat_near(o.at()).is_empty())      # alone, but with something to find
	if not dressed.is_empty():
		free = dressed
	var was: KvSurvivor = free[0]
	if room == null:
		let_fall(was.id)
		place_falls(was.id, 0)
		place_falls(was.id, 1)
	was.fists.pockets = {}
	var g := KvGuest.new()
	g.id = was.id
	g.num = was.num
	g.who = was.who
	g.night = self
	g.ways = walker.ways
	g.ticket = ticket
	var at := was.at()
	if was.wear == "":
		var c := coat_near(at)
		if not c.is_empty():
			c.kept = g.id
			c.kept_till = rules.t + KvSurvivor.YOURS_S
	others.erase(was.id)
	remove_child(was)
	was.queue_free()
	add_child(g)
	others[g.id] = g
	_by_num[g.num] = g
	g.look.unseen = true
	g.begin(g.num, seed_, at)
	g.body.pace.load_kg = 0.0                # as on their own phone, or every step is set right
	g.last.yaw = g.facing - PI
	g.fists = KvFists.new()
	g.fists.owner = g.id
	g.fists.look = g.look
	g.fists.others = _targets_of.bind(g.id)
	g.fists.landed.connect(_hit.bind(g.id))
	g.fists.broke.connect(_broke.bind(g.id))
	var p: KvSurvive.Person = rules.people[g.id]
	p.bot = false
	p.life = 100.0
	p.warmth = 100.0
	g.needs.warmth = 78.0
	g.again_here(peer)
	if room:
		room.came(g.id)
	tell({"k": "real", "n": g.num})
	wears.emit(g.id)
	return g


## What a player's guns wear, for all who see them.
func dresses(g: KvGuest, looks: Dictionary) -> void:
	if g.looks != looks and not (room and room.visit):      # in the Armoury it's what they took last
		g.looks = looks
		holds.emit(g.id)


func look_on(who: String, gun: String) -> String:
	return str((others[who] as KvGuest).looks.get(gun, "")) if others.get(who) is KvGuest else ""


## The looks of what they carry now, the one in the hand first, then the strap; last the set they wear.
func _looks_of(o: KvSurvivor) -> Array:
	return [look_on(o.id, o.fists.arm), look_on(o.id, str(o.fists.slung[0].get("kind", ""))), look_on(o.id, str(o.fists.slung[1].get("kind", ""))), look_on(o.id, "set")]


## The nearest free coat that a player who wakes here can find, and that isn't kept for another player.
func coat_near(at: Vector3) -> Dictionary:
	var best := {}
	var far := COAT_M
	for c: Dictionary in clothes.hang:
		if not c.free or c.for != "" or KvSurvivor.kept_from(c, "", rules.t) or absf(c.at.y - at.y) > 3.0:
			continue
		var d: float = c.at.distance_to(at)
		if d < far:
			far = d
			best = c
	return best


## Back on their feet somewhere: only their own phone is told where, the others see it when they may.
func stands(who: String, at: Vector3, yaw: float) -> void:
	var o: KvSurvivor = others[who]
	o.stand_again(at, yaw + PI)
	if not o.real:
		tell({"k": "stand", "n": o.num})
	if o is KvGuest:
		var g := o as KvGuest
		g.queue.clear()
		g.last.yaw = yaw
		g.knows.clear()
		_news.append({"e": {"k": "stand", "n": o.num}, "about": [], "not": g.num})
		if g.peer != 0 and g.ready_:
			say.call(g.peer, {"type": "sv", "l": [{"k": "stand", "n": g.num, "at": at, "yaw": yaw}]})


func left(g: KvGuest) -> void:
	g.peer = 0
	g.ready_ = false


## All a phone needs to build this night.
func all_of(g: KvGuest) -> Dictionary:
	var all := _all_of(g)
	if room:
		all.room = room.told_all()
	return all


func _all_of(g: KvGuest) -> Dictionary:
	return {"type": "survive", "level": level, "seed": seed_, "t": rules.t, "tick": tick, "n": g.num, "at": g.at(), "yaw": g.last.yaw, "taken": rules.taken,
		"people": others.values().map(func(o: KvSurvivor) -> Dictionary: return {"n": o.num, "real": o.real, "wear": o.wear, "arm": o.fists.arm, "r": o.fists.gun.rounds if o.fists.gun else 0, "s": o.fists.gun.spare if o.fists.gun else 0, "x": o.fists.gun.x if o.fists.gun else 0, "slung": o.fists.slung, "place": o.fists.place, "pockets": o.fists.pockets, "l": _looks_of(o), "state": rules.people[o.id].state}),
		"coats": clothes.hang.map(KvSurviveHost.coat_out), "arms": arms.lies.map(KvSurviveHost.arm_out),
		"crates": crates.all.map(func(c: Dictionary) -> Dictionary: return {"where": c.where, "open": c.open, "bandage": c.bandage, "holds": _left_in(c)}),
		"trunks": trunks.all.map(_trunk_out), "dark": mind.out.keys(), "near_voice": near_voice}


## What still lies in an open one. What is in a shut one nobody is told.
func _left_in(d: Dictionary) -> Array:
	return d.more.map(func(m: Dictionary) -> String: return m.kind) if d.open else []


func _trunk_out(d: Dictionary) -> Dictionary:
	return {"at": d.at, "turn": d.turn, "look": d.look, "open": d.open, "bandage": d.bandage, "holds": _left_in(d), "n": others[d.n].num}


## Who fell, by whom and with what: everybody may know.
func _fell(who: String, s: String) -> Dictionary:
	var p: KvSurvive.Person = rules.people[who]
	return {"k": "state", "n": others[who].num, "s": s, "by": others[p.by].num if others.has(p.by) else -1, "with": p.with, "head": p.head}


func _say_fall(_who: String, _out: bool) -> void:
	pass


static func coat_out(d: Dictionary) -> Dictionary:
	return {"kind": d.kind, "at": d.at, "turn": d.turn, "lying": d.lying, "free": d.free}


static func arm_out(d: Dictionary) -> Dictionary:
	return {"kind": d.kind, "where": d.where, "free": d.free, "r": d.rounds, "s": d.spare, "x": d.x}


# ---------------------------------------------------------------- telling

## `about`: only for those who may know of one of these people. Written out at the end of the tick, when it's all true.
func tell(e: Dictionary, about := []) -> void:
	_news.append({"e": e, "about": about})


func _tell_shot(who: String, kind: String, from: Vector3, way: Vector3, hits: Array) -> void:
	var e := {"k": "shot", "n": others[who].num, "kind": kind, "from": from, "way": way, "hits": hits.map(func(h: Dictionary) -> Array: return [h.at, h.get("normal", Vector3.UP), h.wall])}
	_news.append({"e": e, "about": [others[who].num], "near": from})
	for h: Dictionary in hits:
		for n in KvLampGlass.hit(lane.plan, from, h.at, {}, 0.6):
			var id := "lane/lamp/%d" % n
			if not mind.out.has(id):
				mind.out[id] = true
				tell({"k": "lamp", "id": id, "way": way})


func _send_news() -> void:
	if _news.is_empty():
		return
	for n: Dictionary in _news:              # what it is at the end of the tick
		var e: Dictionary = n.e
		match e.k:
			"coat": e.d = coat_out(e.d)
			"arm": e.d = arm_out(e.d)
			"trunk": e.d = _trunk_out(e.d)
			"holds", "wears":
				var o: KvSurvivor = others[e.who]
				e.n = o.num
				if e.k == "wears":
					e.what = o.wear
				else:
					e.merge({"what": o.fists.arm, "r": o.fists.gun.rounds if o.fists.gun else 0, "s": o.fists.gun.spare if o.fists.gun else 0, "x": o.fists.gun.x if o.fists.gun else 0, "slung": o.fists.slung.duplicate(true), "place": o.fists.place, "pockets": o.fists.pockets.duplicate(), "l": _looks_of(o)})
				e.erase("who")
	for g: KvGuest in guests():
		if g.peer == 0 or not g.ready_:
			continue
		var list := []
		for n: Dictionary in _news:
			if n.get("not", -1) == g.num:
				continue
			if n.about.is_empty() or n.about.any(func(x: int) -> bool: return x == g.num or g.knows.has(x)) or n.has("near") and g.at().distance_to(n.near) < KvGuns.HEARD:
				list.append(n.e)
		if not list.is_empty():
			say.call(g.peer, {"type": "sv", "l": list})
	_news.clear()


# ---------------------------------------------------------------- what phones want

func wants(g: KvGuest, e: Dictionary) -> void:
	if str(e.get("do", "")) == "ears":       # who is out may still choose what they hear
		var v: Variant = e.get("v", KvVoice.NEAR)
		g.ears = clampi(int(v), 0, 2) if v is int or v is float and is_finite(v) else KvVoice.OFF
		return
	if str(e.get("do", "")) in ["hush", "report_voice"]:      # and so may they make somebody silent
		_about_voice(g, e)
		return
	if g.gone() or rules.people[g.id].state != "up":
		return
	if g.prying.begins_with("lift/") and (str(e.get("do", "")) in ["blow", "slip", "toss", "fire"] or e.get("do") == "take" and not str(e.get("id", "")).begins_with("lift/")):
		g.prying = ""                        # no hand is free for that
	match str(e.get("do", "")):
		"take":
			_takes(g, str(e.get("id", "")))
		"pry":                                 # the lid gives way only to somebody who really worked at it
			if g.prying.begins_with("lift/") and g.lift_sure:
				return
			g.prying = ""
			if str(e.get("id", "")).begins_with("lift/"):
				_kneels(g, str(e.id))
				return
			var c := _crate(str(e.get("id", "")))
			if not c.is_empty() and not c.open and _reach(g, c.at):
				g.prying = c.id
				var t: Variant = e.get("t", 0)      # the word may have waited while the line was silent, and they worked meanwhile
				g.pry_from = g.began(t if t is int else 0, tick, ceili(KvCrates.takes(c) * Engine.physics_ticks_per_second))      # both words may come together
				g.pried_at = g.at()
				g.goal = c
		"blow":
			if still() or tick < g.busy_until:
				return
			g.foe_near = _name(e.get("foe", -1))
			g.foe_s = KvGuest.FOE_S
			if g.fists.blow(bool(e.get("heavy", false))):
				if book:
					book.blow(g)
				tell({"k": "blow", "n": g.num, "foe": int(e.get("foe", -1)), "heavy": g.fists._heavy}, [g.num])
		"slip":
			if not still() and g.fists.slip(signf(float(e.get("side", 1.0)))):
				tell({"k": "slip", "n": g.num, "side": g.fists._side}, [g.num])
		"look":
			var a: Variant = e.get("a", 0.0)
			g.aside = clampf(a, -PI, PI) if a is float and is_finite(a) else 0.0
		"lean":
			var to: Variant = e.get("to", 0)
			g.own_lean = clampi(to, -1, 1) if to is int else 0
		"guard":
			g.fists.guard = bool(e.get("on", false))
		"aim":
			if g.fists.gun:
				g.fists.gun.aiming = bool(e.get("on", false))
		"toss":
			var way: Variant = e.get("way")
			var what := str(e.get("what", ""))
			if way is Vector3 and way.is_finite() and way.length() > 0.5 and KvSupplies.throws(what) and not still() and tick >= g.busy_until:
				g.busy_until = tick + 24
				toss(g.id, what, way.normalized())
		"load":
			if g.fists.gun and not still():
				g.fists.gun.reload()
		"fire":
			var at: Variant = e.get("at")
			if g.fists.gun and at is Vector3 and at.is_finite() and not still() and g.fists._now.is_empty() and tick >= g.busy_until:
				g.points_at = at
				g.shown = clampi(int(e.get("t", tick)), tick - BACK_T, tick)
				g.fists.gun.owe()


## A voice goes on to who may hear it, unopened. Too large, too many: it is dropped. Who is out talks only to their own.
func pass_voice(g: KvGuest, data: PackedByteArray) -> void:
	if g.gone() or data.size() < 3 or data.size() > KvVoice.MOST + 2 or data[1] not in [KvVoice.TEAM, KvVoice.NEAR] or not KvVoice.counts(g.spoken, tick):
		return
	var me: KvSurvive.Person = rules.people[g.id]
	var how := data[1] if near_voice else KvVoice.TEAM
	var to := {}
	for o: KvGuest in guests():
		if o == g or o.gone() or o.peer == 0 or not o.plays() or NetService.holds_back(o.peer):
			continue                             # peer 0 is "to everybody"; and who still builds hears nothing, so nothing is kept as heard
		var as_ := KvVoice.passes(how, rules.people[o.id].team == me.team, o.at().distance_to(g.at()), o.ears, me.state == "up")
		if as_ != KvVoice.OFF and (tongues == null or tongues.hears(o.ticket, g.ticket)):
			var b := PackedByteArray([KvVoice.KIND, as_, g.num])
			b.append_array(data.slice(2))
			voices += 1
			_voice_to(o.peer, b)
			if o.ticket != "":
				to[o.ticket] = true
	if tongues:
		tongues.passed(g.ticket, data.slice(2), to)


## "I don't want to hear them any more", or "somebody should listen to that".
func _about_voice(g: KvGuest, e: Dictionary) -> void:
	var n: Variant = e.get("n")
	var of: KvGuest = _by_num.get(int(n)) as KvGuest if n is int or n is float and is_finite(n) else null
	if tongues == null or of == null or of == g or g.asked_silence >= KvGuest.ASKS_MOST:
		return
	g.asked_silence += 1
	if e.do == "hush":
		tongues.hush(g.ticket, of.ticket, e.get("on", true) == true, NetService.match_token())
	elif not g.reported.has(of.num) and tongues.report(g.ticket, of.ticket, NetService.match_token()):
		g.reported[of.num] = true
	_tell_silent(g)


## The phone shows who is silent, so that it can be taken back. Said again now and then: such a packet may be lost.
func _tell_silent(g: KvGuest) -> void:
	var b := PackedByteArray([KvVoice.KIND, KvVoice.SILENT])
	for o: KvGuest in guests():
		if o != g and not tongues.hears(g.ticket, o.ticket):
			b.append(o.num)
	if b.size() > 2 and g.peer != 0:
		_voice_to(g.peer, b)


func _voice_to(peer: int, b: PackedByteArray) -> void:
	if deliver == NetService.send_packet:
		NetService.send_voice(peer, b)
	else:                                    # a test listens
		deliver.call(peer, b)


func _name(n: Variant) -> String:
	return _by_num[int(n)].id if (n is int or n is float) and _by_num.has(int(n)) else ""


func _crate(id: String) -> Dictionary:
	for c: Dictionary in crates.all:
		if c.id == id:
			return c
	return {}


func _reach(g: KvGuest, to: Vector3) -> bool:
	return Vector2(g.at().x - to.x, g.at().z - to.z).length() < NEAR_M and absf(g.at().y - to.y) < 2.6


func _takes(g: KvGuest, id: String) -> void:
	if tick < g.busy_until:
		return
	var part := id.get_slice("/", 0)
	match part:
		"hall":
			if room and room.visit and room.visit.guns.has(id.trim_prefix("hall/")) and _reach(g, room.visit.spot(id.trim_prefix("hall/"))):
				room.visit.take(g.id, id)
				g.busy_until = tick + 10
		"coat":
			for d: Dictionary in clothes.hang:
				if d.id == id and d.free and _reach(g, d.at):
					g.wear = clothes.take(d, g.id)
					g.busy_until = tick + 18
					wears.emit(g.id)
		"arm":
			for d: Dictionary in arms.lies.duplicate():
				if d.id == id and d.free and _reach(g, d.at):
					pick_up(d, g.id)
					g.busy_until = tick + 10
		"crate":
			var c := _crate(id)
			if g.prying == id and tick - g.pry_from >= int(KvCrates.takes(c) * 0.8 * Engine.physics_ticks_per_second) and _reach(g, c.at):
				crates.open(c, g.id)
			g.prying = ""
		"lift":                                # held to the end over there. Here it ends when the server's own clock says so
			g.lift_sure = g.prying.begins_with("lift/")
		"wrap":
			var c := _crate(id.trim_prefix("wrap/"))
			if not c.is_empty() and _reach(g, c.at) and crates.bandage(c):
				rules.heal(g.id, KvCrates.HEALS)
				g.busy_until = tick + 18
				tell({"k": "wrap", "id": c.id})
		"trunk":
			var c := trunks.of(id)
			if not c.is_empty() and not c.open and _reach(g, c.at):
				trunks.open(c, g.id)
				g.busy_until = tick + 8
		"roll":
			var c := trunks.of(id.trim_prefix("roll/"))
			if not c.is_empty() and _reach(g, c.at) and trunks.bandage(c):
				rules.heal(g.id, KvCrates.HEALS)
				g.busy_until = tick + 18
				tell({"k": "roll", "id": c.id})
		"pick":
			var its := id.trim_prefix("pick/").get_base_dir()
			var c := trunks.of(its) if its.begins_with("trunk/") else _crate(its)
			var what := id.get_file()
			if not c.is_empty() and c.open and KvSupplies.KINDS.has(what) and _reach(g, c.at) and keep(c, what, g.id):
				g.busy_until = tick + 8
				tell({"k": "picked", "id": c.id, "what": what})
		"slot":
			if not still() and g.fists._now.is_empty():
				select(g.id, clampi(int(id.get_slice("/", 1)), 0, 1))
				g.busy_until = tick + 12
		"lay":
			if id.get_slice("/", 1) in ["0", "1", "coat"]:
				lay(g.id, id.get_slice("/", 1))
				g.busy_until = tick + 10
		"mend":
			var what := id.get_slice("/", 2)
			if id == "mend/on":
				g.mend_from = tick
			elif helps(g.id, what) and tick - g.mend_from >= int(float(KvSupplies.KINDS[what].takes) * 0.8 * Engine.physics_ticks_per_second):
				g.mend_from = tick
				mend(g.id, what)
		"strip":
			var from: String = _name(int(id.get_slice("/", 1)))
			if from == "" or from == g.id or where(from).distance_to(g.at()) > NEAR_M:
				return
			if (rules.people[from].state == "down" or others[from].hands > 0.0) and KvClothes.better(others[from].wear, g.wear):
				g.wear = take_coat(from, g.id)
				g.busy_until = tick + 18
				wears.emit(g.id)


# Helping a teammate up. The phone says when its finger goes down and when it lets go; everything else is counted here: the same
# team, within reach all the time, on one spot, unhurt, for KvSurvive.LIFT_S of this clock. A finger that was held to the end is
# enough even when the line was slow in telling of its beginning.
const KNEELS_M := 0.8                    ## m a helper may drift, or they have gone away
const SILENT_S := 1.0

func _kneels(g: KvGuest, id: String) -> void:
	var who := _name(id.trim_prefix("lift/p").to_int()) if id.trim_prefix("lift/p").is_valid_int() else ""
	if who == "" or who == g.id or not mates(g.id, who) or rules.people[who].state != "down" or not _reach(g, where(who)):
		return
	g.prying = "lift/" + who
	g._dry = 0                           # this word is news too: after a silence it overtakes the steps
	g.lift_sure = false
	g.pried_at = g.at()
	g.goal = null


func _helps_up(g: KvGuest, dt: float) -> void:
	var who := g.prying.trim_prefix("lift/")
	var p: KvSurvive.Person = rules.people.get(who)
	if p == null or p.state != "down" or rules.people[g.id].state != "up" or not _reach(g, where(who)) or g.at().distance_to(g.pried_at) > KNEELS_M or not g.lift_sure and g.silent(SILENT_S):
		g.prying = ""
		return
	rules.lift(who, dt / g.needs.job_time(), g.id)      # cold hands need longer, here as on the phone


## Where they stood on the shooter's own picture.
func _people_for(who: String) -> Array:
	var o: KvSurvivor = others[who]
	if not o.real or o.gone() or not _past.has(o.shown):
		return super(who)
	var then: Dictionary = _past[o.shown]
	return everybody().map(func(p: Array) -> Array:
		var at: Vector3 = then.get(p[0], p[1])
		return [p[0], feet_of(p[0]) + at - p[1], head_of(p[0]) + at - p[1]])


# ---------------------------------------------------------------- the tick

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	_told.clear()
	_shown_at.clear()
	for g: KvGuest in guests():
		if g.peer == 0 or not g.ready_:
			continue
		if (tick + g.num) % LOOK_EVERY == 0:
			_look_around(g)
		if tongues and (tick + g.num) % SILENT_EVERY == 0:
			_tell_silent(g)
		if (tick + g.num) % EVERY == 0:
			var list := []
			for n: int in g.knows:
				if not _told.has(n):
					_told[n] = KvSurviveWire.person(_by_num[n])
				list.append(_told[n])
			var data := KvSurviveWire.encode(tick, g.ack, rules.t, g, list)
			sent += data.size()
			deliver.call(g.peer, data)
	var then := {}
	for o: KvSurvivor in others.values():
		then[o.id] = o.at()
	_past[tick] = then
	_past.erase(tick - BACK_T - 1)
	tick += 1
	_weather(dt * speed)
	var held := room != null and room.waits()
	if room and held != _held:
		_held = held
		for o: KvSurvivor in others.values():
			if not o.real:
				o.process_mode = Node.PROCESS_MODE_DISABLED if held else Node.PROCESS_MODE_INHERIT
	if not held:
		rules.step(dt * speed)
	_leans(dt)
	_fights(dt)
	if not still():
		_elbows()
		_pale_elbows()
	_haunt(dt * speed)
	if rules.haunted() and tick % PALE_EVERY == 0:
		var pale := KvSurviveWire.pale(tick, mind)
		for g: KvGuest in guests():
			if g.peer != 0 and g.ready_:
				sent += pale.size()
				deliver.call(g.peer, pale)
	for g: KvGuest in guests():
		if g.fists.gun and not g.gone():
			_threaten(g.id, head_of(g.id), -(Basis(Vector3.UP, g.last.yaw) * Basis(Vector3.RIGHT, g.last.pitch)).z, dt)
		if g.prying.begins_with("lift/"):
			_helps_up(g, dt)
		elif g.prying != "" and (g.at().distance_to(g.pried_at) > 1.0 or rules.people[g.id].state != "up"):
			g.prying = ""
		if rules.phase == "storm" and rules.people[g.id].state == "up" and hall.inside(g.at()):
			if not rules.may_enter(g.id):
				_bot_gives_way()
			rules.enter(g.id)
	if rules.phase == "closed":
		if closed_s == 0.0:
			print("SURVIVE closed: %d in, winner %s" % [rules.taken, rules.winner])
		closed_s += dt
		if closed_s >= NEXT_S:
			closed_s = -1000.0
			finished.emit()
	_send_news()
	var us := Time.get_ticks_usec() - t0
	spent_us += us
	worst_us = maxi(worst_us, us)
	if tick % 300 == 0:
		print("SURVIVE tick %d %s %.0f s, players %d, in %d: %.2f ms mean, %.2f ms worst, %.1f kB/s out; whole tick %s" % [tick, rules.phase, rules.t, guests().size(), rules.taken, spent_us / 300000.0, worst_us / 1000.0, sent / 10000.0, clock.told()])
		spent_us = 0
		worst_us = 0
		sent = 0


func _process(_dt: float) -> void:
	pass


func _weather(dt: float) -> void:
	var goal := KvNightKind.sky(rules.level, rules.phase, SKY)
	_power_goes()
	_water = move_toward(_water, goal[5], KvFlood.RISE * dt)
	if rock and rock.since() >= 0.0:
		_water = KvRockPlan.sea(rock.since(), goal[5])
		_sea_takes(dt)
	for i in 6:
		_now[i] = lerpf(_now[i], goal[i], 1.0 - exp(-dt / (0.4 if rules.phase in ["still", "storm"] else 5.0)))
	air.rain = _now[0]
	air.wind = _now[1]
	air.temperature = _now[2]
	for o: KvSurvivor in others.values():
		o.needs.harsh = _now[4]
		o.needs.cosy = 2.2
		_in_water(o, _water)


## No picture here: only what is still.
func _wave(what: String) -> void:
	if what == "still":
		for o: KvSurvivor in others.values():
			o.fists.stop()
			if o.fists.gun:
				o.fists.gun.stop()
	if what != "bell" and what != "call":
		for o: KvSurvivor in others.values():
			if not o.real:
				o.process_mode = Node.PROCESS_MODE_DISABLED if still() else Node.PROCESS_MODE_INHERIT


# ---------------------------------------------------------------- who may know of whom

func _look_around(g: KvGuest) -> void:
	for n: int in g.knows.keys():
		if g.knows[n] < tick:
			g.knows.erase(n)
	var from := _eyes(g)
	var turn := tick / LOOK_EVERY
	for o: KvSurvivor in others.values():
		if o == g or g.knows.get(o.num, 0) - tick >= KEEPS_T - LOOK_EVERY - 2:
			continue
		var lines := -1                          # who is known already must not flicker: all of them
		if not g.knows.has(o.num):
			lines = turn + o.num
			if g.at().distance_squared_to(o.at()) > RARE_M * RARE_M:
				if lines % 2 == 1:
					continue                       # far away and out of sight: every second look
				lines /= 2
		if _may_know(g, o, from, lines):
			g.knows[o.num] = tick + KEEPS_T


## `turn`: which of the lines are drawn to somebody far away. -1: all of them.
func _may_know(g: KvGuest, o: KvSurvivor, from: PackedVector3Array, turn := -1) -> bool:
	if room and room.m.mates(g.id, o.id):    # a small lamp over everybody of your team, wherever they are
		return true
	var far_ := g.at().distance_to(o.at())
	if far_ < HEARS:
		return true
	return far_ <= SEES and _in_sight(from, _shows(o), turn if far_ > ALL_LINES_M else -1)


## Is there a line from one of these points to one of those? Near people get every line at every look. Far away the line
## from eye to eye is drawn each time and the others take turns: whoever shows only a knee at 40 m is seen half a second later.
func _in_sight(from: PackedVector3Array, to: PackedVector3Array, turn: int) -> bool:
	var space := get_world_3d().direct_space_state
	var k := 0
	for a in from:
		for b in to:
			if k == 0 or turn < 0 or (k + turn) % TURNS == 0:
				_line.from = a
				_line.to = b
				if space.intersect_ray(_line).is_empty():
					return true
			k += 1
	return false


## What of them can be seen, once for everybody who looks in this tick.
func _shows(o: KvSurvivor) -> PackedVector3Array:
	if not _shown_at.has(o.num):
		var at := o.at()
		var to := PackedVector3Array([at + Vector3.UP * o.body.eye_height(), at + Vector3.UP * 0.4])
		if o.body.horizontal_speed() > 0.5:
			to.append(to[0] + o.body.velocity * LEAD)
		_shown_at[o.num] = to
	return _shown_at[o.num]


func _eyes(g: KvGuest) -> PackedVector3Array:
	var eye := g.at() + Vector3.UP * g.body.eye_height()
	var out := PackedVector3Array([eye])
	var space := get_world_3d().direct_space_state
	var ends := [eye + Basis(Vector3.UP, g.last.yaw) * Vector3(0.5, 0.35, 2.4)]
	if g.body.horizontal_speed() > 0.5:
		ends.append(eye + g.body.velocity * LEAD)
	for to: Vector3 in ends:
		_line.from = eye
		_line.to = to
		var r := space.intersect_ray(_line)
		out.append(to if r.is_empty() else (r.position as Vector3).lerp(eye, 0.1))
	return out


# ---------------------------------------------------------------- only who is near somebody

var _close: Array = []
var _only_close := false


func everybody() -> Array:
	return _close if _only_close else super()


## 50 people are 1,225 pairs, and nearly all of them are far apart: only who has somebody within reach is asked about.
func _elbows() -> void:
	var all := super.everybody()
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1].x < b[1].x)
	var near := {}
	for i in all.size():
		var at: Vector3 = all[i][1]
		for j in range(i + 1, all.size()):
			var to: Vector3 = all[j][1]
			if to.x - at.x > ELBOW_M:
				break
			if absf(to.z - at.z) <= ELBOW_M and absf(to.y - at.y) <= 1.0:
				near[i] = true
				near[j] = true
	_close = near.keys().map(func(i: int) -> Array: return all[i])
	if _close.is_empty():
		return
	_only_close = true
	super()
	_only_close = false
