extends Node3D
## Three phones in one real shared night, and the line of the first goes bad at the worst moment (AD-6): in a doorway, on a
## ladder, at a crate, loading, firing, being helped up, entering the last shelter. Afterwards phone and server have to agree, and
## nothing may be lost or done twice. Started by bad_line.sh; prints one line "BAD …" for each try.
## With --clothes 120 nothing goes bad: for so many seconds it only looks at what everybody wears.
## -- --port … --orders <port of bad_line.py> --moments door,crate --ways late,lost,halt --holes 0.3,0.8,2

const Cmdline := preload("res://game/core/cmdline.gd")
const DT := 1.0 / 30.0
const SETTLE := 4.0                      ## s after the hole until both are asked

var night: KvSurviveNight
var _a := {}
var _move := Vector2.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _buttons := 0
var _n := 0
var _said := {}
var _way := ""
var _hole := 0.0
var _hole_at := -1                       ## tick of this phone
var _tick := 0
var _walks := false                      ## the friend goes up and down, so that one sees others stand still
var _seen := {}                          ## how the friend looked on the picture of the first
var _was := {}
var _jump := 0.0
var _fell_out := 0
var _hits := 0
var _bad: Array = []
var _order := PacketPeerUDP.new()


func _ready() -> void:
	_a = Cmdline.current()
	KvMatch.together = true
	_order.set_dest_address("127.0.0.1", int(_a.get("orders", 1)))
	NetService.match_ticket = str(_a.name)
	NetService.event_received.connect(_event)
	EventBus.net_status_changed.connect(func(st: int, _w: String) -> void: _fell_out += 1 if st == NetService.Status.FAILED else 0)
	NetService.connect_to_server("127.0.0.1", int(_a.port), str(_a.token), NetService.cert_from_args(_a))
	KvSurviveNight.online = true
	_night()
	while night.link == null or not night.link.on or night._awake < KvSurviveNight.LYING_S:
		await get_tree().physics_frame
	print("PHONE %s is %d" % [_a.name, night.link.num])
	if night.link.num == 0:
		await _all()
		get_tree().quit()


func _night() -> void:
	night = KvSurviveNight.new()
	add_child(night)
	var mine := night
	night.afresh.connect(func() -> void:
		if mine == night:
			mine.queue_free()
			_night.call_deferred(), CONNECT_ONE_SHOT)
	night.link.began.connect(func(_e: Dictionary) -> void: night.walker.drive = _thumbs)


func _event(_p: int, e: Dictionary) -> void:
	match str(e.get("type", "")):
		"bad": _said[int(e.n)] = e.r
		"bad_do":
			match str(e.what):
				"walk": _walks = true
				"stay": _walks = false
				"lift": _lift(str(e.whom))
		"sv":
			for x: Dictionary in e.l:
				if x.k == "hit" and night.link and int(x.by) == night.link.num:
					_hits += 1


## As a finger does it that stays on the sign for its time, or for `share` of it.
func _lift(whom: String, share := 1.0, bad_after := -1.0) -> void:
	_walks = false
	if bad_after == 0.0:
		_now_bad()
		await _for(0.07)                     # else the wish may slip through before the line is bad
	night.link.pry("lift/" + whom)           # the finger goes down: the server counts from here (LB-4)
	var left: float = KvSurvive.LIFT_S * night.walker.needs.job_time() * share
	if bad_after > 0.0:
		await _for(bad_after)
		left -= bad_after
		_now_bad()
	await _for(left)
	if share < 1.0:
		night.link.pry("")
		return
	var o: KvSurvivor = night.others[whom]
	var offered := night._options().any(func(q: Dictionary) -> bool: return q.id == "lift/" + whom)
	print("LIFT %s, offered %s, is %s on this phone, %.2f m away" % [whom, offered, night.rules.people[whom].state, o.at().distance_to(night.walker.body.global_position)])
	night._done({"id": "lift/" + whom, "at": o.at()})
	night.link.pry("")


func _for(s: float) -> void:
	for i in roundi(s / DT):
		await get_tree().physics_frame


