class_name KvMatchNight
extends Node
## Puts a room's match (KvMatch) into the lane (KvSurviveNight): the room's rules, teams, coming back, what everybody carries,
## and the way back into the room. A night without a room never has one of these.

const WEARS := {"team0": "oilskin", "team1": "wool"}      ## yellow against black: seen from far away
const COATS := ["oilskin", "wool", "ferry", "cotton", "padded", "cape", "poncho"]
const END_S := 3.5                       ## s from the last takedown to the table
const LEVEL := 4                         ## a fight without levels plays in the lane alone

var m: KvMatch
var night: KvSurviveNight
var lives := {}                          ## who → how many times they came back
var tally := KvTally.new()
var out_first: Array = []                ## survival: who went out, the first one first
var _comes := {}                         ## who → s until they're back
var _end_s := -1.0
var _left := false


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
	r.friendly = bool(m.rule("friendly_fire"))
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


## After the world stands.
func dress() -> void:
	var w := night.walker
	var view := str(m.rule("view"))
	if view != "free":
		w.eye.first_person = view == "fpp"
		w.view_locked = true
	w.screen.no_cross = not bool(m.rule("crosshair"))
	night.layer.add_child(tally)
	tally.night = night
	tally.goes.connect(leave)
	m.ended.connect(func(_t: String) -> void: _end_s = 0.0)
	m.rung.connect(func(who: String, _to: int) -> void:
		if night.rules.people[who].state == "up":
			_give(who)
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
	if night == null or night._awake < 0.0:
		return
	if _end_s >= 0.0:
		_end_s += dt
		if _end_s > END_S and not tally.shows_table():
			finish()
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
	m.felled(who, p.by, p.with)
	if not m.fights():
		out_first.append(who)
		return false
	if not m.over:
		_comes[who] = KvMatch.BACK_S
	night.fists_of(who).stop()
	if who == "me":
		night.walker.fallen = true
		night.walker.screen.let_go()
	return true


## Up again, somewhere they aren't seen, with another lot on the strap.
func _stand(who: String) -> void:
	lives[who] = int(lives.get(who, -1)) + 1
	var at := place_for(who)
	var mid := 50.0
	var yaw := -PI / 2.0 if at.x < mid else PI / 2.0      # towards the middle of the lane
	night.rules.back(who, KvMatch.SAFE_S)
	if who == "me":
		night.walker.fallen = false
		night.walker.look.lie = 0.0
		night.walker.place(at, yaw)
		night.walker.needs.warmth = 100.0
		night.walker.needs.wet = 0.0
	else:
		night.others[who].stand_again(at, yaw)
	_wears(who, str(WEARS.get(m.teams[who], "")) if m.mode == "kv_deathmatch" else COATS[m.all.keys().find(who) % COATS.size()])
	_give(who)


func _wears(who: String, coat: String) -> void:
	if who == "me":
		night._wear(coat)
	else:
		night.others[who].wear = coat
		night.others[who].look.wear([coat])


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
	if m.mode == "kv_deathmatch":
		f.pockets = {"wrap": 1, "boom": 1}
	night.holds.emit(who)


static func _full(kind: String) -> Dictionary:
	var gun := KvGuns.is_gun(kind)
	return {"kind": kind, "rounds": KvGun.holds_of(kind, 0) if gun else 0, "spare": mini(int(KvGuns.KINDS[kind].spare) * 3, KvSurviveNight.MOST_SPARE) if gun else 0, "x": 0, "left": int(KvArms.KINDS[kind].holds), "single": false}


## Where to stand up: far from everybody who would shoot, on the own side while that's safe.
func place_for(who: String) -> Vector3:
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
	KvHomeFace.opens = "room"
	night.get_tree().paused = false
	night.get_tree().change_scene_to_file.call_deferred(KvFireside.SCENE)
