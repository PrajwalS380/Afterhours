class_name KvMatchNight
extends Node
## Puts a room's match (KvMatch) into the lane (KvSurviveNight): the room's rules, teams, coming back, what everybody carries,
## and the way back into the room. A night without a room never has one of these.

const WEARS := {"team0": "oilskin", "team1": "wool"}      ## yellow against black: seen from far away
const COATS := ["oilskin", "wool", "ferry", "cotton", "padded", "cape", "poncho"]
const END_S := 3.5                       ## s from the last takedown to the table
const HOLD_S := 20.0                     ## s a slow phone may take
const LEVEL := 4                         ## a fight without levels plays in the lane alone

var m: KvMatch
var night: KvSurviveNight
var lives := {}                          ## who → how many times they came back
var tally := KvTally.new()
var visit: KvVisit                       ## the Armoury, when that is where the room goes
var out_first: Array = []                ## survival: who went out, the first one first
var _comes := {}                         ## who → s until they're back
var _end_s := -1.0
var _left := false
var serves := false                      ## on the server: nobody looks, and what happens is told to the phones
var follows := false                     ## on a phone: the server counts, this one only shows it
var _held_s := 0.0


static func of(night_: KvSurviveNight, d: Dictionary) -> KvMatchNight:
	var n := KvMatchNight.new()
	n.name = "Match"
	n.night = night_
	n.m = KvMatch.of(d, night_.seed_)
	n.tally.match_ = n.m
	return n


## Before anything stands: what the place and the rules are made from.
func before() -> void:
	KvSurviveNight.level = LEVEL if m.fights() else m.level
	var sky := str(m.rule("weather"))
	KvNightKind.tonight = KvMatch.WEATHER.get(sky, ["rain"] if m.fights() else [])
	KvArms.only = [] if str(m.rule("guns")) == "all" else m.guns() if not m.guns().is_empty() else ["-"]
	var skill := str(m.rule("bots_skill"))
	KvSurvivor.as_level = int(KvMatch.BOTS[skill]) if m.fights() or skill != "normal" else 0
	var r := night.rules
	r.stretch = 1.0 if m.fights() else float(m.rule("length"))
	r.hard = float(m.rule("damage"))
	r.friendly = bool(m.rule("friendly_fire")) and not m.visits()
	r.endless = m.fights()


func _exit_tree() -> void:
	KvNightKind.tonight = []
	KvArms.only = []
	KvSurvivor.as_level = 0
	if tally.get_parent() == null:
		tally.free()


func many() -> int:
	return m.people(int(KvSurvive.of_level(m.level).people))


## Everybody who is here: rules and seats.
func add(who: String, i: int, bot: bool) -> void:
	var team := m.seat(who, i)
	night.rules.add(who, team, bot)


## Until every player's phone has built the place, but not for ever. Nobody can be hurt meanwhile: the clock stands still.
func waits() -> bool:
	return serves and _held_s < HOLD_S and night.others.values().any(func(o: KvSurvivor) -> bool: return int(o.id.trim_prefix("p")) < m.seats.size() and not (o is KvGuest and (o as KvGuest)._heard))


## After the world stands.
func dress() -> void:
	m.ended.connect(func(_t: String) -> void: _end_s = 0.0)
	m.round_over.connect(func(_t: String) -> void: _all_come())
	if m.visits():
		visit = KvVisit.of(night, not serves)
		add_child(visit)
	if not serves:
		_shows()
	if not follows:
		_lays_out()
	elif m.fights():
		night.crates.process_mode = Node.PROCESS_MODE_DISABLED


## What you see of a room's match.
func _shows() -> void:
	var w := night.walker
	var view := str(m.rule("view"))
	if view != "free":
		w.eye.first_person = view == "fpp"
		w.view_locked = true
	w.screen.no_cross = not bool(m.rule("crosshair")) or m.hard()
	w.screen.no_names = m.hard()
	night.layer.add_child(tally)
	tally.night = night
	tally.goes.connect(leave)