func _thumbs(c: InputCommand) -> void:
	_tick += 1
	var up: bool = night.rules.people.me.state == "up"      # the walker lets nobody walk who lies there
	c.buttons = _buttons if up else 0
	c.move = _move if up else Vector2.ZERO
	c.yaw = _yaw
	c.pitch = _pitch
	if night.link.num != 0:
		if _walks:
			c.yaw = PI * 0.5 * (1.0 if int(_tick / 75.0) % 2 == 0 else -1.0)
			c.move = Vector2(0, 1)
		return
	night.walker.eye.yaw = _yaw
	night.walker.eye.pitch = _pitch
	var at := night.walker.body.global_position
	if _was.has("at"):
		if (at - _was.at).length() > 0.5:
			print("FAR %.1f s after the line went: from %.2v to %.2v, the friend at %.2v" % [(_tick - _hole_at) * DT if _hole_at >= 0 else -1.0, _was.at, at, night.others.p2.at()])
		_jump = maxf(_jump, (at - _was.at).length() - 0.26)      # more than a sprint makes in a tick
	_was.at = at
	var o: KvPeer = night.others.get("p2") as KvPeer
	if o:
		var q := o.at()
		if _was.has("friend"):
			var d: float = (q - _was.friend).length()
			_seen.still = float(_seen.get("still", 0.0)) + DT if d < 0.008 else 0.0
			_seen.longest = maxf(float(_seen.get("longest", 0.0)), _seen.still)
			_seen.leap = maxf(float(_seen.get("leap", 0.0)), d)
			if d > 0.3:                      # a sprint makes 0.26 m in a tick
				_seen.leaps = int(_seen.get("leaps", 0)) + 1
		_was.friend = q


# ---------------------------------------------------------------- orders and the truth

func _ask(l: Array) -> Dictionary:
	_n += 1
	var n := _n
	NetService.send_event_to_server({"type": "bad", "n": n, "l": l})
	for i in 600:
		if _said.has(n):
			break
		await get_tree().physics_frame
	return _said.get(n, {})


func _now_bad() -> void:
	_hole_at = _tick
	if _way != "none":
		_order.put_packet(("%s %.2f" % [_way, _hole]).to_utf8_buffer())


func _all() -> void:
	if _a.has("clothes"):                    # an ordinary night, and now and then: does everybody look as they are?
		for i in 4:
			await _for(float(_a.clothes) / 4.0)
			await _clothes("so far")
		return
	var names: Dictionary = {"door": _door, "window": _window, "ladder": _ladder, "crate": _crate, "crate_end": _crate_end, "load": _load, "fire": _fire, "helped": _helped, "helped_foe": _helped_foe, "helped_bot": _helped_bot, "helper": _helper, "helper_end": _helper_end, "helper_off": _helper_off, "last": _last}
	await _ask([{"do": "speed", "v": 0.0}, {"do": "places", "v": 3}])
	await _clothes("at the start")
	for what: String in str(_a.get("moments", "door,window,ladder,crate,crate_end,load,fire,helped,helper,helper_end,helper_off")).split(","):
		if not _a.has("only-bad"):
			await _try(what, names[what], "none", 0.0)
		for way: String in str(_a.get("ways", "late,lost,halt")).split(",", false):
			for hole: String in str(_a.get("holes", "0.3,0.8,2")).split(",", false):
				await _try(what, names[what], way, float(hole))
	print("BAD END %d tries, %d with something wrong" % [_bad.size(), _bad.count(true)])


## Does everybody look as they really are?
func _clothes(when: String) -> void:
	var t: Dictionary = await _ask([])
	var not_so := []
	for n: int in t.wears:
		var id := night.link.id_of(n)
		var here: String = night.wear if id == "me" else night.others[id].wear
		if here != t.wears[n]:
			not_so.append("%s wears %s, the phone shows %s" % [id, t.wears[n] if t.wears[n] != "" else "nothing", here if here != "" else "nothing"])
	print("BAD clothes %s, %.0f s into the night: %d of %d wrong. %s" % [when, night.rules.t, not_so.size(), t.wears.size(), "; ".join(not_so.slice(0, 6))])
	await _ask([{"do": "dressed"}])
	await _for(0.5)


