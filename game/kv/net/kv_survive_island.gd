class_name KvSurviveIsland
extends Node3D
## One place on the server where one survival night follows the other, and the lines of the phones in it.

const MOST := 50
const NOBODY_S := 90.0                     ## s without anybody: as long as a place is kept for somebody who lost the line
const SOON_S := 3.0
const AWAKE_T := 20                       ## ticks a new night runs before it waits for its first guest
const UPDATE_S := 300.0                   ## s: play your own while the server is updated
const LINES := 80                         ## open lines: who comes back has a second one until the first is given up

var level := 1
var seed_ := 0                            ## 0: another one each night
var speed := 1.0
var brain := Callable()                   ## KvBrain.ask; none: tests, nobody blocked anybody
var host: KvSurviveHost
var book := KvNightBook.new()             ## what everybody did, for the brain: it says what the night brings
var tongues := KvVoiceBook.new()          ## silent for good, and the 60 s that can be reported
var say := NetService.send_event          ## a test listens here
var deliver := NetService.send_packet     ## and here
var closing := false                      ## an update waits: this night is played to its end, and no new one begins (LB-7)
var _peers := {}                          ## peer → {ticket, guest}
var _empty_s := NOBODY_S                   ## s since the last one left
var _turning := false                     ## one night is gone and the next isn't there yet


func _ready() -> void:
	name = "Island"
	Engine.max_physics_steps_per_frame = 30      # a server that was held up makes up every tick: otherwise its players are ahead of it for good (D-2016)
	NetService.peer_joined.connect(func(p: int) -> void: _peers[p] = {"ticket": str(NetService.peer_hello.get(p, {}).get("ticket", "")), "guest": null})
	NetService.peer_left.connect(_left)
	NetService.packet_received.connect(func(p: int, d: PackedByteArray) -> void:
		if _peers.has(p) and _peers[p].guest:
			if d.size() > 0 and d[0] == KvVoice.KIND:
				host.pass_voice(_peers[p].guest, d)
			else:
				_peers[p].guest.packet(d))
	NetService.event_received.connect(_event)
	_begin()


func _begin() -> void:
	host = KvSurviveHost.new()
	KvSurviveNight.level = level
	host.seed_ = seed_ if seed_ != 0 else randi_range(2, 1 << 30)
	host.speed = speed
	host.say = say
	host.deliver = deliver
	host.near_voice = "--near-voice" in OS.get_cmdline_user_args()      # not before a voice can be reported (D-1923)
	host.finished.connect(_next)
	add_child(host)
	book.ask = brain
	host.book = book
	tongues.ask = brain
	host.tongues = tongues
	book.begin(host)
	print("SURVIVE night begins: level %d, %d people" % [level, host.others.size()])


func _next() -> void:
	if _turning:
		return
	_turning = true
	for p: int in _peers:
		_peers[p].guest = null
	host.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_begin()
	_turning = false
	for p: int in _peers:                    # who waited, or stayed
		say.call(p, {"type": "later", "s": UPDATE_S} if closing else {"type": "night_soon"})


func _physics_process(dt: float) -> void:
	book.step(dt)
	tongues.step(dt)
	if not _turning:
		_rest(dt)


## Nobody here: no night is played for nobody. A new one lies ready and waits at its first second, and costs next to nothing.
func _rest(dt: float) -> void:
	_empty_s = 0.0 if not _peers.is_empty() else _empty_s + dt
	var rests := host.process_mode == PROCESS_MODE_DISABLED
	if _empty_s < NOBODY_S:
		if rests:
			host.process_mode = PROCESS_MODE_INHERIT
			print("SURVIVE somebody comes")
	elif not rests and host.tick >= AWAKE_T:
		if host.tick > AWAKE_T or not host.guests().is_empty():
			_next()
		else:
			host.process_mode = PROCESS_MODE_DISABLED
			print("SURVIVE nobody here: the night waits")


