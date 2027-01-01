class_name KvSurviveIsland
extends Node3D
## One place on the server where one survival night follows the other, and the lines of the phones in it.

const MOST := 50

var level := 1
var seed_ := 0                            ## 0: another one each night
var speed := 1.0
var brain := Callable()                   ## KvBrain.ask; none: tests, nobody blocked anybody
var host: KvSurviveHost
var book := KvNightBook.new()             ## what everybody did, for the brain: it says what the night brings
var _peers := {}                          ## peer → {ticket, guest}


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
	host.near_voice = "--near-voice" in OS.get_cmdline_user_args()      # not before a voice can be reported (D-1923)
	host.finished.connect(_next)
	add_child(host)
	book.ask = brain
	host.book = book
	book.begin(host)
	print("SURVIVE night begins: level %d, %d people" % [level, host.others.size()])


func _next() -> void:
	for p: int in _peers:
		_peers[p].guest = null
	host.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	_begin()
	for p: int in _peers:                    # who waited, or stayed
		NetService.send_event(p, {"type": "night_soon"})


func _physics_process(dt: float) -> void:
	book.step(dt)


## A room's match: whose place is theirs. A night for everybody: any.
func _seat(_p: int) -> String:
	return ""


func here() -> int:
	return _peers.size()


func _left(p: int) -> void:
	if _peers.has(p):
		if _peers[p].guest and _peers[p].guest.peer == p:      # not when they are back on another line already
			host.left(_peers[p].guest)
		_peers.erase(p)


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
	if not _peers.has(p):
		return
	var g: KvGuest = _peers[p].guest
	match str(e.get("type", "")):
		"here":                                # the phone has built its picture and wants in
			if g and (host.rules.people[g.id].state == "out" and not host.rules.endless or host.rules.phase == "closed"):
				host.left(g)                     # that night is over for them
				g = null
				_peers[p].guest = null
			if g == null:
				if _peers[p].get("asks", false):
					return
				_peers[p].asks = true
				var may := await _may_meet(p)
				if not _peers.has(p):
					return
				_peers[p].asks = false
				if not may:
					NetService.send_event(p, {"type": "later", "s": 600.0})
					return
				g = host.join(p, _peers[p].ticket, _seat(p))
				_peers[p].guest = g
			if g == null:
				NetService.send_event(p, {"type": "later", "s": maxf(host.rules.left(), 0.0) + KvSurviveHost.NEXT_S, "out": host.was_out(_peers[p].ticket)})
				return
			host.dresses(g, KvWakings.clean(e.get("looks")))
			book.came(g, NetService.match_token())
			var all := host.all_of(g)
			all.counts = book.ask.is_valid()         # the server says what this night brings: the phone needn't
			NetService.send_event(p, all)
			g.ready_ = true
		"alone":
			if g:
				book.leaves(g)
				host.left(g)
				g.ticket = ""
				_peers[p].guest = null
		"do":
			if g and g.ready_:
				host.wants(g, e)
