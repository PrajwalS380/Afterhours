class_name KvLobby
extends RefCounted
## A room as this phone knows it (chapter 66): who sits where, which rules, the code. With a line to the server it's the
## server's room (server/src/rooms.ts, rooms_kv.ts); without one it's a room on this phone alone, with the computer's people,
## and every rule is free there.

signal changed
signal said(words: String, good: bool)
signal starts(match_: Dictionary)        ## the server has given everybody of this room a game server

const POLL_S := 2.0
const LETTERS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"      ## without 0 O 1 I L
const LONG := 6
const MOST_FREE := 10                    ## people without a key
const FILE := "user://kv_room.cfg"

static var joined: Array = []            ## tokens of matches already played: the room remembers one for a minute
static var _kept: KvLobby                 ## stays while a match is played, so everybody comes back into the same room

var api: Object = SocialApi.new()
var room := {}                           ## as the server tells it; {} = in none
var local := false
var invites: Array = []
var friends: Array = []
var keys := {"room": 0, "master": 0}
var dress := Callable()                  ## → {who, wear, set}: how you stand on the deck. The server takes `set` from your purse itself
var _told := ""                          ## the last of it that the server was told, and in which room
var level_most := 1                      ## how far you have come: higher ones can't be hosted
var looking := false                     ## for the server
var busy := false
var _in := 0.0
var _signs := Callable()                 ## tests: another way to sign in


static func kept() -> KvLobby:
	if _kept == null:
		_kept = KvLobby.new()
	return _kept


func online() -> bool:
	return bool(api.signed_in())


func inside() -> bool:
	return not room.is_empty()


## The page opens: is there a line, and am I in a room already?
func open() -> void:
	if looking or local and inside():
		return
	if not online():
		looking = true
		changed.emit()
		if _signs.is_valid():
			await _signs.call()
		else:
			await BackendService.sign_in_dev()
		looking = false
		changed.emit()
	if online():
		await reload()
		await look_round()


func poll(dt: float) -> void:
	if local or not online() or busy:
		return
	_in -= dt
	if _in <= 0.0:
		_in = POLL_S
		reload()


func reload() -> void:
	_take(await api.room_get(), "", true)


## Invitations, friends who are awake, keys.
func look_round() -> void:
	var r: Dictionary = await api.room_invites()
	invites = r.data.get("invites", []) if r.ok else []
	r = await api.room_keys()
	if r.ok:
		keys = r.data.get("keys", keys)
	r = await api.connection_list()
	friends = r.data.get("connections", []) if r.ok else []
	friends.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return awake(a) and not awake(b))
	changed.emit()


static func awake(p: Dictionary) -> bool:
	return str(p.get("status", "")) not in ["", "offline", "hidden"]


func _take(r: Dictionary, good := "", quiet := false) -> bool:
	if not r.ok:
		if not quiet:
			said.emit(str(r.error), false)
		return false
	var was := inside()
	room = r.data.room if r.data.get("room") is Dictionary else {}
	local = false
	if was and not inside() and good == "":
		said.emit(tr_s("You're no longer in this room"), false)
	elif good != "":
		said.emit(good, true)
	changed.emit()
	_dresses()
	var m: Variant = room.get("match")
	if m is Dictionary and str(m.get("token", "")) != "" and str(m.token) not in joined:
		joined.append(str(m.token))
		starts.emit(m)
	return true


## The others see you as you are dressed. Said once for each room, and again when you've changed.
func _dresses() -> void:
	if local or not inside() or not dress.is_valid() or not api.has_method("room_set"):
		return
	var d: Dictionary = dress.call()
	var now := str(room.id) + JSON.stringify(d)
	if now == _told:
		return
	_told = now
	var r: Dictionary = await api.room_set({"dress": {"who": d.who, "wear": d.wear}})
	if not r.ok and _told == now and int(r.get("code", 0)) == 0:
		_told = ""                           # the line was gone: again with the next look


