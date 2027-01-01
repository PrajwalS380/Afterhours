extends Node
## Many phones in one process, for the load test of a shared survival night (LB-4). No picture and no body: each has a real
## line and a small player who walks by the map, looks for a coat and a gun, opens crates, fights whoever is near and goes
## to the hall at the bell. Where it stands it learns from the server.
## -- --port 7788 --token t --cert-b64 … --phones 25 --first 0 --level 8 --seconds 60 [--over 5] [--drops 5] [--bad 5 --bad-port 7799] [--speed 1] --out file.json
##   --over s: they come within so many seconds   --drops n: so many lose the line, and come back after 4 to 20 s
##   --bad n: so many play through another port, where a relay loses and delays their packets

const LINE := preload("res://tests/load/kv_line.gd")
const TICK := 1.0 / 30.0
const COAT := 0
const ARM := 1


class Phone:
	var i := 0
	var line: LINE
	var ticket := ""
	var bad := false
	var rng := RandomNumberGenerator.new()
	var on := false
	var n := -1                           ## the number on the server
	var at := Vector3.ZERO
	var v := Vector3.ZERO
	var state := "up"
	var life := 100.0
	var latest := 0
	var t := 0.0
	var tick := 0
	var send: Array = []
	var others := {}
	var things: Array = [[], []]
	var crates: Array = []
	var wear := ""
	var arm := ""
	var rounds := 0
	var path: Array = []
	var goal := {}                        ## {kind, id, at, n}
	var best := INF
	var stuck := 0.0
	var work := 0.0
	var wait := 0.0
	var not_ := {}
	# the book
	var asked_ms := 0
	var joined_ms := -1
	var dropped_ms := -1
	var back_ms := -1
	var back := ""                        ## "same", "other", "out"
	var drop_at := -1.0
	var drop_s := 0.0
	var seat := -1
	var snaps := 0
	var on_s := 0.0
	var quiet := 0.0
	var gap := 0.0
	var gaps := 0                         ## longer than half a second
	var pings: Array = []
	var later := 0
	var lost := 0
	var most := 0
	var seen := 0
	var second_b := 0
	var peak := 0                         ## bytes in the worst second
	var walked := 0.0
	var did := {"coat": 0, "arm": 0, "crate": 0, "blow": 0, "fire": 0, "hit": 0}
	var ends := ""
	var over := false
	var nights := 0


var _a: Dictionary
var _all: Array[Phone] = []
var _t := 0.0
var _seconds := 60.0
var _ground: KvGround
var _lane := KvLane.new()
var _hall := KvLastHall.new()
var _rules := KvSurvive.new()             ## only for the places and the clock of this level
var _second := 0.0
var _worst_dt := 0.0
var _closed := -1.0


func _ready() -> void:
	_a = preload("res://game/core/cmdline.gd").current()
	_seconds = float(_a.get("seconds", 60))
	var level := int(_a.get("level", 8))
	_ground = KvGround.at_level(level)
	_rules.begin(level, 1, KvShelters.houses(_ground))
	_lane.lamps = false
	_lane.quarter = _ground.quarter
	_lane.last = _ground.last
	add_child(_lane)
	_hall.plan = _lane.plan
	_hall.rules = _rules
	add_child(_hall)
	for q: Node in [_lane, _hall]:
		q.process_mode = Node.PROCESS_MODE_DISABLED
	var many := int(_a.get("phones", 25))
	var first := int(_a.get("first", 0))
	var drops := int(_a.get("drops", 0))
	var bad := int(_a.get("bad", 0))
	for k in many:
		var p := Phone.new()
		p.i = first + k
		p.ticket = "load-%d" % p.i
		p.rng.seed = 7000 + p.i
		p.bad = k < bad
		if k >= many - drops:
			p.drop_at = p.rng.randf_range(0.35, 0.6) * _seconds
			p.drop_s = p.rng.randf_range(4.0, minf(20.0, _seconds * 0.2))
		_all.append(p)
		var root := Node.new()
		root.name = "Phone%d" % p.i
		add_child(root)
		get_tree().set_multiplayer(SceneMultiplayer.new(), root.get_path())
		p.line = LINE.new()
		p.line.name = "NetService"
		root.add_child(p.line)
		p.line.match_ticket = p.ticket
		p.line.player_name = "Load %d" % p.i
		p.line.packet_received.connect(func(_f: int, d: PackedByteArray) -> void: _packet(p, d))
		p.line.event_received.connect(func(_f: int, e: Dictionary) -> void: _event(p, e))
		var over := float(_a.get("over", 5.0))
		get_tree().create_timer(over * k / many).timeout.connect(_dial.bind(p))
	print("CROWD %d phones ready after %d ms" % [many, Time.get_ticks_msec()])