func _try(what: String, deed: Callable, way: String, hole: float) -> void:
	_way = way
	_hole = hole
	_move = Vector2.ZERO
	_buttons = 0
	_hole_at = -1
	await _ask([{"do": "stand", "who": "p2", "at": _spot(44.0, 0.0), "yaw": PI * 0.5}, {"do": "tell", "who": "p2", "what": "walk"}, {"do": "stand", "who": "p1", "at": _spot(52.0, 0.6), "yaw": PI * 0.5}])
	var wrong: Array = []
	if what.begins_with("help"):             # helping is counted on the night's own clock, which stands for everything else
		await _ask([{"do": "clock", "v": 0.05}, {"do": "speed", "v": 1.0}])
	var goal: Dictionary = await deed.call(wrong)
	while _hole_at >= 0 and (_tick - _hole_at) * DT < _hole + SETTLE:
		await get_tree().physics_frame
	var t: Dictionary = await _ask([{"do": "speed", "v": 0.0}])
	if t.is_empty():
		wrong.append("no answer from the server")
	else:
		_agree(t, goal, wrong)
	_bad.append(not wrong.is_empty())
	print("BAD %-9s %-4s %.1f s | pulled %.2f m at most, %d times, %.2f m in all, one tick %.2f m | friend stood still %.1f s, leapt %d times, %.2f m at most | line fell %d | %s" % [what, way, hole, night.link.worst, night.link.corrections, night.link.corrected, _jump, _seen.get("longest", 0.0), _seen.get("leaps", 0), _seen.get("leap", 0.0), _fell_out, "ok" if wrong.is_empty() else "WRONG: " + "; ".join(wrong)])


func _spot(x: float, z: float) -> Vector3:
	return Vector3(x, night.lane.plan.level(x, z) + 0.05, z)


## Puts the first where it begins; then everything is counted from nothing.
func _begin(at: Vector3, yaw: float, more := []) -> void:
	_yaw = yaw
	_pitch = 0.0
	await _ask([{"do": "stand", "who": "p0", "at": at, "yaw": yaw}] + more)
	await _for(2.0)
	await _ask([{"do": "afresh"}])
	night.link.worst = 0.0
	night.link.corrections = 0
	night.link.corrected = 0.0
	_jump = 0.0
	_seen = {}
	_was = {}
	_fell_out = 0
	_hits = 0


## What the phone shows against what is true, and what should have come of it.
func _agree(t: Dictionary, goal: Dictionary, wrong: Array) -> void:
	var me: KvSurvive.Person = night.rules.people.me
	var f := night.fists
	var s: Dictionary = t.p0
	var mine := {"state": me.state, "arm": f.arm, "r": f.gun.rounds if f.gun else 0, "s": f.gun.spare if f.gun else 0, "wear": night.wear, "pockets": f.pockets}
	for k: String in mine:
		if str(mine[k]) != str(s[k]):
			wrong.append("%s: phone %s, server %s" % [k, mine[k], s[k]])
	if absf(me.life - float(s.life)) > 1.0:
		wrong.append("life: phone %.0f, server %.0f" % [me.life, s.life])
	var gap := night.walker.body.global_position.distance_to(s.at)
	if gap > 0.3 and me.state != "in":       # in there everybody sits down where there is room
		wrong.append("stands %.2f m from where the server has it: phone %.2v, server %.2v" % [gap, night.walker.body.global_position, s.at])
	for i in t.crates.size():
		if t.crates[i][0] != night.crates.all[i].open or t.crates[i][0] and str(t.crates[i][1]) != str(night.crates.all[i].holds):
			wrong.append("crate %d: phone open %s %s, server open %s %s" % [i, night.crates.all[i].open, night.crates.all[i].holds, t.crates[i][0], t.crates[i][1]])
	if goal.has("at") and (s.at as Vector3).distance_to(goal.at) > 1.0:
		wrong.append("didn't arrive: is at %.1v, wanted %.1v" % [s.at, goal.at])
	for k: String in ["state", "r", "s", "shots"]:
		if goal.has(k) and str(s[k]) != str(goal[k]):
			wrong.append("%s should be %s, is %s" % [k, goal[k], s[k]])
	if goal.has("friend"):
		var seen: String = night.rules.people.p2.state
		if t.p2.state != goal.friend or seen != goal.friend:
			wrong.append("the friend should be %s, is %s, and on the phone %s" % [goal.friend, t.p2.state, seen])
	if goal.has("crate") and not t.crates[goal.crate][0]:
		wrong.append("the crate stayed shut, the work was for nothing")


# ---------------------------------------------------------------- the moments

func _toward(to: Vector3) -> Vector3:
	return (to - night.walker.body.global_position) * Vector3(1, 0, 1)


