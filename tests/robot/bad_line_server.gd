extends "res://game/server/server_main.gd"
## The real server of a room's night, which also does what a test asks (AD-6): puts people somewhere, gives them things, says
## how everything really stands. Started by bad_line.sh.

var _asked := {}                         ## peer → {what they wished → how often}
var _shots := {}                         ## who → how many
var _hooked: KvSurviveHost
var _lifts := ""                         ## whom a computer player helps up, as KvSurvivor does it


func _ready() -> void:
	super()
	NetService.event_received.connect(_bad)


func _host() -> KvSurviveHost:
	var h: KvSurviveHost = (get_node("Island") as KvRoomIsland).host
	if h and h != _hooked:
		_hooked = h
		h.fired.connect(func(who: String, _k: String, _f: Vector3, _w: Vector3, _h: Array) -> void: _shots[who] = int(_shots.get(who, 0)) + 1)
	return h


func _physics_process(dt: float) -> void:
	if _lifts != "" and _hooked:
		_hooked.rules.lift(_lifts, dt)
		if _hooked.rules.people[_lifts].state != "down":
			_lifts = ""


func _bad(p: int, e: Dictionary) -> void:
	if e.get("type") == "do":
		var all: Dictionary = _asked.get_or_add(p, {})
		all[e.do] = int(all.get(e.do, 0)) + 1
		if str(e.do) in ["pry", "take", "load", "fire"]:
			print("WISH at %d from %d: %s %s" % [_host().tick if _host() else 0, p, e.do, e.get("id", "")])
	if e.get("type") != "bad" or _host() == null:
		return
	var h := _host()
	for x: Dictionary in e.l:
		var who := str(x.get("who", ""))
		match str(x.do):
			"speed": h.speed = x.v
			"places": h.rules.places = x.v
			"clock": h.rules.t = x.v * h.rules.long
			"stand":
				var o: KvSurvivor = h.others[who]
				var person: KvSurvive.Person = h.rules.people[who]
				person.state = "up"
				person.lifted = 0.0
				person.life = x.get("life", 100.0)
				(o as KvGuest).busy_until = 0
				(o as KvGuest).prying = ""
				h.stands(who, x.at, x.yaw)
			"gun":
				h._take_in_hand(who, x.kind, x.r, x.s)
				h.holds.emit(who)
			"down":
				h.rules.people[who].state = "down"
				h.rules.people[who].down_s = 0.0
				h.rules.people[who].life = 0.0
				h.rules.went_down.emit(who)
			"lifts":
				_lifts = who
			"shut":
				var c: Dictionary = h.crates.all[x.i]
				c.open = false
			"dressed":                   # says once more what everybody wears: a fault of its own, and it mustn't hide the others
				for o: KvSurvivor in h.others.values():
					h.wears.emit(o.id)
			"afresh":
				_asked.clear()
				_shots.clear()
			"tell":
				for g: KvGuest in h.guests():
					if g.id == who:
						NetService.send_event(g.peer, {"type": "bad_do", "what": x.what, "whom": x.get("whom", "")})
	NetService.send_event(p, {"type": "bad", "n": e.n, "r": _truth(h, p)})


func _truth(h: KvSurviveHost, p: int) -> Dictionary:
	var out := {"phase": h.rules.phase, "taken": h.rules.taken, "asked": _asked.get(p, {}).duplicate(), "crates": h.crates.all.map(func(c: Dictionary) -> Array: return [c.open, c.holds.duplicate()])}
	out.wears = {}
	for o: KvSurvivor in h.others.values():
		out.wears[o.num] = o.wear
	for g: KvGuest in h.guests():
		var q: KvSurvive.Person = h.rules.people[g.id]
		out[g.id] = {"at": g.at(), "state": q.state, "life": q.life, "arm": g.fists.arm, "r": g.fists.gun.rounds if g.fists.gun else 0, "s": g.fists.gun.spare if g.fists.gun else 0,
			"wear": g.wear, "pockets": g.fists.pockets.duplicate(), "shots": int(_shots.get(g.id, 0)), "line": g.peer != 0}
	return out
