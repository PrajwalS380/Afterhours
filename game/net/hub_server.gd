class_name HubServer
extends Node
## The Night Market hub on a game server (HUB-003, D-1069). ServerMatch hands everything to this node when the
## allocator made this server a hub (mode "hub"). There is no combat, so each phone moves its own character
## (with the same PlayerBody.apply_command as everywhere, T-19) and sends where it is; the server checks it:
## not faster than a sprint, inside the district, not inside the fountain, and never inside anyone's personal
## space (1 m, HUB-004). Then it tells each phone where the people it may see are, 10 times a second.
##
## Safety: two people where one blocked the other never see each other (bodies, emotes, lines): Nakama's
## hub_blocks says who, from the signed tickets, on every join and after anyone blocks someone. Only fixed emotes and
## quick lines (HubProtocol), rate-limited. "Hide from approaches" (AC3): others can't wave at you or open your card.
##
## Events (reliable), phone → server:
##   {type: "hub_emote", emote}  {type: "hub_say", line}  {type: "hub_hidden", on}  {type: "hub_wave", to: id}
##   {type: "hub_blocks_changed"}   (I just blocked someone: check again now)
## server → phone:
##   {type: "hub_join", you: id, pos, max}
##   {type: "hub_roster", people: [{id, name, avatar, user_id, hidden}]}   only people you may see
##   {type: "hub_waved", from: id}   {type: "hub_moving"} (this instance is closing: find another)   {type: "full", text}

const MAX_PEOPLE := 30                   ## AC1
const SEND_EVERY := 3                    ## physics ticks between snapshots (30 Hz / 3 = 10 per second)
const MAX_SPEED := 6.2 * 1.25            ## a sprint, with room for jitter
const SLACK_M := 0.75
const EMOTE_S := 3.0
const HELD := ["sit", "sleep"]                 ## these last until the person walks off (L-517)
const HELD_S := 3600.0
const LINE_S := 4.5
const EVENT_BURST := 4                   ## per EVENT_WINDOW_MS
const EVENT_WINDOW_MS := 4000
const WAVE_GAP_MS := 8000                ## one wave at the same person per 8 s
const EMPTY_EXIT_S := 60.0               ## an instance nobody is in closes (Docker starts a clean one)
const CLOSE_AT_S := 23.0 * 60.0          ## stop taking people (the process watchdog ends it at 25 minutes)
const MOVE_AT_S := 24.0 * 60.0           ## tell everyone to move to a fresh instance

var people := {}                         ## peer → person dictionary (see join())
var blocked := {}                        ## "idA|idB" (sorted ids) → true
## Callable(tickets: Array) -> {users: [...], pairs: [[i, j]]}, may await (Nakama's hub_blocks). Unset = no blocks
## known and no verified user ids (dev/tests).
var blocks_source: Callable
## Callable(seconds: int): hub time for telemetry (Nakama's hub_report). Unset = not sent.
var report_sink: Callable
var empty_exit_s := EMPTY_EXIT_S         ## tests set 0 (never exit)
## How messages go out (tests replace these): event(peer, Dictionary) — 0 = everyone — and packet(peer, bytes).
var send_event: Callable = NetService.send_event
var send_packet: Callable = NetService.send_packet
var tick := 0
var age_s := 0.0
var closing := false                     ## no new people (the heartbeat reports "ended")
var ever_joined := false
var _next_id := 1
var _empty_for := 0.0
var _moved_told := false
var _blocks_pending := false


# ---------------------------------------------------------------- people come and go

func join(peer: int) -> void:
	if closing or people.size() >= MAX_PEOPLE:
		send_event.call(peer, {"type": "full", "text": "This Night Market is full. Finding you another…"})
		return
	var hello: Dictionary = NetService.peer_hello.get(peer, {})
	var person := {
		"id": _next_id, "peer": peer, "name": clean_name(str(hello.get("name", "Player"))),
		"avatar": str(hello.get("avatar", "")).substr(0, 200), "ticket": str(hello.get("ticket", "")).substr(0, 200),
		"user_id": "", "hidden": hello.get("hidden", false) == true, "pos": spawn_point(people.size()), "yaw": PI,
		"flags": 0, "emote": 0, "emote_left": 0.0, "line": 0, "line_left": 0.0, "last_ms": Time.get_ticks_msec(),
		"joined_ms": Time.get_ticks_msec(), "events": [], "waved": {},
	}
	_next_id += 1
	people[peer] = person
	ever_joined = true
	send_event.call(peer, {"type": "hub_join", "you": person.id, "pos": person.pos, "max": MAX_PEOPLE})
	print("HUB %s joined (%d here)" % [person.name, people.size()])
	_broadcast_roster()
	await refresh_blocks()