## What lies about, who gets what, and who is counted.
func _lays_out() -> void:
	m.rung.connect(func(who: String, _to: int) -> void:
		if night.rules.people[who].state == "up":
			_give(who)
			if not serves:
				tally.rose(who))
	night.struck.connect(func(who: String, by: String, how: Dictionary) -> void:
		if night.rules.people.has(who):
			m.hurt(who, by, float(how.hurt) * night.rules.hard))
	if m.fights():
		night.crates.process_mode = Node.PROCESS_MODE_DISABLED
		night.arms._set = true
		night.clothes.people = 0
		return
	night.crates.more = float(m.rule("crates"))
	if night.crates.more == 0.0:
		night.crates.process_mode = Node.PROCESS_MODE_DISABLED
	var n := many()
	var of_level: int = int(KvSurvive.of_level(m.level).people)
	if n != of_level:                        # as many places for each person as on that level
		night.rules.places = maxi(roundi(float(night.rules.places) * n / of_level), 1)


## Everybody is there: into the fight without waking first, or with what the host put into the bags.
func begin() -> void:
	if follows:
		return
	if m.fights():
		for who: String in m.all:
			lives[who] = 0
			_stand(who)
		night.rules.t = 0.01
		return
	var start := str(m.rule("start"))
	if start == "empty":
		return
	var i := 0
	for who: String in m.all:
		_wears(who, COATS[i % COATS.size()])
		if start == "armed":
			lives[who] = i
			_give(who)
		i += 1


func _physics_process(dt: float) -> void:
	if night == null or night._awake < 0.0 and not serves:
		return
	if serves:
		if waits():
			_held_s += dt
			return
		_held_s = HOLD_S
		_tells(dt)
	if _end_s >= 0.0:
		_end_s += dt
		if serves:
			if _end_s > KvSurviveHost.NEXT_S:
				_end_s = -1000.0
				(night as KvSurviveHost).finished.emit()
			return
		if _end_s > END_S and not tally.shows_table():
			finish()
		return
	if follows:                              # only the clock, and how long until you're back
		if m.fights() and not m.over:
			m.t += dt * night.speed
			m.round_t += dt * night.speed
		for who: String in _comes:
			_comes[who] = maxf(_comes[who] - dt * night.speed, 0.05)
		return
	m.step(dt * night.speed)
	if night.walker.fallen and night.rules.people.me.state == "up":      # somebody has helped you up
		night.walker.fallen = false
	for who: String in _comes.keys():
		_comes[who] -= dt * night.speed
		if _comes[who] <= 0.0:
			_comes.erase(who)
			_stand(who)


## s until this one is back, 0: isn't gone.
func back_in(who: String) -> float:
	return float(_comes.get(who, 0.0))


## Somebody is out. True: they come back, the night needn't do anything about it.
func fell(who: String) -> bool:
	var p: KvSurvive.Person = night.rules.people[who]
	if not follows:
		m.felled(who, p.by, p.with)
		_score_in = 0.0
	if not m.fights():
		out_first.append(who)
		return false
	if not m.over and m.mode != "kv_duel":      # in a duel all stand up together, when the round is over
		_comes[who] = KvMatch.BACK_S
	night.fists_of(who).stop()
	if who == "me":
		night.walker.fallen = true
		night.walker.screen.let_go()
	return true


## A round of a duel is over: a breath, then everybody stands at their end with the same guns.
func _all_come() -> void:
	for w: String in m.all:
		_comes[w] = KvMatch.BACK_S


## Up again, somewhere they aren't seen, with another lot on the strap.
func _stand(who: String) -> void:
	lives[who] = int(lives.get(who, -1)) + 1
	var at := place_for(who)
	var mid := 50.0
	var yaw := -PI / 2.0 if at.x < mid else PI / 2.0      # towards the middle of the lane
	if visit:
		yaw = 0.0
	night.rules.back(who, KvMatch.SAFE_S)
	if serves:
		(night as KvSurviveHost).stands(who, at, yaw)
	elif who == "me":
		night.walker.fallen = false
		night.walker.look.lie = 0.0
		night.walker.place(at, yaw)
		night.walker.needs.warmth = 100.0
		night.walker.needs.wet = 0.0
	else:
		night.others[who].stand_again(at, yaw)
	_wears(who, str(WEARS.get(m.teams[who], "")) if m.two_sides() else COATS[m.all.keys().find(who) % COATS.size()])
	_give(who)


