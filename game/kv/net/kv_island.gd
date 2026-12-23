class_name KvIsland
extends Node3D
## The server of a shared night: it moves every player with the phone's own rule (PlayerBody.apply_command), keeps the
## clock, and tells each phone only of people its player could see or hear. What was never sent can't be shown by a cheat.
## Start: -- --server --mode night [--bots 18]

const MOST := 20                         ## people on one island in step 1
const START := KvNight.START
const HEARS := 10.0                      ## m: steps are heard through walls, so who is this near is always told
const SEES := 120.0
const LOOK_EVERY := 6                    ## ticks between two looks of the same player
const KEEPS := 30                        ## ticks somebody stays told after going out of sight
const LEAD := 0.35                       ## s: around a corner a little early, so nobody pops up
const QUEUE := 8
const WAITS := 12                         ## ticks
const HOLDS_S := 90.0                    ## a lost connection finds its place again this long
const WAKE_S := 20.0
const NIGHT := 40.0                      ## minutes
const REACH := 3.2                       ## m from your body to a place you search
const TALKS := 45.0                      ## m: people stop and turn on each phone a little differently
const HINT_S := 60.0                     ## one hint a minute, so nobody can find a case by asking for hints
const ABOUT := 1.8                       ## m: a hint says only about where
const ASKS_EVERY := 10                   ## ticks between two searches or talks

class Guest:
	extends RefCounted
	var seat := 0
	var peer := 0                          ## 0: a bot
	var ticket := ""
	var body: PlayerBody
	var queue: Array[InputCommand] = []
	var last := InputCommand.new()
	var ack := 0
	var heard := false
	var dry := 0                           ## ticks without a command
	var owed := 0                          ## ticks waited and not caught up yet
	var least := 0                         ## fewest commands in store during this second
	var knows := {}                        ## seat → tick until which they're told
	var woke := -INF
	var bot := {}
	var keeper: KvCaseKeeper               ## the player's case
	var asked := -1000
	var hinted := -INF                     ## s
	var had := {}                          ## numbers of the cases they have seen

var lane := KvLane.new()
var ways: KvWays
var guests := {}                          ## seat → Guest
var people := KvLanePeople.all()
var names := {}
var _cases := KvPractice.new().cases.size()
var minute := 0.0
var tick := 0
var speed := 1.0
var bots := 0
var in_street := false                    ## tests: people begin outside, not in their room
var spent_us := 0                         ## work of all ticks so far
var worst_us := 0
var sent := 0                             ## bytes to phones
var _by_peer := {}
var _kept := {}                           ## ticket → {at, yaw, until}
var _wakes: Array[Vector3] = [START]
var _stands := 0.0                        ## s left of the minute 3:17, which is on no clock


func _ready() -> void:
	name = "Island"
	lane.lamps = false
	add_child(lane)
	ways = KvWays.of(lane.plan)
	for m: Dictionary in lane.plan.marks:
		if m.mark.kind == "dry":
			_wakes.append(Vector3(m.at[0], m.at[1], m.at[2]))
	for id: String in people:
		names[id] = people[id].data.name
	NetService.peer_joined.connect(_joined)
	NetService.peer_left.connect(_left)
	NetService.packet_received.connect(_packet)
	NetService.event_received.connect(_event)
	for i in bots:
		var g := _seat(0, "")
		if g:
			g.bot = {"to": Vector2(randf_range(4, 118), randf_range(-0.8, 0.8)), "sprint": randf() < 0.3}
			var x := randf_range(4, 118)
			g.body.global_position = Vector3(x, lane.plan.street(x) + 0.05, 0)


# ---------------------------------------------------------------- who is here

func _seat(peer: int, ticket: String) -> Guest:
	var seat := 0
	while guests.has(seat):
		seat += 1
	if seat >= MOST:
		return null
	var g := Guest.new()
	g.seat = seat
	g.peer = peer
	g.ticket = ticket
	g.body = KvWalker.PlayerScene.instantiate()
	g.body.pace = KvPace.new()
	g.body.ways = ways
	add_child(g.body)
	g.body.global_position = START if not in_street else Vector3(20.0 + seat, lane.plan.street(20.0 + seat) + 0.05, 0)
	g.body.rotation.y = -PI / 2
	guests[seat] = g
	return g


