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
const QUEUE := KvGuest.QUEUE              ## a bunch that comes late is caught up, not thrown away (D-2016)
const WAITS := 12                         ## ticks
const HOLDS_S := 90.0                    ## a lost connection finds its place again this long
const WAKE_S := 20.0
const NIGHT := 40.0                      ## minutes
const REACH := 3.2                       ## m from your body to a place you search
const TALKS := 45.0                      ## m: people stop and turn on each phone a little differently
const HINT_S := 60.0                     ## one hint a minute, so nobody can find a case by asking for hints
const ABOUT := 1.8                       ## m: a hint says only about where
const FAINTS := 36                        ## ticks: the phone goes dark first, then you are carried off
const SIGNS_EVERY := 24                  ## ticks between two signs of one player
const BLOCKS_S := 60                     ## s between two questions who blocked whom, also after each arrival
const WAITING := 4                       ## questions of one phone at the same time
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
	var halt := KvHalt.new()               ## while there are none
	var owed := 0                          ## ticks waited and not caught up yet
	var least := 0                         ## fewest commands in store during this second
	var knows := {}                        ## seat → tick until which they're told
	var woke := -INF
	var needs := KvNeeds.new()
	var corner := {}                       ## the dry corner they used last: their candle stands there
	var sits := NAN                        ## their yaw while they sit in it
	var out_at := -1                       ## tick at which they fainted
	var signed_at := -1000
	var told := PackedByteArray()          ## this tick's bytes about them
	var told_at := -1
	var bot := {}
	var keeper: KvCaseKeeper               ## the player's case
	var asked := -1000
	var hinted := -INF                     ## s
	var unseen := false                    ## the brain hasn't said yet whom they blocked: nobody sees them, they see nobody
	var opening := false                   ## the brain is being asked for their case
	var waits := 0                         ## questions not answered yet
	var had := {}                          ## numbers of the cases they have seen

var lane := KvLane.new()
var _apart := {}                          ## "seat|seat" → true: one blocked the other. They never learn of each other
var _asks_blocks := false
var _again := false
var brain := Callable()                   ## KvBrain.ask; none: everybody plays practice cases, which are worth nothing
var ways: KvWays
var guests := {}                          ## seat → Guest
var people := KvLanePeople.all()
var names := {}
var _cases := KvPractice.new().cases.size()
var minute := 0.0
var tick := 0
var speed := 1.0
var air := KvNight.AIR                    ## tonight's weather
var bots := 0
var in_street := false                    ## tests: people begin outside, not in their room
var spent_us := 0                         ## work of all ticks so far
var worst_us := 0
var sent := 0                             ## bytes to phones
var _by_peer := {}
var _kept := {}                           ## ticket → {at, yaw, until}
var _wakes: Array[Vector3] = [START]
var _corners := []
var _stands := 0.0                        ## s left of the minute 3:17, which is on no clock


func _ready() -> void:
	Engine.max_physics_steps_per_frame = 30      # as in KvSurviveIsland (D-2016)
	name = "Island"
	lane.lamps = false
	lane.bare = true
	add_child(lane)
	ways = KvWays.of(lane.plan)
	for m: Dictionary in lane.plan.marks:
		if m.mark.kind == "dry":
			_wakes.append(Vector3(m.at[0], m.at[1], m.at[2]))
			_corners.append(KvCorner.of_mark(m))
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
	g.needs.coat = KvNight.COAT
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
		g.needs.restore(_kept[ticket].needs)
		g.corner = _kept[ticket].corner
	_kept.erase(ticket)
	if brain.is_valid() and ticket != "":
		g.unseen = true
		blocks()
	if g.keeper == null:
		open_case(g)
	elif g.keeper.practice is KvPractice:
		g.keeper.practice.another = _another.bind(g.seat)
	NetService.send_event(peer, {"type": "night", "seat": g.seat, "at": g.body.global_position, "yaw": g.body.rotation.y, "minute": minute, "tick": tick, "stands": _stands})
	print("ISLAND seat %d taken, %d here" % [g.seat, guests.size()])


func here() -> int:
	return guests.values().filter(func(g: Guest) -> bool: return g.peer != 0).size()


func _left(peer: int) -> void:
	if _by_peer.has(peer):
		_leave(_by_peer[peer])


func _leave(g: Guest) -> void:
	if g.ticket != "":
		_kept[g.ticket] = {"at": g.body.global_position, "yaw": g.body.rotation.y, "keeper": g.keeper, "had": g.had, "needs": g.needs.save(), "corner": g.corner, "until": tick + int(HOLDS_S * Engine.physics_ticks_per_second)}
	_by_peer.erase(g.peer)
	guests.erase(g.seat)
	for o: Guest in guests.values():
		o.knows.erase(g.seat)
		_apart.erase(_two(g, o))
	g.body.queue_free()