func leave(peer: int) -> void:
	if not people.has(peer):
		return
	var p: Dictionary = people[peer]
	people.erase(peer)
	var seconds := int((Time.get_ticks_msec() - int(p.joined_ms)) / 1000.0)
	if report_sink.is_valid():
		report_sink.call(seconds)
	print("HUB %s left after %d s (%d here)" % [p.name, seconds, people.size()])
	_broadcast_roster.call_deferred()   # not from inside the disconnect callback


## Names come from the hello (the phone's username); keep them short and printable.
static func clean_name(raw: String) -> String:
	var out := ""
	for ch in raw.substr(0, 24):
		if ch.unicode_at(0) >= 32:
			out += ch
	return out.strip_edges() if out.strip_edges() != "" else "Player"


## Where newcomers appear: near the south arch, spread out so nobody starts inside someone's space.
static func spawn_point(index: int) -> Vector3:
	var row := index / 6
	var col := index % 6
	return Vector3(-5.0 + col * 2.0, 0.0, HubDistrict.HALF.y - 2.0 - row * 1.6)


# ---------------------------------------------------------------- blocks (safety)

static func pair_key(a: int, b: int) -> String:
	return "%d|%d" % [mini(a, b), maxi(a, b)]


func can_see(a: Dictionary, b: Dictionary) -> bool:
	return a.id == b.id or not blocked.has(pair_key(a.id, b.id))


## Asks Nakama who may not see whom (and who each ticket really belongs to).
func refresh_blocks() -> void:
	if not blocks_source.is_valid() or _blocks_pending:
		return
	_blocks_pending = true
	var order: Array = people.values()
	var reply: Variant = await blocks_source.call(order.map(func(p: Dictionary) -> String: return str(p.ticket)))
	_blocks_pending = false
	if typeof(reply) != TYPE_DICTIONARY:
		return
	apply_blocks(order, reply)


## reply: {users: [user id | "" per person in `order`], pairs: [[i, j], …]}.
func apply_blocks(order: Array, reply: Dictionary) -> void:
	var users: Array = reply.get("users", [])
	for i in order.size():
		if i < users.size():
			order[i].user_id = str(users[i])
	blocked.clear()
	for pair in reply.get("pairs", []):
		if pair is Array and pair.size() == 2 and int(pair[0]) < order.size() and int(pair[1]) < order.size():
			blocked[pair_key(order[int(pair[0])].id, order[int(pair[1])].id)] = true
	_broadcast_roster()


func _broadcast_roster() -> void:
	for peer in people:
		if not _connected(peer):
			continue
		send_event.call(peer, {"type": "hub_roster", "people": roster_for(people[peer])})


## The people this person may see (themselves included). user_id only when Nakama verified the ticket.
func roster_for(me: Dictionary) -> Array:
	var out := []
	for p in people.values():
		if can_see(me, p):
			out.append({"id": p.id, "name": p.name, "avatar": p.avatar, "user_id": p.user_id, "hidden": p.hidden})
	return out


# ---------------------------------------------------------------- positions

func on_packet(peer: int, data: PackedByteArray) -> void:
	if not people.has(peer):
		return
	var msg := HubProtocol.decode_pos(data)
	if msg.is_empty():
		return
	var p: Dictionary = people[peer]
	var now := Time.get_ticks_msec()
	var dt := clampf((now - int(p.last_ms)) / 1000.0, 0.0, 1.0)
	p.last_ms = now
	p.pos = checked_move(p, msg.pos, dt)
	p.yaw = float(msg.yaw)
	p.flags = int(msg.flags) & (HubProtocol.FLAG_CROUCH | HubProtocol.FLAG_SIT | HubProtocol.FLAG_SPRINT)