func _joined(peer: int) -> void:
	var hello: Dictionary = NetService.peer_hello.get(peer, {})
	var ticket := str(hello.get("ticket", ""))
	if ticket != "":
		for old: Guest in guests.values():      # the same person again, before the old line was given up
			if old.ticket == ticket:
				_leave(old)
	var g := _seat(peer, ticket)
	if g == null:
		NetService.send_event(peer, {"type": "full"})
		return
	_by_peer[peer] = g
	if ticket != "" and _kept.has(ticket) and _kept[ticket].until > tick:
		g.body.global_position = _kept[ticket].at
		g.body.rotation.y = _kept[ticket].yaw
		g.keeper = _kept[ticket].keeper
		g.had = _kept[ticket].had
	_kept.erase(ticket)
	if g.keeper == null:
		deal(g)
	g.keeper.practice.another = _another.bind(g.seat)
	NetService.send_event(peer, {"type": "night", "seat": g.seat, "at": g.body.global_position, "yaw": g.body.rotation.y, "minute": minute})
	print("ISLAND seat %d taken, %d here" % [g.seat, guests.size()])


func _left(peer: int) -> void:
	if _by_peer.has(peer):
		_leave(_by_peer[peer])


func _leave(g: Guest) -> void:
	if g.ticket != "":
		_kept[g.ticket] = {"at": g.body.global_position, "yaw": g.body.rotation.y, "keeper": g.keeper, "had": g.had, "until": tick + int(HOLDS_S * Engine.physics_ticks_per_second)}
	_by_peer.erase(g.peer)
	guests.erase(g.seat)
	for o: Guest in guests.values():
		o.knows.erase(g.seat)
	g.body.queue_free()


# ---------------------------------------------------------------- what phones send

func _packet(peer: int, data: PackedByteArray) -> void:
	var g: Guest = _by_peer.get(peer)
	if g == null:
		return
	var newest := g.ack if g.queue.is_empty() else g.queue[-1].tick
	for c in NetProtocol.decode_commands(data):
		if c.tick > newest and is_finite(c.yaw) and is_finite(c.pitch):
			c.buttons &= InputCommand.Flag.JUMP | InputCommand.Flag.CROUCH | InputCommand.Flag.SPRINT
			c.action = 0                        # on foot nothing else exists yet
			g.queue.append(c)
			newest = c.tick
			g.heard = true
	while g.queue.size() > QUEUE:
		g.queue.pop_front()


func _event(peer: int, e: Dictionary) -> void:
	var g: Guest = _by_peer.get(peer)
	if g and e.get("type") == "wake" and e.get("at") is Vector3 and e.get("yaw") is float:
		wake(g, e.at, e.yaw)
	elif g and e.get("type") == "case" and e.get("n") is int and e.get("what") is String and e.get("p") is Dictionary:
		NetService.send_event(peer, {"type": "case", "n": e.n, "r": case(g, e.what, e.p)})


# ---------------------------------------------------------------- everybody's own case

func deal(g: Guest) -> void:
	g.keeper = KvCaseKeeper.new(KvPractice.new(fresh(g)), lane, names)


## By number: a case that holds its own player would never be freed.
func _another(seat: int) -> int:
	return fresh(guests[seat])


## A case nobody here has now and this player hasn't had, as long as there are any. Never the one they just had.
func fresh(g: Guest) -> int:
	var all := range(_cases)
	var taken := guests.values().filter(func(o: Guest) -> bool: return o.keeper != null).map(func(o: Guest) -> int: return o.keeper.practice.n)
	var free := all.filter(func(k: int) -> bool: return k not in taken and not g.had.has(k))
	if free.is_empty():
		free = all.filter(func(k: int) -> bool: return k not in taken)
	var n: int = free.pick_random()
	g.had[n] = true
	return n