func _wears(who: String, coat: String) -> void:
	(night.walker.look if who == "me" else night.others[who].look).set_when = "never" if m.two_sides() else "coat"      # there a coat says whose side
	if who == "me":
		night._wear(coat)
	else:
		night.others[who].wear = coat
		night.others[who].look.wear(KvWardrobe.laden(coat))


## A player sits down where the computer sat: as everybody begins.
func came(who: String) -> void:
	if m.sits_out(who):                      # out in this round of a duel: they stand up with everybody
		return
	if m.fights():
		lives[who] = maxi(int(lives.get(who, 0)) - 1, -1)
		_comes.erase(who)
		_stand(who)
		return
	var start := str(m.rule("start"))
	if start != "empty":
		_wears(who, COATS[_num(who) % COATS.size()])
		if start == "armed":
			_give(who)


## What this life has on the strap: the first one is in the hand.
func _give(who: String) -> void:
	var f := night.fists_of(who)
	var kit := m.kit(who, maxi(int(lives.get(who, 1)) - 1, 0))
	f.stop()
	f.hold("")
	f.sling(0, {})
	f.sling(1, {})
	f.place = 0
	if kit.size() > 1:
		f.sling(1, _full(kit[1]))
	var one := _full(kit[0])
	night._take_in_hand(who, one.kind, int(one.rounds), int(one.spare), 0)
	if m.two_sides() or m.visits():
		f.pockets = {"wrap": 1, "boom": 1}
	night.holds.emit(who)


static func _full(kind: String) -> Dictionary:
	var gun := KvGuns.is_gun(kind)
	return {"kind": kind, "rounds": KvGun.holds_of(kind, 0) if gun else 0, "spare": mini(int(KvGuns.KINDS[kind].spare) * 3, KvSurviveNight.MOST_SPARE) if gun else 0, "x": 0, "left": int(KvArms.KINDS[kind].holds), "single": false}


## Where to stand up: far from everybody who would shoot, on the own side while that's safe.
func place_for(who: String) -> Vector3:
	if visit:
		return KvVisit.start(m.all.keys().find(who))
	var best := Vector3.ZERO
	var most := -INF
	var side := -1.0 if m.teams[who] == "team0" else 1.0 if m.teams[who] == "team1" else 0.0
	var i := 0
	for w: Vector2 in KvGround.LANE_WAKES:
		var at := KvShelters.world(w, night.lane.plan) + Vector3(0, 0.05, 0)
		var near := 40.0
		for o: Array in night.everybody():
			if o[0] == who:
				continue
			var gap: float = o[1].distance_to(at)
			if m.mates(who, o[0]):
				near = minf(near, 6.0 + gap * 6.0) if gap < 3.0 else near      # not into each other
			else:
				near = minf(near, gap)
		var good := near + (12.0 if side != 0.0 and signf(at.x - 50.0) == side else 0.0) + fposmod(hash([who, lives.get(who, 0), i]) * 0.001, 6.0)
		if good > most:
			most = good
			best = at
		i += 1
	return best


# ---------------------------------------------------------------- over the net

const SCORE_S := 5.0                     ## s: also when nothing happened, so a lost line knows again
var _score_in := SCORE_S

## The server: how it stands, right after somebody fell and now and then.
func _tells(dt: float) -> void:
	_score_in -= dt
	if _score_in <= 0.0:
		_score_in = SCORE_S
		(night as KvSurviveHost).tell(score())


static func _num(who: String) -> int:
	return int(who.trim_prefix("p"))


func score() -> Dictionary:
	var each := []
	for w: String in m.all:
		each.append([_num(w), int(m.all[w].downs), int(m.all[w].falls), roundi(m.all[w].hurt), int(m.rungs.get(w, 0)), int(m.halves.get(w, 0))])
	return {"k": "score", "t": m.t, "each": each, "points": m.points.duplicate(), "over": m.over, "winner": m.winner, "rounds": m.rounds, "rt": m.round_t}