static func tr_s(s: String) -> String:
	return TranslationServer.translate(s)


# ---------------------------------------------------------------- what one can do

func make(mode := "kv_survive") -> void:
	if busy:
		return
	busy = true
	while looking:
		await Engine.get_main_loop().process_frame
	if online():
		if _take(await api.room_create(true)):
			_take(await api.room_set({"mode": mode, "level": level_most}))
	else:
		_make_here(mode)
	busy = false


## Without a line: you, and whoever the computer sends.
func _make_here(mode: String) -> void:
	local = true
	room = {"id": "here", "code": "", "mine": true, "mode": mode, "max": 1, "match": null, "members": [{"user_id": "me", "username": "", "team": 0, "owner": true, "here": true}],
		"kv": {"level": level_most, "rules": KvMatch.checked({}), "changed": [], "key": "master", "key_until": 0, "helper": false}}
	var c := ConfigFile.new()
	if c.load(FILE) == OK:                   # as you left it
		room.mode = mode if mode != "kv_survive" else str(c.get_value("room", "mode", mode))
		if not KvMatch.MODES.has(room.mode):
			room.mode = "kv_survive"
		room.kv.rules = KvMatch.checked(c.get_value("room", "rules", {}))
		room.kv.level = clampi(int(c.get_value("room", "level", level_most)), 1, level_most)
		room.wants_size = int(c.get_value("room", "size", 0))
	_shape()
	changed.emit()


func _shape() -> void:
	var m: Dictionary = KvMatch.MODES[room.mode]
	var size: int = int(room.get("wants_size", 0)) if int(room.get("wants_size", 0)) in m.sizes else int(m.sizes[0])
	room.team_size = size
	room.teams = m.teams if m.teams > 0 else ceili(float(m.most) / size)
	room.kv.changed = room.kv.rules.keys().filter(func(r: String) -> bool: return not KvMatch.same(room.kv.rules[r], KvMatch.RULES[r].of[0]))
	room.members[0].team = clampi(int(room.members[0].team), 0, int(room.teams) - 1)
	var c := ConfigFile.new()
	c.set_value("room", "mode", room.mode)
	c.set_value("room", "rules", room.kv.rules)
	c.set_value("room", "level", room.kv.level)
	c.set_value("room", "size", size)
	c.save(FILE)


static func clean(code: String) -> String:
	var out := ""
	for ch in code.to_upper():
		if ch in LETTERS and out.length() < LONG:
			out += ch
	return out


func join(code: String) -> bool:
	code = clean(code)
	if code.length() != LONG or busy:
		return false
	busy = true
	while looking:
		await Engine.get_main_loop().process_frame
	var ok := false
	if online():
		ok = _take(await api.room_join(code))
	else:
		said.emit(tr_s("No line to the server"), false)
	busy = false
	return ok


func accept(invite: String) -> void:
	busy = true
	_take(await api.room_join_invite(invite))
	busy = false
	await look_round()


func leave() -> void:
	if local:
		room = {}
		local = false
		changed.emit()
		return
	busy = true
	var r: Dictionary = await api.room_leave()
	busy = false
	if r.ok:
		room = {}
		changed.emit()
	else:
		said.emit(str(r.error), false)


func leads() -> bool:
	return inside() and (bool(room.get("mine", false)) or room.get("kv") is Dictionary and bool(room.kv.get("helper", false)))


func value(rule: String) -> Variant:
	if not inside() or not room.get("kv") is Dictionary:
		return KvMatch.RULES[rule].of[0]
	if rule == "level":
		return int(room.kv.get("level", 1))
	if rule == "team_size":
		return int(room.get("team_size", 1))
	return room.kv.rules.get(rule, KvMatch.RULES[rule].of[0])


func as_usual(rule: String) -> bool:
	return rule in ["level", "team_size"] or KvMatch.same(value(rule), KvMatch.RULES[rule].of[0])