## Does anybody still play this night, or may come back to it?
func _played() -> bool:
	return host.guests().any(func(g: KvGuest) -> bool: return host.rules.people[g.id].state != "out" and (g.peer != 0 or g.away_s < NOBODY_S))


## A room's match: whose place is theirs. A night for everybody: any.
func _seat(_p: int) -> String:
	return ""


func here() -> int:                       # while it closes: who still plays. The update waits for them and for nobody else
	return _peers.values().filter(func(q: Dictionary) -> bool: return q.guest != null).size() if closing else _peers.size()


func _left(p: int) -> void:
	if _peers.has(p):
		if _peers[p].guest and _peers[p].guest.peer == p:      # not when they are back on another line already
			host.left(_peers[p].guest)
		var t := str(_peers[p].ticket)
		_peers.erase(p)
		if not _peers.values().any(func(q: Dictionary) -> bool: return q.ticket == t):
			tongues.left(t)


## Who blocked whom is never put into the same night: one of them plays another. No answer: nobody is let in blind.
func _may_meet(p: int) -> bool:
	if not brain.is_valid() or _peers[p].ticket == "":
		return true
	var in_ := _peers.keys().filter(func(q: int) -> bool: return q != p and _peers[q].guest != null and _peers[q].ticket != "")
	if in_.is_empty():
		return true
	var r: Dictionary = await brain.call("hub_blocks", {"token": NetService.match_token(), "tickets": [_peers[p].ticket] + in_.map(func(q: int) -> String: return _peers[q].ticket)})
	return r.get("pairs") is Array and not r.pairs.any(func(two: Array) -> bool: return 0 in [int(two[0]), int(two[1])])


func _event(p: int, e: Dictionary) -> void:
	if not _peers.has(p) or _turning:        # they hear of the new night in a moment
		return
	var g: KvGuest = _peers[p].guest
	match str(e.get("type", "")):
		"here":                                # the phone has built its picture and wants in
			if g and (host.rules.people[g.id].state == "out" and not host.rules.endless or host.rules.phase == "closed"):
				host.left(g)                     # that night is over for them
				g = null
				_peers[p].guest = null
			if g == null:
				if closing and not host.was_in(str(_peers[p].ticket)):
					say.call(p, {"type": "later", "s": UPDATE_S})
					return
				if _peers[p].get("asks", false):
					return
				_peers[p].asks = true
				var may := await _may_meet(p)
				if may and _peers.has(p):
					await tongues.came(str(_peers[p].ticket), _peers.values().map(func(q: Dictionary) -> String: return str(q.ticket)), NetService.match_token())
				if not _peers.has(p):
					return
				_peers[p].asks = false
				if _turning:
					return
				if not may:
					say.call(p, {"type": "later", "s": 600.0})
					return
				g = host.join(p, _peers[p].ticket, _seat(p))
				_peers[p].guest = g
			if g == null and _seat(p) == "" and not _played():      # only computers are left in there: nobody waits for them
				print("SURVIVE a new night for who waits")
				say.call(p, {"type": "later", "s": SOON_S})      # not yet "play your own": it's being built
				_next()
				return
			if g == null:
				say.call(p, {"type": "later", "s": maxf(host.rules.left(), 0.0) + KvSurviveHost.NEXT_S, "out": host.was_out(_peers[p].ticket)})
				return
			host.dresses(g, KvWakings.clean(e.get("looks")))
			book.came(g, NetService.match_token())
			var all := host.all_of(g)
			all.counts = book.ask.is_valid()         # the server says what this night brings: the phone needn't
			say.call(p, KvSurviveLink.packed(all) if e.get("z") == true else all)      # a phone from before LB-4 can't open it
			g.ready_ = true
			if say == NetService.send_event:         # not in a test
				NetService.hold_back(p)
		"alone":
			if g:
				book.leaves(g)
				host.left(g)
				g.ticket = ""
				_peers[p].guest = null
		"do":
			if g and g.ready_:
				host.wants(g, e)