## All a phone needs to know of this match.
func told_all() -> Dictionary:
	var who := []
	for w: String in m.all:
		who.append([_num(w), m.teams[w], str(m.names.get(w, ""))])
	return {"mode": m.mode, "level": m.level, "team_size": m.team_size, "rules": m.rules, "who": who, "places": night.rules.places, "score": score()}


## The phone's end of it, from told_all().
static func following(night_: KvSurviveNight, d: Dictionary) -> KvMatchNight:
	var n := KvMatchNight.of(night_, d)
	n.follows = true
	return n


## The ids here: "me" and the numbers of the others. A team that is a person (the ladder) is called as they are.
func hear_all(d: Dictionary, id_of: Callable) -> void:
	for e: Array in d.who:
		var id: String = id_of.call(int(e[0]))
		var team := _here(str(e[1]), id_of)
		m.teams[id] = team
		m.names[id] = "" if id == "me" else str(e[2])
		m.points[team] = 0
		m.all[id] = {"downs": 0, "falls": 0, "hurt": 0.0}
		if m.mode == "kv_ladder":
			m.rungs[id] = 0
		if night.rules.people.has(id):
			night.rules.people[id].team = team
	night.rules.places = int(d.places)


static func _here(team: String, id_of: Callable) -> String:
	return str(id_of.call(int(team.trim_prefix("p")))) if team.begins_with("p") else team


func hear(s: Dictionary, id_of: Callable) -> void:
	if absf(m.t - float(s.t)) > 0.5:
		m.t = float(s.t)
	for e: Array in s.each:
		var id: String = id_of.call(int(e[0]))
		if not m.all.has(id):
			continue
		m.all[id] = {"downs": int(e[1]), "falls": int(e[2]), "hurt": float(e[3])}
		if m.mode == "kv_ladder":
			if int(e[4]) > int(m.rungs.get(id, 0)):
				tally.rose(id)
			m.rungs[id] = int(e[4])
			m.halves[id] = int(e[5])
	m.round_t = float(s.get("rt", 0.0))
	if int(s.get("rounds", 0)) != m.rounds:
		m.rounds = int(s.rounds)
		if not bool(s.over):
			_all_come()
	for k: String in s.points:
		m.points[_here(k, id_of)] = int(s.points[k])
	if bool(s.over) and not m.over:
		m._end(_here(str(s.winner), id_of))


## Up again, where the server says.
func stood(who: String, at: Vector3, yaw: float) -> void:
	_comes.erase(who)
	night.rules.back(who, KvMatch.SAFE_S)
	if who == "me":
		night.walker.fallen = false
		night.walker.look.lie = 0.0
		night.walker.place(at, yaw)
		night.link._past.clear()
		night.walker.needs.warmth = 100.0
		night.walker.needs.wet = 0.0
	elif night.others.has(who):
		(night.others[who] as KvPeer).stands_elsewhere()


# ---------------------------------------------------------------- the end

## The table, and what the room keeps of it.
func finish() -> void:
	var order: Array = []
	if not m.fights():
		order = m.all.keys().filter(func(w: String) -> bool: return w not in out_first)
		order.sort_custom(func(a: String, b: String) -> bool: return night.rules.people[a].in_at < night.rules.people[b].in_at)
		var gone := out_first.duplicate()
		gone.reverse()
		order += gone
	var rows := m.table(order)
	for r: Dictionary in rows:
		if r.name == "" or r.who == "me":
			r.name = night.name_of(r.who)
		r.face = str(night._look_of(r.who).who)
		if not m.fights():
			r.won = night.rules.people[r.who].state == "in"
	KvMatch.last = {"mode": m.mode, "rows": rows, "winner": m.winner, "points": m.points.duplicate()}
	night.walker.screen.let_go()
	night.walker.screen.enabled = false
	tally.table(rows)


## Back into the room.
func leave() -> void:
	if _left:
		return
	_left = true
	if follows:
		KvMatch.go_home()
	KvHomeFace.opens = "room"
	night.get_tree().paused = false
	night.get_tree().change_scene_to_file.call_deferred(KvFireside.SCENE)