## What a player does in their case. Only where they stand, and not faster than a hand can.
func case(g: Guest, what: String, p: Dictionary) -> Dictionary:
	if what == "ask":
		return g.keeper.ask(str(p.get("name", "")), p.get("payload") if p.get("payload") is Dictionary else {})
	if what == "hint":
		return hint(g, str(p.get("what", "")))
	if tick - g.asked < ASKS_EVERY:
		return {}
	g.asked = tick
	match what:
		"search":
			return g.keeper.search(p.at) if p.get("at") is Vector3 and reaches(g, p.at) else {}
		"watch":
			return g.keeper.watch() if reaches(g, KvPlaces.at(KvPlaces.ROOM, "c0", lane)) else {}
		"talk", "note":
			var who := str(p.get("who", ""))
			if not people.has(who):
				return {}
			var at: Vector2 = people[who].where(minute).at
			if Vector2(at.x - g.body.global_position.x, -at.y - g.body.global_position.z).length() > TALKS:
				return {}
			return g.keeper.talk(who) if what == "talk" else g.keeper.note(who)
	return {}


## The hidden director of a phone wants a noise where a clue lies, or somebody who comes with a word. {} = not now.
func hint(g: Guest, what: String) -> Dictionary:
	var now := tick / float(Engine.physics_ticks_per_second)
	if now - g.hinted < HINT_S or what not in ["clatter", "lamp", "visitor"]:
		return {}
	var me := g.body.global_position
	var best := {}
	var near := INF
	if what == "visitor":
		if absf(me.z) > 1.4 or absf(me.y - lane.plan.street(me.x)) > 0.7:
			return {}
		for id: String in g.keeper.told_by.values():
			var at: Vector2 = people[id].where(minute).at
			var far := Vector2(at.x - me.x, -at.y - me.z).length()
			if far > 12.0 and far < 45.0 and far < near:
				near = far
				best = {"who": id}
	else:
		for at: Vector3 in g.keeper.where.values():
			var far := at.distance_to(me)
			if far >= KvOffers.NEAR and far < near and not _looks_at(g, at):
				near = far
				var a := randf() * TAU
				best = {"at": at + Vector3(cos(a), 0, sin(a)) * randf_range(0.6, ABOUT)}
	if not best.is_empty():
		g.hinted = now
	return best


func _looks_at(g: Guest, at: Vector3) -> bool:
	var eye := g.body.global_position + Vector3.UP * 1.6
	var ahead := Basis(Vector3.UP, g.last.yaw) * Vector3.FORWARD
	return ahead.dot((at - eye).normalized()) > 0.3 and KvCaseNight.open_way(get_world_3d().direct_space_state, eye, at)


func reaches(g: Guest, at: Vector3) -> bool:
	var me := g.body.global_position + Vector3.UP
	return at.is_finite() and me.distance_to(at) < REACH and KvCaseNight.open_way(get_world_3d().direct_space_state, me, at)


## After sleeping or fainting: your room or a dry corner, nowhere else, and not all the time.
func wake(g: Guest, at: Vector3, yaw: float) -> bool:
	var now := tick / float(Engine.physics_ticks_per_second)
	if now - g.woke < WAKE_S or not is_finite(yaw) or not _wakes.any(func(p: Vector3) -> bool: return p.distance_to(at) < 0.6):
		return false
	g.woke = now
	g.body.stop_climbing()
	g.body.global_position = at
	g.body.velocity = Vector3.ZERO
	return true


# ---------------------------------------------------------------- the tick

func _physics_process(dt: float) -> void:
	var t0 := Time.get_ticks_usec()
	tick += 1
	_clock(dt)
	for g: Guest in guests.values():
		if not g.bot.is_empty():
			_bot(g)
		_apply(g, dt)
	for g: Guest in guests.values():
		if (tick + g.seat) % LOOK_EVERY == 0:
			look_around(g)
		if g.peer != 0 and (tick + g.seat) % KvWire.EVERY == 0:
			var others := []
			for s: int in g.knows:
				others.append({"seat": s, "body": guests[s].body})
			var data := KvWire.encode(tick, g.ack, minute, g.body, others)
			sent += data.size()
			NetService.send_packet(g.peer, data)
	var us := Time.get_ticks_usec() - t0
	spent_us += us
	worst_us = maxi(worst_us, us)
	if tick % 300 == 0:
		print("ISLAND tick %d minute %.1f here %d: %.2f ms mean, %.2f ms worst, %.1f kB/s out" % [tick, minute, guests.size(), spent_us / 300000.0, worst_us / 1000.0, sent / 10000.0])
		spent_us = 0
		worst_us = 0
		sent = 0