func _dial(p: Phone) -> void:
	p.asked_ms = Time.get_ticks_msec()
	p.ends = "dials"
	p.line.connect_to_server(str(_a.get("host", "127.0.0.1")), int(_a.get("bad-port", 7799) if p.bad else _a.get("port", 7788)), str(_a.get("token", "")), NetService.cert_from_args(_a))


func _event(p: Phone, e: Dictionary) -> void:
	match str(e.get("type", "")):
		"packed":
			_event(p, KvSurviveLink.unpacked(e))
		"survive":
			p.on = true
			p.n = int(e.n)
			p.ends = "plays"
			if p.dropped_ms >= 0 and p.back == "":
				p.back = "same" if p.n == p.seat else "other"
				p.back_ms = Time.get_ticks_msec() - p.asked_ms
			elif p.joined_ms < 0:
				p.joined_ms = Time.get_ticks_msec() - p.asked_ms
			p.seat = p.n
			p.at = e.at
			p.latest = 0
			p.tick = 0
			p.quiet = 0.0
			p.send.clear()
			p.goal = {}
			p.path = []
			p.things[COAT] = e.coats.map(func(d: Dictionary) -> Array: return [d.at, d.kind, d.free])
			p.things[ARM] = e.arms.map(func(d: Dictionary) -> Array: return [(d.where as Transform3D).origin, d.kind, d.free])
			p.crates = e.crates.map(func(d: Dictionary) -> Array: return [(d.where as Transform3D) * Vector3(0, 0, 0.95), d.open, (d.where as Transform3D).origin])
			for q: Dictionary in e.people:
				if int(q.n) == p.n:
					p.wear = q.wear
					p.arm = q.arm
					p.rounds = int(q.r)
		"later":
			p.later += 1
			p.ends = "waits"
			if p.dropped_ms >= 0 and p.back == "" and e.get("out", false):
				p.back = "out"
		"night_soon":
			p.on = false
			p.over = false
			p.nights += 1
			p.ends = "asks"
			p.line.send_event_to_server({"type": "here", "z": true, "looks": {}})
		"sv":
			for x: Dictionary in e.l:
				_told(p, x)


func _told(p: Phone, x: Dictionary) -> void:
	match str(x.k):
		"gone":
			var which := COAT if str(x.id).begins_with("coat") else ARM
			var k := int(str(x.id).get_slice("/", 1))
			if k < p.things[which].size():
				p.things[which][k][2] = false
		"coat": p.things[COAT].append([x.d.at, x.d.kind, x.d.free])
		"arm": p.things[ARM].append([(x.d.where as Transform3D).origin, x.d.kind, x.d.free])
		"crate":
			var k := int(str(x.id).get_slice("/", 1))
			if k < p.crates.size():
				p.crates[k][1] = true
				p.did.crate += 1 if int(x.n) == p.n else 0
		"wears":
			if int(x.n) == p.n:
				p.did.coat += 1 if x.what != "" else 0
				p.wear = x.what
		"holds":
			if int(x.n) == p.n:
				p.did.arm += 1 if x.what != "" and x.what != p.arm else 0
				p.arm = x.what
				p.rounds = int(x.r) + int(x.s)
		"hit":
			p.did.hit += 1 if int(x.by) == p.n else 0
		"closed":
			p.over = true                        # the next one is built: silence is no wonder now
			if _closed < 0.0:
				_closed = _t


func _packet(p: Phone, d: PackedByteArray) -> void:
	if not p.on or d.is_empty() or d[0] != KvSurviveWire.SNAP:
		return
	var s := KvSurviveWire.decode(d)
	if s.is_empty() or s.tick <= p.latest:
		return
	p.gap = maxf(p.gap, p.quiet)
	p.gaps += 1 if p.quiet > 0.5 else 0
	p.quiet = 0.0
	p.latest = s.tick
	p.snaps += 1
	p.walked += (s.at as Vector3).distance_to(p.at) if s.state == "up" else 0.0
	p.at = s.at
	p.v = s.v
	p.t = s.t
	p.state = s.state
	p.life = s.life
	p.rounds = s.rounds + s.spare if s.rounds + s.spare > 0 or p.arm == "" else 0
	p.others = s.others
	p.seen += s.others.size()
	p.most = maxi(p.most, s.others.size())


func _flat(a: Vector3) -> Vector2:
	return Vector2(a.x, -a.z)


func _go(p: Phone, kind: String, id: String, to: Vector3, at: Vector3) -> void:
	p.goal = {"kind": kind, "id": id, "at": at}
	p.path = Array(_ground.way(_flat(p.at), _flat(to))).slice(1)
	p.best = INF
	p.stuck = 0.0
	p.work = 0.0


