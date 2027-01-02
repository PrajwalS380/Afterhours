class_name KvRoomIsland
extends KvSurviveIsland
## One room's match on a game server (chapter 66): waits for the people of the room, plays their match, says goodbye. Then
## this server is done, and the next one starts fresh.

const GATHER_S := 45.0                   ## s from the first one here: who comes later still finds their place
const EMPTY_S := 120.0                   ## s: nobody came at all, or everybody has gone
const STARTS_S := 10.0
const MOST_S := 7200.0

signal done

var match_ := {}                         ## {mode, level, team_size, rules, seats: [{id, name, team}]}
var _seats := {}                         ## ticket → "p3"
var _t := 0.0
var _first := -1.0                       ## when the first one came
var _alone_s := 0.0
var _asks := {}


func _begin() -> void:                   # not yet: the people of the room first
	print("ROOM waits: %s, %d people" % [match_.get("mode", "?"), match_.get("seats", []).size()])


func _start() -> void:
	host = KvSurviveHost.new()
	KvSurviveNight.level = maxi(int(match_.get("level", 1)), 1)
	host.seed_ = seed_ if seed_ != 0 else randi_range(2, 1 << 30)
	host.speed = speed
	host.match_ = match_
	tongues.ask = brain
	host.tongues = tongues
	host.near_voice = false                  # their team hears them; strangers don't (D-1923)
	host.finished.connect(_next)
	add_child(host)
	print("ROOM match begins: %s, level %d, %d people, %d of the room here" % [host.room.m.mode, level_now(), host.others.size(), _seats.size()])
	for p: int in _peers:
		NetService.send_event(p, {"type": "night_soon"})


func level_now() -> int:
	return KvSurviveNight.level


func _next() -> void:
	print("ROOM match over: winner %s" % (host.room.m.winner if host.room.m.fights() else host.rules.winner))
	done.emit()


func _process(dt: float) -> void:
	_t += dt
	_alone_s = 0.0 if not _peers.is_empty() else _alone_s + dt
	if _alone_s > EMPTY_S or _t > MOST_S:
		print("ROOM nobody is here")
		_alone_s = -1e9
		done.emit()
	if host == null and _first >= 0.0 and (_seats.size() >= match_.get("seats", []).size() or _t - _first > GATHER_S):
		_start()


## A room has its own end.
func _rest(_dt: float) -> void:
	pass


## Whose ticket is that? The brain knows; in a test without one they sit down as they come.
func _seat_for(ticket: String) -> String:
	if _seats.has(ticket):
		return _seats[ticket]
	var seats: Array = match_.get("seats", [])
	if brain.is_valid():
		var r: Dictionary = await brain.call("room_kv_who", {"token": NetService.match_token(), "tickets": [ticket]})
		var users: Array = r.users if r.get("users") is Array else []
		if users.is_empty() or str(users[0]) == "":
			return ""
		for i in seats.size():
			if str(seats[i].get("id", "")) == str(users[0]):
				return "p%d" % i
		return ""
	for i in seats.size():
		if "p%d" % i not in _seats.values():
			return "p%d" % i
	return ""


func _seat(p: int) -> String:
	return str(_seats.get(_peers[p].ticket, ""))


## They chose this room together, and the room itself keeps apart who blocked whom.
func _may_meet(_p: int) -> bool:
	return true


func _event(p: int, e: Dictionary) -> void:
	if not _peers.has(p):
		return
	if str(e.get("type", "")) == "alone":
		return
	if str(e.get("type", "")) != "here":
		if host:
			super(p, e)
		return
	var ticket: String = _peers[p].ticket
	if not _seats.has(ticket):
		if _asks.has(p):
			return
		_asks[p] = true
		# At once: a phone that hears nothing for 5 s goes home, and building a night can take the server as long.
		NetService.send_event(p, {"type": "later", "s": GATHER_S + STARTS_S})
		var seat := await _seat_for(ticket)
		_asks.erase(p)
		if not _peers.has(p):
			return
		if seat == "":                       # not of this room
			NetService.send_event(p, {"type": "later", "s": 9999.0})
			return
		_seats[ticket] = seat
		if _first < 0.0:
			_first = _t
	if host == null:
		NetService.send_event(p, {"type": "later", "s": GATHER_S + STARTS_S})
		return
	super(p, e)