## Who may never see whom, for everybody with a ticket. Until the first answer a newcomer is seen by nobody.
func blocks() -> void:
	if _asks_blocks:
		_again = true
		return
	_asks_blocks = true
	var who: Array = guests.values().filter(func(g: Guest) -> bool: return g.ticket != "")
	var r: Dictionary = await brain.call("hub_blocks", {"token": NetService.match_token(), "tickets": who.map(func(g: Guest) -> String: return g.ticket)})
	_asks_blocks = false
	if not is_inside_tree():
		return
	if r.get("pairs") is Array:
		_apart = {}
		for p: Array in r.pairs:
			var a: Guest = who[int(p[0])]
			var b: Guest = who[int(p[1])]
			_apart[_two(a, b)] = true
			a.knows.erase(b.seat)
			b.knows.erase(a.seat)
		for g: Guest in who:
			g.unseen = false
	if _again:
		_again = false
		blocks()


static func _two(a: Guest, b: Guest) -> String:
	return "%d|%d" % [mini(a.seat, b.seat), maxi(a.seat, b.seat)]


## May these two meet at all?
func strangers(a: Guest, b: Guest) -> bool:
	return a.unseen or b.unseen or _apart.has(_two(a, b))


# ---------------------------------------------------------------- what phones send

func _packet(peer: int, data: PackedByteArray) -> void:
	var g: Guest = _by_peer.get(peer)
	if g == null:
		return
	var newest := g.ack if g.queue.is_empty() else g.queue[-1].tick
	for c in NetProtocol.decode_commands(data):
		if c.tick > newest and is_finite(c.yaw) and is_finite(c.pitch):
			c.buttons &= InputCommand.Flag.JUMP | InputCommand.Flag.CROUCH | InputCommand.Flag.SPRINT
			c.action = InputCommand.Action.PRONE if c.action == InputCommand.Action.PRONE else 0      # lying down is all there is
			g.queue.append(c)
			newest = c.tick
			g.heard = true
	while g.queue.size() > QUEUE:
		g.queue.pop_front()


func _event(peer: int, e: Dictionary) -> void:
	var g: Guest = _by_peer.get(peer)
	if g and e.get("type") == "wake" and e.get("at") is Vector3 and e.get("yaw") is float:
		wake(g, e.at, e.yaw)
	elif g and e.get("type") == "sign" and e.get("what") is String:
		show_sign(g, e.what)
	elif g and e.get("type") == "corner" and e.get("at") is Vector3 and e.get("sits") is bool:
		corner(g, e.at, e.sits)
	elif g and e.get("type") == "case" and e.get("n") is int and e.get("what") is String and e.get("p") is Dictionary:
		if g.waits >= WAITING:
			return
		g.waits += 1
		var r := await case(g, e.what, e.p)
		g.waits -= 1
		if _by_peer.get(peer) == g:                # still here
			NetService.send_event(peer, {"type": "case", "n": e.n, "r": r})


# ---------------------------------------------------------------- the body: warm, wet, and signs with the hands

## Twice a second, by the phone's own rule. Who is at 0 is carried to the nearest dry place.
func _feel(g: Guest) -> void:
	if g.out_at >= 0:
		return
	if not is_nan(g.sits) and g.body.horizontal_speed() > 0.5:
		g.sits = NAN
	var near := guests.values().filter(func(o: Guest) -> bool: return o != g and not strangers(g, o)).map(func(o: Guest) -> Vector3: return o.body.global_position)
	var place := KvAround.of(g.body, KvFire.fires() + ([] if g.corner.is_empty() else [KvCorner.candle(g.corner)]), near)
	g.needs.step(0.5 * (1.0 if is_nan(g.sits) else KvCorner.FAST), air, place, clampf(g.body.horizontal_speed() / KvPace.SPRINT, 0.0, 1.0))
	if g.needs.warmth <= 0.0:
		g.out_at = tick
		if g.peer:
			NetService.send_event(g.peer, {"type": "faint"})


func _carry(g: Guest) -> void:
	var best := START
	var from := g.body.global_position
	for at in _wakes:
		if from.distance_to(at) < from.distance_to(best):
			best = at
	g.out_at = -1
	g.sits = NAN
	g.needs.wake_up()
	g.body.stop_climbing()
	g.body.global_position = best + Vector3(0, 0.03, 0)
	g.body.velocity = Vector3.ZERO
	if g.peer:
		NetService.send_event(g.peer, {"type": "woke", "at": g.body.global_position})


## You sit where you say only when you stand there.
func corner(g: Guest, at: Vector3, sits: bool) -> bool:
	g.sits = NAN
	if not sits:
		return true
	for c: Dictionary in _corners:
		if at.is_finite() and at.distance_to(c.at) < 0.5 and g.body.global_position.distance_to(c.at) < maxf(c.wide, c.deep) * 0.5 + 1.0:
			g.corner = c
			g.sits = atan2(c.out.x, c.out.z) - PI
			return true
	return false


## Only those who may know of you see it. Returns the seats it went to.
func show_sign(g: Guest, what: String) -> Array:
	if what not in KvBody.SIGNS or tick - g.signed_at < SIGNS_EVERY or g.out_at >= 0:
		return []
	g.signed_at = tick
	var to := guests.values().filter(func(o: Guest) -> bool: return o != g and o.knows.has(g.seat))
	for o: Guest in to:
		if o.peer:
			NetService.send_event(o.peer, {"type": "sign", "seat": g.seat, "what": what})
	return to.map(func(o: Guest) -> int: return o.seat)