func _decide(p: Phone) -> void:
	var long := _rules.long
	if p.t >= long * KvSurvive.BELL:
		_hall.rules = _rules
		var s := _hall.spot(p.t >= long * KvSurvive.STILL + KvSurvive.STILL_S, p.rng)
		_go(p, "hall", "", Vector3(s.x, p.at.y, -s.y), Vector3(s.x, 0, -s.y))
		return
	var near := func(list: Array, what: String, may: Callable) -> int:
		var best := -1
		for k in list.size():
			if may.call(list[k]) and not p.not_.has("%s/%d" % [what, k]) and (best < 0 or p.at.distance_squared_to(list[k][0]) < p.at.distance_squared_to(list[best][0])):
				best = k
		return best if best < 0 or p.at.distance_to(list[best][0]) < 90.0 else -1
	if p.wear == "":
		var k: int = near.call(p.things[COAT], "coat", func(c: Array) -> bool: return c[2])
		if k >= 0:
			return _go(p, "coat", "coat/%d" % k, p.things[COAT][k][0], p.things[COAT][k][0])
	if p.arm == "" or p.rounds == 0:
		var k: int = near.call(p.things[ARM], "arm", func(c: Array) -> bool: return c[2])
		if k >= 0:
			return _go(p, "arm", "arm/%d" % k, p.things[ARM][k][0], p.things[ARM][k][0])
	if p.rng.randf() < 0.5:
		var k: int = near.call(p.crates, "crate", func(c: Array) -> bool: return not c[1])
		if k >= 0:
			return _go(p, "crate", "crate/%d" % k, p.crates[k][0], p.crates[k][2])
	# otherwise to somebody it sees, or to a place where something lay: that is where people meet
	if not p.others.is_empty() and p.rng.randf() < 0.6:
		var o: Dictionary = p.others.values()[p.rng.randi() % p.others.size()]
		return _go(p, "walk", "", o.at, o.at)
	var all: Array = p.things[COAT] + p.crates
	var some: Array = all[p.rng.randi() % all.size()] if not all.is_empty() else [p.at + Vector3(p.rng.randf_range(-20, 20), 0, 0)]
	if p.at.distance_to(some[0]) > 120.0:
		some = [p.at + Vector3(p.rng.randf_range(-25, 25), 0, p.rng.randf_range(-25, 25))]
	_go(p, "walk", "", some[0], some[0])


func _do(p: Phone, e: Dictionary) -> void:
	e.type = "do"
	p.line.send_event_to_server(e)


func _thumbs(p: Phone, c: InputCommand) -> void:
	p.wait -= TICK
	if p.state != "up" or p.latest == 0:
		return
	var still := p.t >= _rules.long * KvSurvive.STILL and p.t < _rules.long * KvSurvive.STILL + KvSurvive.STILL_S
	var storm := p.t >= _rules.long * KvSurvive.STILL + KvSurvive.STILL_S
	if still:
		return
	if not storm and _fight(p, c):
		return
	if p.goal.is_empty() or p.t >= _rules.long * KvSurvive.BELL and p.goal.kind != "hall" or storm and not p.goal.get("in", false):
		_decide(p)
		p.goal.in = storm
	while not p.path.is_empty() and _flat(p.at).distance_to(p.path[0]) < 0.7:
		p.path.pop_front()
		p.best = INF
		p.stuck = 0.0
	if not p.path.is_empty():
		var to: Vector2 = p.path[0] - _flat(p.at)
		p.stuck = 0.0 if to.length() < p.best - 0.05 else p.stuck + TICK
		p.best = minf(p.best, to.length())
		c.yaw = atan2(-to.x, to.y) + (1.0 * sin(p.stuck * 2.0) if p.stuck > 0.8 else 0.0)
		c.move = Vector2(0, 1)
		c.buttons = InputCommand.Flag.SPRINT if to.length() > 3.0 else 0
		if p.stuck > 0.8 and int(p.stuck * 30.0) % 25 == 0:
			c.buttons |= InputCommand.Flag.JUMP
		if p.stuck > 5.0:
			p.not_[p.goal.id] = true
			p.goal = {}
		return
	match p.goal.kind:
		"coat", "arm":
			if p.work == 0.0:
				_do(p, {"do": "take", "id": p.goal.id})
			p.work += TICK
			if p.work > 0.8:
				p.not_[p.goal.id] = true
				p.goal = {}
		"crate":
			if p.work == 0.0:
				_do(p, {"do": "pry", "id": p.goal.id})
			p.work += TICK
			if p.work > 7.0:
				_do(p, {"do": "take", "id": p.goal.id})
				p.not_[p.goal.id] = true
				p.goal = {}
		"walk": p.goal = {}