## Needs a Master Key that this room doesn't have?
func shut(rule: String) -> bool:
	return bool(KvMatch.RULES[rule].get("all", false)) and not local and str(room.get("kv", {}).get("key", "none")) != "master"


func rules_here() -> Array:
	return KvMatch.RULES.keys().filter(func(r: String) -> bool: return str(room.get("mode", "")) in KvMatch.RULES[r]["for"])


func set_mode(mode: String) -> void:
	if not leads() or mode == str(room.mode):
		return
	if local:
		room.mode = mode
		_shape()
		changed.emit()
	else:
		await _wish({"mode": mode})


## The next value of a rule, or the one before.
func turn(rule: String, by := 1) -> void:
	if not leads():
		return
	if shut(rule):
		said.emit(tr_s("Needs a Master Key"), false)
		return
	if rule == "level":
		var to := clampi(int(value("level")) + by, 1, level_most)
		if to == int(value("level")):
			return
		if local:
			room.kv.level = to
			_shape()
			changed.emit()
		else:
			await _wish({"level": to})
		return
	var of: Array = KvMatch.RULES[rule].of if rule != "team_size" else KvMatch.MODES[room.mode].sizes
	var now := 0
	for i in of.size():
		if KvMatch.same(of[i], value(rule)):
			now = i
	var next: Variant = of[posmod(now + by, of.size())]
	if local:
		if rule == "team_size":
			room.wants_size = next
		else:
			room.kv.rules[rule] = next
		_shape()
		changed.emit()
	else:
		await _wish({"team_size": next} if rule == "team_size" else {"rules": {rule: next}})


func as_new() -> void:
	if local and inside():
		room.kv.rules = KvMatch.checked({})
		_shape()
		changed.emit()
	elif leads():
		var all := {}
		for r: String in room.kv.get("changed", []):
			if KvMatch.RULES.has(r):
				all[r] = KvMatch.RULES[r].of[0]
		if not all.is_empty():
			await _wish({"rules": all})


func sit(team: int) -> void:
	if local:
		room.members[0].team = team
		_shape()
		changed.emit()
	else:
		await _wish({"team": team})


func _wish(w: Dictionary) -> void:
	if busy:
		return
	busy = true
	_take(await api.room_set(w))
	busy = false


func invite(user: String) -> void:
	var r: Dictionary = await api.room_invite(user)
	said.emit(tr_s("Invited") if r.ok else str(r.error), r.ok)


func kick(user: String) -> void:
	_take(await api.room_kick(user))


func new_code() -> void:
	_take(await api.room_new_code(), tr_s("New code"))


func use_key(kind: String) -> void:
	if busy or local or not bool(room.get("mine", false)):
		return
	busy = true
	if _take(await api.room_use_key(kind, "%x%x" % [Time.get_ticks_usec(), randi()] + "room")):
		await look_round()
	busy = false


## How many there will be, the computer's people too.
func many() -> int:
	var m := KvMatch.of(as_match(), 1)
	return m.people(int(KvSurvive.of_level(m.level).people))


func as_match() -> Dictionary:
	var mine: Array = room.get("members", []).duplicate()
	mine.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return is_me(a) and not is_me(b))
	return {"mode": room.get("mode", "kv_survive"), "level": value("level"), "team_size": value("team_size"), "rules": room.kv.rules if room.get("kv") is Dictionary else {},
		"seats": mine.map(func(p: Dictionary) -> Dictionary: return {"id": str(p.user_id), "name": "" if is_me(p) else str(p.get("username", "")), "team": int(p.get("team", 0))})}


static func is_me(p: Dictionary) -> bool:
	return str(p.get("user_id", "")) in ["me", BackendService.user_id] and str(p.get("user_id", "")) != ""


## Start. A room on this phone: the match is ready and waits for its scene. With a line the server answers with `starts`.
func start() -> bool:
	if not inside() or not bool(room.get("mine", false)) or busy:
		return false
	if local:
		KvMatch.wanted = as_match()
		return true
	busy = true
	_take(await api.room_start())
	busy = false
	return false