func _run_to(to: Vector3, s: float, near := 0.3) -> void:
	for i in roundi(s / DT):
		var d := _toward(to)
		if d.length() < near:
			break
		_yaw = atan2(-d.x, -d.z)
		_move = Vector2(0, 1)
		await get_tree().physics_frame
	_move = Vector2.ZERO


func _door(_wrong: Array) -> Dictionary:
	var d: KvDoor = null
	for q: KvDoor in night.lane.doors.all:
		if q.to == "lane" or d == null and absf(q.frame.origin.z) < KvLanePlan.HALF + 1.0:
			d = q
			break
	var mid := d.frame * Vector3(d.wide * 0.5, 0, 0)
	var in_ := (d.frame.basis.z * d.inside).normalized()
	var from := mid - in_ * 2.6
	from.y = night.lane.plan.level(from.x, from.z) + 0.05
	var to := mid + in_ * 2.0
	await _begin(from, atan2(-in_.x, -in_.z))
	_move = Vector2(0, 1)
	for i in 90:
		if _hole_at < 0 and _toward(mid).length() < 0.9:
			_now_bad()
		if in_.dot(night.walker.body.global_position - mid) > 1.4:
			break
		await get_tree().physics_frame
	_move = Vector2.ZERO
	return {"at": Vector3(night.walker.body.global_position.x, night.walker.body.global_position.y, night.walker.body.global_position.z) if in_.dot(night.walker.body.global_position - mid) > 1.0 else to}


func _window(_wrong: Array) -> Dictionary:
	var m: Dictionary = night.lane.plan.route[0]
	await _begin(m.from, 0.0)
	_buttons = InputCommand.Flag.JUMP
	await _for(0.1)
	_buttons = 0
	await _for(0.2)
	_now_bad()
	await _for(3.0)
	return {"at": m.to}


func _ladder(_wrong: Array) -> Dictionary:
	var m: Dictionary = night.lane.plan.route[4]
	var way : Vector3 = ((m.to - m.from) * Vector3(1, 0, 1)).normalized()
	await _begin(m.from, atan2(-way.x, -way.z))
	_move = Vector2(0, 1)
	for i in 600:
		if _hole_at < 0 and night.walker.body.is_climbing() and night.walker.body.global_position.y > m.from.y + 1.5:
			_now_bad()
		if i > 30 and not night.walker.body.is_climbing() and not night.walker.body.is_mantling():
			break
		await get_tree().physics_frame
	_move = Vector2.ZERO
	return {"at": m.to}


func _crate_(late: bool) -> Dictionary:
	var i := 0
	var c: Dictionary = night.crates.all[i]
	c.open = false
	var d: Vector3 = (c.at - c.stand) * Vector3(1, 0, 1)
	await _begin(c.stand + Vector3.UP * 0.05, atan2(-d.x, -d.z), [{"do": "shut", "i": i}])
	if not late:
		_now_bad()
		await _for(0.07)                     # else the wish may slip through before the line is bad
	night.link.pry(c.id)
	var takes := KvCrates.takes(c)
	await _for(takes - 0.1)
	if late:
		_now_bad()
	await _for(0.1)
	night._done({"id": c.id, "at": c.at, "piece": c})
	return {"crate": i}


func _crate(_wrong: Array) -> Dictionary:
	return await _crate_(false)


func _crate_end(_wrong: Array) -> Dictionary:
	return await _crate_(true)


func _load(_wrong: Array) -> Dictionary:
	await _begin(_spot(38.0, 0.0), PI * 0.5, [{"do": "gun", "who": "p0", "kind": "shikra", "r": 2, "s": 20}])
	var holds := night.fists.gun.holds()
	_now_bad()
	await _for(0.07)
	if night.fists.gun.reload():
		night.link.load_up()
	await _for(6.0)
	var goes := mini(holds - 2, 20)
	return {"r": 2 + goes, "s": 20 - goes}