# ---------------------------------------------------------------- everybody's own case

## The brain's case of this player. Without a brain, a ticket or an answer: a practice case, so nobody stands in an empty night.
func open_case(g: Guest) -> void:
	if brain.is_valid() and g.ticket != "":
		g.opening = true
		var c := KvBrainCase.new(brain, g.ticket, NetService.match_token())
		var there := await c.open()
		g.opening = false
		if not is_inside_tree() or guests.get(g.seat) != g:
			return
		if there:
			g.keeper = KvCaseKeeper.new(c, lane, names)
			return
		print("ISLAND seat %d: no case from the brain, a practice one" % g.seat)
	deal(g)


func deal(g: Guest) -> void:
	var p := KvPractice.new(fresh(g))
	p.another = _another.bind(g.seat)
	g.keeper = KvCaseKeeper.new(p, lane, names)


## By number: a case that holds its own player would never be freed.
func _another(seat: int) -> int:
	return fresh(guests[seat])


## A case nobody here has now and this player hasn't had, as long as there are any. Never the one they just had.
func fresh(g: Guest) -> int:
	var all := range(_cases)
	var taken := guests.values().filter(func(o: Guest) -> bool: return o.keeper != null and o.keeper.practice is KvPractice).map(func(o: Guest) -> int: return o.keeper.practice.n)
	var free := all.filter(func(k: int) -> bool: return k not in taken and not g.had.has(k))
	if free.is_empty():
		free = all.filter(func(k: int) -> bool: return k not in taken)
	var n: int = free.pick_random()
	g.had[n] = true
	return n


## What a player does in their case. Only where they stand, and not faster than a hand can.
func case(g: Guest, what: String, p: Dictionary) -> Dictionary:
	while g.opening:
		await get_tree().process_frame
	if g.keeper == null:                       # they left meanwhile
		return {"lost": true}
	if what == "ask":
		return await g.keeper.ask(str(p.get("name", "")), p.get("payload") if p.get("payload") is Dictionary else {})
	if what == "hint":
		return hint(g, str(p.get("what", "")))
	if tick - g.asked < ASKS_EVERY:
		return {}
	g.asked = tick
	match what:
		"search":
			return await g.keeper.search(p.at) if p.get("at") is Vector3 and reaches(g, p.at) else {}
		"watch":
			return await g.keeper.watch() if reaches(g, KvPlaces.at(KvPlaces.ROOM, "c0", lane)) else {}
		"talk", "note":
			var who := str(p.get("who", ""))
			if not people.has(who):
				return {}
			var at: Vector2 = people[who].where(minute).at
			if Vector2(at.x - g.body.global_position.x, -at.y - g.body.global_position.z).length() > TALKS:
				return {}
			return await g.keeper.talk(who) if what == "talk" else await g.keeper.note(who)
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
	if brain.is_valid() and tick % (BLOCKS_S * Engine.physics_ticks_per_second) == 0 or tick % 150 == 0 and guests.values().any(func(g: Guest) -> bool: return g.unseen):
		blocks()
	for g: Guest in guests.values():
		if not g.bot.is_empty():
			_bot(g)
		_apply(g, dt)
		if (tick + g.seat) % 15 == 0 and g.heard and g.bot.is_empty():
			_feel(g)
		if g.out_at >= 0 and tick - g.out_at >= FAINTS:
			_carry(g)
	for g: Guest in guests.values():
		if (tick + g.seat) % LOOK_EVERY == 0:
			look_around(g)
		if g.peer != 0 and (tick + g.seat) % KvWire.EVERY == 0:
			var others := []
			for s: int in g.knows:
				others.append(_person(guests[s]))
			var data := KvWire.encode(tick, g.ack, minute, g.body, others, g.needs)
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


func _person(g: Guest) -> PackedByteArray:
	if g.told_at != tick:
		g.told_at = tick
		g.told = KvWire.person({"seat": g.seat, "body": g.body, "needs": g.needs, "sits": g.sits})
	return g.told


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
			g.halt.stand(g.body, g.last.yaw, dt)  # not counted as done: their next steps would be thrown away as old ones
		return
	g.dry = 0
	g.halt.over(g.body)
	_do(g, g.queue.pop_front(), dt)
	g.least = mini(g.least, g.queue.size())
	if g.queue.size() > KvGuest.FEW and g.owed > 0:
		g.owed -= 1
		_do(g, g.queue.pop_front(), dt)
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
		if o != g and g.knows.get(o.seat, 0) - tick < KEEPS - LOOK_EVERY - 2 and may_know(g, o, from):      # who is known is looked for half as often
			g.knows[o.seat] = tick + KEEPS


func may_know(g: Guest, o: Guest, from: PackedVector3Array) -> bool:
	if strangers(g, o):
		return false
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