func _clock(dt: float) -> void:
	if _stands > 0.0:
		_stands -= dt
		return
	var was := minute
	minute += dt / 60.0 * speed
	if was < KvNight.THREE_17 and minute >= KvNight.THREE_17:
		_stands = KvMoment.LONG
	if minute >= NIGHT:
		minute = 0.0


## One command for each tick. A late one is waited for, not guessed: the phone walked exactly these commands, so both
## end at the same place. What was waited is caught up later, two at once. Never more commands than ticks: no one is faster.
func _apply(g: Guest, dt: float) -> void:
	if not g.heard:                             # still loading: stand
		var c := InputCommand.new()
		c.yaw = g.body.rotation.y
		g.body.apply_command(c, dt)
		return
	if g.queue.is_empty():
		g.dry += 1
		g.owed = mini(g.owed + 1, QUEUE)
		g.least = 0
		if g.dry > WAITS:                         # the line is gone: nobody hangs in the air for that
			var c := g.last.duplicate_command()
			c.tick += 1
			c.move = Vector2.ZERO
			c.buttons = 0
			_do(g, c, dt)
		return
	g.dry = 0
	_do(g, g.queue.pop_front(), dt)
	g.least = mini(g.least, g.queue.size())
	if (tick + g.seat) % 30 == 0:               # for a second there was always more in store than a shaky line needs
		if g.least >= 2 and g.owed > 0 and not g.queue.is_empty():
			g.owed -= 1
			_do(g, g.queue.pop_front(), dt)
		g.least = QUEUE


func _do(g: Guest, c: InputCommand, dt: float) -> void:
	g.last = c
	g.ack = c.tick
	g.body.apply_command(c, dt)


# ---------------------------------------------------------------- who may know of whom

func look_around(g: Guest) -> void:
	for s: int in g.knows.keys():
		if g.knows[s] < tick:
			g.knows.erase(s)
	var from := _eyes(g)
	for o: Guest in guests.values():
		if o != g and may_know(g, o, from):
			g.knows[o.seat] = tick + KEEPS


func may_know(g: Guest, o: Guest, from: PackedVector3Array) -> bool:
	var far := g.body.global_position.distance_to(o.body.global_position)
	if far < HEARS:
		return true
	if far > SEES:
		return false
	var to := PackedVector3Array([o.body.global_position + Vector3.UP * (o.body.eye_height()), o.body.global_position + Vector3.UP * 0.4])
	if o.body.horizontal_speed() > 0.5:
		to.append(to[0] + o.body.velocity * LEAD)
	var space := get_world_3d().direct_space_state
	for a in from:
		for b in to:
			if space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty():
				return true
	return false


## From where a player can look: their eyes, the camera behind them as far as the walls let it, and a step ahead.
func _eyes(g: Guest) -> PackedVector3Array:
	var eye := g.body.global_position + Vector3.UP * g.body.eye_height()
	var out := PackedVector3Array([eye])
	var space := get_world_3d().direct_space_state
	var ends := [eye + Basis(Vector3.UP, g.last.yaw) * Vector3(0.5, 0.35, 2.4)]
	if g.body.horizontal_speed() > 0.5:
		ends.append(eye + g.body.velocity * LEAD)
	for to: Vector3 in ends:
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, to, 1))
		out.append(to if r.is_empty() else (r.position as Vector3).lerp(eye, 0.1))
	return out


# ---------------------------------------------------------------- people who aren't there, for tests

func _bot(g: Guest) -> void:
	var gap := Vector2(g.bot.to.x - g.body.global_position.x, -g.bot.to.y - g.body.global_position.z)
	if gap.length() < 0.6:
		g.bot = {"to": Vector2(randf_range(4, 118), randf_range(-0.8, 0.8)), "sprint": randf() < 0.3}
	var c := InputCommand.new()
	c.tick = g.ack + 1
	c.yaw = atan2(-gap.x, -gap.y)
	c.move = Vector2(0, 1.0 if g.bot.sprint else 0.55)
	if g.bot.sprint:
		c.buttons = InputCommand.Flag.SPRINT
	g.queue.append(c)
	g.heard = true