## Where this person may really be: no faster than a sprint, inside the district, outside the fountain and
## outside everyone else's personal space (HUB-004). Blocked people are still solid (just invisible to each other).
func checked_move(p: Dictionary, wanted: Vector3, dt: float) -> Vector3:
	var from: Vector3 = p.pos
	var step := wanted - from
	var limit := MAX_SPEED * dt + SLACK_M
	if Vector2(step.x, step.z).length() > limit:
		var flat := Vector2(step.x, step.z).normalized() * limit
		step = Vector3(flat.x, step.y, flat.y)
	var to := HubDistrict.clamp_walkable(from + step)
	for o in people.values():
		if o.id == p.id:
			continue
		var d := Vector2(to.x - o.pos.x, to.z - o.pos.z)
		var r := PlayerBody.PERSONAL_SPACE_M
		if d.length() < r:
			var away := d.normalized() if d.length() > 0.01 else Vector2(0, 1)
			to = Vector3(o.pos.x + away.x * r, to.y, o.pos.z + away.y * r)
	return HubDistrict.clamp_walkable(to)


# ---------------------------------------------------------------- events

func on_event(peer: int, ev: Dictionary) -> void:
	if not people.has(peer):
		return
	var p: Dictionary = people[peer]
	if not allow_event(p, Time.get_ticks_msec()):
		return
	match str(ev.get("type", "")):
		"hub_emote":
			var e := HubProtocol.EMOTES.find(str(ev.get("emote", "")))
			if e > 0:
				p.emote = e
				p.emote_left = HELD_S if HubProtocol.EMOTES[e] in HELD else EMOTE_S
				p.emote_at = p.pos
		"hub_say":
			var line := int(ev.get("line", 0))
			if line > 0 and line < HubProtocol.LINES.size():
				p.line = line
				p.line_left = LINE_S
		"hub_hidden":
			p.hidden = ev.get("on", false) == true
			_broadcast_roster()
		"hub_wave":
			wave(p, int(ev.get("to", 0)))
		"hub_blocks_changed":
			await refresh_blocks()


## Waves only reach people who can see you, aren't hiding from approaches, and not too often.
func wave(p: Dictionary, to_id: int) -> bool:
	for o in people.values():
		if o.id != to_id or o.id == p.id:
			continue
		if o.hidden or not can_see(p, o):
			return false
		var now := Time.get_ticks_msec()
		if now - int(p.waved.get(to_id, -WAVE_GAP_MS)) < WAVE_GAP_MS:
			return false
		p.waved[to_id] = now
		send_event.call(int(o.peer), {"type": "hub_waved", "from": p.id})
		p.emote = HubProtocol.EMOTES.find("wave")
		p.emote_left = EMOTE_S
		return true
	return false


func allow_event(p: Dictionary, now_ms: int) -> bool:
	var times: Array = (p.events as Array).filter(func(t: int) -> bool: return now_ms - t < EVENT_WINDOW_MS)
	if times.size() >= EVENT_BURST:
		p.events = times
		return false
	times.append(now_ms)
	p.events = times
	return true


# ---------------------------------------------------------------- the loop

func _physics_process(dt: float) -> void:
	step(dt)


func step(dt: float) -> void:
	tick += 1
	age_s += dt
	for p in people.values():
		if p.emote_left > 0.0:
			p.emote_left -= dt
			if HubProtocol.EMOTES[p.emote] in HELD and (p.pos as Vector3).distance_to(p.get("emote_at", p.pos)) > 0.25:
				p.emote_left = 0.0                      # walked off
			if p.emote_left <= 0.0:
				p.emote = 0
		if p.line_left > 0.0:
			p.line_left -= dt
			if p.line_left <= 0.0:
				p.line = 0
	if age_s >= CLOSE_AT_S:
		closing = true
	if age_s >= MOVE_AT_S and not _moved_told:
		_moved_told = true
		send_event.call(0, {"type": "hub_moving"})
	if people.is_empty() and ever_joined and empty_exit_s > 0.0:
		_empty_for += dt
		if _empty_for >= empty_exit_s:
			print("HUB empty for %d s, closing" % int(empty_exit_s))
			get_tree().quit(0)
	else:
		_empty_for = 0.0
	if tick % SEND_EVERY == 0:
		for peer in people:
			if not _connected(peer):
				continue
			send_packet.call(peer, HubProtocol.encode_snap(tick, visible_to(people[peer])))


## Still connected (always true in tests, where this isn't a real server).
func _connected(peer: int) -> bool:
	return not NetService.is_server or multiplayer.get_peers().has(peer)


## Snapshot rows for one person: everyone they may see (themselves included).
func visible_to(me: Dictionary) -> Array:
	var out := []
	for p in people.values():
		if can_see(me, p):
			out.append({"id": p.id, "pos": p.pos, "yaw": p.yaw, "flags": p.flags, "emote": p.emote, "line": p.line})
	return out