func _fight(p: Phone, c: InputCommand) -> bool:
	var gun := p.rounds > 0
	var near := 14.0 if gun else 1.9
	var foe := -1
	for n: int in p.others:
		var o: Dictionary = p.others[n]
		if KvSurviveWire.STATES[int(o.bits) & 3] == "up" and p.at.distance_to(o.at) < near:
			near = p.at.distance_to(o.at)
			foe = n
	if foe < 0 or not gun and p.life > 92.0 and p.i % 3 != 0:     # every third begins a fight
		return false
	var to: Vector3 = p.others[foe].at + Vector3.UP * 1.2 - (p.at + Vector3.UP * 1.6)
	c.yaw = atan2(-to.x, -to.z)
	c.pitch = asin(to.normalized().y)
	if p.wait <= 0.0:
		p.wait = 0.7
		if gun:
			p.did.fire += 1
			_do(p, {"do": "fire", "at": p.others[foe].at + Vector3.UP * 1.2 + Vector3(p.rng.randf_range(-0.6, 0.6), 0, p.rng.randf_range(-0.6, 0.6)), "t": p.latest})
			if p.did.fire % 5 == 0:
				_do(p, {"do": "load"})
		else:
			p.did.blow += 1
			_do(p, {"do": "blow", "foe": foe, "heavy": p.rng.randf() < 0.3})
	return true


func _physics_process(_dt: float) -> void:
	_t += TICK
	_second += TICK
	for p in _all:
		var st: int = p.line.status
		if p.drop_at >= 0.0 and _t > p.drop_at and p.on:
			p.drop_at = -1.0
			p.dropped_ms = Time.get_ticks_msec()
			p.on = false
			p.ends = "lost on purpose"
			p.line.vanish()
			p.line.status = NetService.Status.NOT_CONFIGURED
			get_tree().create_timer(p.drop_s).timeout.connect(_dial.bind(p))
			continue
		if st == NetService.Status.CONNECTED and p.ends == "dials":
			p.ends = "asks"
			p.line.send_event_to_server({"type": "here", "z": true, "looks": {}})
		elif st == NetService.Status.FAILED and p.ends in ["dials", "asks", "plays", "waits"]:
			p.lost += 1
			p.on = false
			p.ends = "failed: " + p.line.status_message
			get_tree().create_timer(1.0).timeout.connect(_dial.bind(p))
		if not p.on:
			continue
		p.on_s += TICK
		p.quiet = 0.0 if p.over else p.quiet + TICK
		p.tick += 1
		var c := InputCommand.new()
		c.tick = p.tick
		_thumbs(p, c)
		c.quantize()
		p.send.append(c)
		if p.send.size() > KvLink.AGAIN:
			p.send.pop_front()
		p.line.send_packet(1, NetProtocol.encode_commands(p.send))
	if _second >= 1.0:
		_second = 0.0
		for p in _all:
			p.peak = maxi(p.peak, p.line.in_b - p.second_b)
			p.second_b = p.line.in_b
			if p.on and p.line.latency_ms >= 0:
				p.pings.append(p.line.latency_ms)
	if _t >= _seconds:
		_end()


func _process(dt: float) -> void:
	_worst_dt = maxf(_worst_dt, dt) if _t > 1.0 else 0.0


func _end() -> void:
	set_physics_process(false)
	var out := []
	for p in _all:
		p.line.count()
		p.pings.sort()
		var pn := p.pings.size()
		out.append({"i": p.i, "n": p.n, "bad": p.bad, "ends": p.ends, "state": p.state, "joined_ms": p.joined_ms, "on_s": snappedf(p.on_s, 0.1), "snaps": p.snaps, "gap": snappedf(maxf(p.gap, p.quiet), 0.01), "gaps": p.gaps,
			"in_b": p.line.in_b, "out_b": p.line.out_b, "in_p": p.line.in_p, "out_p": p.line.out_p, "peak": p.peak, "ping": p.pings[pn / 2] if pn else -1, "ping_99": p.pings[int(pn * 0.99)] if pn else -1,
			"later": p.later, "lost": p.lost, "dropped": p.dropped_ms >= 0, "back": p.back, "back_ms": p.back_ms, "most": p.most, "seen": snappedf(p.seen / maxf(p.snaps, 1), 0.1), "nights": p.nights, "walked": roundi(p.walked), "did": p.did})
	var f := FileAccess.open(str(_a.get("out", "user://crowd.json")), FileAccess.WRITE)
	f.store_string(JSON.stringify({"phones": out, "seconds": _t, "worst_dt": _worst_dt, "closed": _closed}))
	f.close()
	print("CROWD done")
	for p in _all:
		p.line.disconnect_from_server()
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0)