func _fire(wrong: Array) -> Dictionary:
	await _begin(_spot(45.0, 0.6), -PI * 0.5, [{"do": "stand", "who": "p1", "at": _spot(52.0, 0.6), "yaw": PI * 0.5}, {"do": "tell", "who": "p2", "what": "stay"}, {"do": "gun", "who": "p0", "kind": "shikra", "r": 6, "s": 20}])
	var g := night.fists.gun
	var was := g.fired
	for i in 4:
		if i == 1:
			_now_bad()
		var to := night.head_of("p1") - Vector3.UP * 0.5 - night.head_of("me")
		_yaw = atan2(-to.x, -to.z)
		_pitch = asin(to.normalized().y)
		await _for(0.1)
		night._pull()
		await _for(0.7)
	var shots := g.fired - was
	if shots != 4:
		wrong.append("the phone itself fired %d of 4" % shots)
	var hits := _hits
	while (_tick - _hole_at) * DT < _hole + 2.0:
		await get_tree().physics_frame
	print("FIRE %d shots, the phone heard of %d hits while firing, %d later" % [shots, hits, _hits])
	return {"shots": shots, "r": 6 - shots}


## By a friend with a finger on the sign.
func _helped(_wrong: Array) -> Dictionary:
	return await _up_again([{"do": "tell", "who": "p2", "what": "lift", "whom": "p0"}])


## A foe says they help: nothing may come of it.
func _helped_foe(_wrong: Array) -> Dictionary:
	await _up_again([{"do": "stand", "who": "p1", "at": _spot(39.0, 0.0), "yaw": -PI * 0.5}, {"do": "tell", "who": "p1", "what": "lift", "whom": "p0"}])
	return {"state": "down"}


## The first helps the friend up, and the line goes bad with the finger going down, just before the end, or after half of it, when
## the finger lets go: then the friend stays down.
func _helps(share: float, bad_after: float) -> Dictionary:
	await _begin(_spot(40.0, 0.0), -PI * 0.5, [{"do": "stand", "who": "p2", "at": _spot(41.0, 0.0), "yaw": PI * 0.5}, {"do": "tell", "who": "p2", "what": "stay"}])
	await _ask([{"do": "down", "who": "p2"}])
	await _for(0.3)                          # until one sees it
	await _lift("p2", share, bad_after)
	var n := 0
	while night.rules.people.p2.state == "down" and n * DT < SETTLE + _hole:
		n += 1
		await get_tree().physics_frame
	print("LIFT the friend is %s on this phone %.2f s after the finger had done its time" % [night.rules.people.p2.state, n * DT])
	return {"friend": "up" if share == 1.0 else "down"}


func _helper(_wrong: Array) -> Dictionary:
	return await _helps(1.0, 0.0)


func _helper_end(_wrong: Array) -> Dictionary:
	return await _helps(1.0, KvSurvive.LIFT_S * night.walker.needs.job_time() - 0.2)


func _helper_off(_wrong: Array) -> Dictionary:
	return await _helps(0.5, KvSurvive.LIFT_S * night.walker.needs.job_time() * 0.5 - 0.1)


## By a computer player of one's own team.
func _helped_bot(_wrong: Array) -> Dictionary:
	return await _up_again([{"do": "lifts", "who": "p0"}])


func _up_again(by: Array) -> Dictionary:
	await _begin(_spot(40.0, 0.0), 0.0, [{"do": "stand", "who": "p2", "at": _spot(41.0, 0.0), "yaw": PI * 0.5}, {"do": "tell", "who": "p2", "what": "stay"}])
	await _ask([{"do": "down", "who": "p0"}] + by)
	await _for(KvSurvive.LIFT_S - 0.2)
	_now_bad()
	_move = Vector2(0, 1)                    # up and away, as everybody does
	await _for(2.5)
	_move = Vector2.ZERO
	return {"state": "up"}


func _last(_wrong: Array) -> Dictionary:
	var to := Vector3(87.0, 0, KvLanePlan.HALF + 4.0)
	var from := _spot(87.0, 0.3)
	await _begin(from, PI, [{"do": "clock", "v": KvSurvive.STILL - 0.001}, {"do": "speed", "v": 1.0}])
	while night.rules.phase != "storm":
		await get_tree().physics_frame
	await _for(0.5)
	_yaw = PI
	_move = Vector2(0, 1)
	for i in 200:
		if _hole_at < 0 and night.walker.body.global_position.z > KvLanePlan.HALF + 1.6:
			_now_bad()
		if _toward(to).length() < 0.4 or night.rules.people.me.state != "up":
			break
		await get_tree().physics_frame
	_move = Vector2.ZERO
	return {"state": "in"}
