extends "res://tests/test_case.gd"
## A shared night without a network: the packets, who may know of whom, and that nobody gets more than time allows.


func _island() -> KvIsland:
	await get_tree().process_frame
	var i := KvIsland.new()
	i.in_street = true
	get_tree().root.add_child(i)
	i.set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	return i


func _put(i: KvIsland, g: KvIsland.Guest, x: float, z: float, y := INF) -> void:
	g.body.global_position = Vector3(x, i.lane.plan.street(x) + 0.05 if y == INF else y, z)


func test_a_snapshot_arrives_as_it_was_sent() -> void:
	var i: KvIsland = await _island()
	var a := i._seat(0, "")
	var b := i._seat(0, "")
	_put(i, a, 30.123, 0.4)
	_put(i, b, 41.456, -0.7)
	b.body.rotation.y = -2.0
	b.body.pace.breath = 0.3
	a.body.velocity = Vector3(1.5, 0, -0.25)
	a.needs.warmth = 61.3
	b.needs.warmth = 15.0
	b.needs.wet = 80.0
	var data := KvWire.encode(700, 650, 12.5, a.body, [{"seat": b.seat, "body": b.body, "needs": b.needs}], a.needs)
	assert_eq(data.size(), 57, "47 bytes and 10 for each other person")
	var s := KvWire.decode(data)
	assert_eq([s.tick, s.ack], [700, 650], "ticks")
	assert_true(s.at.is_equal_approx(a.body.global_position) and s.v.is_equal_approx(a.body.velocity), "yourself exactly")
	var o: Dictionary = s.others[b.seat]
	assert_true(o.at.distance_to(b.body.global_position) < 0.01, "others to the centimetre")
	assert_true(absf(angle_difference(o.yaw, -2.0)) < 0.02 and absf(o.tired - 0.7) < 0.08, "turned and tired")
	assert_true(absf(s.warmth - 61.3) < 0.01 and s.wet < 0.01, "how warm you are")
	assert_true(o.cold > 0.9 and absf(o.wet - 0.8) < 0.05 and not o.sits, "others look cold and wet, but nobody gets their numbers")
	data = KvWire.encode(700, 650, 12.5, a.body, [{"seat": b.seat, "body": b.body, "sits": 1.0}], a.needs)
	o = KvWire.decode(data).others[b.seat]
	assert_true(o.sits and absf(o.yaw - 1.0) < 0.02 and o.stance == 0, "sitting, turned out of the corner")
	for n in [0, 1, 20, 56]:
		assert_eq(KvWire.decode(data.slice(0, n)), {}, "cut to %d bytes" % n)
	i.free()


## A phone that begins to go over something later than the server is put right once, not until it lands (D-1824).
func test_a_way_over_travels_whole() -> void:
	var i: KvIsland = await _island()
	var a := i._seat(0, "")
	var b := i._seat(0, "")
	_put(i, a, 30, 0)
	_put(i, b, 30, 0)
	var at := a.body.global_position
	a.body._mantle_path = PackedVector3Array([at, at + Vector3.UP, at + Vector3(1, 1, 0), at + Vector3(2, 0, 0)])
	a.body._mantle_exit = Vector3(1.5, 0, 0)
	a.body.way_now = "over"
	for n in 5:
		a.body._mantle_tick(1.0 / 30.0)
	var data := KvWire.encode(700, 650, 12.5, a.body, [{"seat": b.seat, "body": b.body}], a.needs)
	var s := KvWire.decode(data)
	assert_eq(s.doing, KvWire.Doing.OVER)
	assert_true(s.others.has(b.seat), "the others are still there")
	b.body.global_position = s.at
	KvWire.take_way(b.body, s.way)
	var worst := 0.0
	for n in 60:
		for g: KvIsland.Guest in [a, b]:
			if g.body.is_mantling():
				g.body._mantle_tick(1.0 / 30.0)
		worst = maxf(worst, a.body.global_position.distance_to(b.body.global_position))
	assert_true(worst < 0.001 and not b.body.is_mantling(), "the same way to the end: %.3f m apart" % worst)
	assert_true(b.body.velocity.is_equal_approx(a.body.velocity), "and off it as fast")
	for n in range(0, data.size(), 7):
		assert_eq(KvWire.decode(data.slice(0, n)), {}, "cut to %d bytes" % n)
	assert_eq(KvWire.decode(data + PackedByteArray([0, 0, 0, 0])), {}, "too long")
	KvWire.take_way(b.body, [])
	assert_true(not b.body.is_climbing() and not b.body.is_mantling())
	i.free()


func test_only_people_you_could_see_or_hear() -> void:
	var i: KvIsland = await _island()
	var a := i._seat(0, "")
	var b := i._seat(0, "")
	var know := func() -> bool:
		await get_tree().physics_frame
		return i.may_know(a, b, i._eyes(a))
	_put(i, a, 30, 0)
	_put(i, b, 55, 0)
	assert_true(await know.call(), "25 m down the open lane")
	b.body.global_position = KvIsland.START
	assert_false(await know.call(), "in a room upstairs, 16 m away")
	a.body.global_position = KvIsland.START + Vector3(1.0, 0, 0)
	assert_true(await know.call(), "beside you")
	_put(i, a, 19, 0)
	assert_true(a.body.global_position.distance_to(b.body.global_position) < KvIsland.HEARS + 1.0, "near, through a wall")
	i.free()


func test_never_more_commands_than_time() -> void:
	var i: KvIsland = await _island()
	var g := i._seat(0, "")
	g.peer = 5                                # not a bot. Nothing is sent: this test drives _apply itself
	i._by_peer[5] = g
	_put(i, g, 30, 0)
	var from := g.body.global_position.x
	var n := 0
	for k in 120:                             # a cheat sends three times as many commands as there is time
		for j in 3:
			n += 1
			var c := InputCommand.new()
			c.tick = n
			c.yaw = -PI / 2
			c.move = Vector2(0, 1)
			i._packet(5, NetProtocol.encode_commands([c]))
		i.tick += 1
		i._apply(g, 1.0 / 30.0)
		await get_tree().physics_frame
	var way := g.body.global_position.x - from
	assert_true(way > 8.0 and way < KvPace.STICK[-1][1] * 4.0 + 0.1, "4 s of running: %.1f m" % way)
	i.free()


## As in the survival night (D-2016): a bunch that comes late is walked, all of it, two steps in a tick.
func test_late_steps_are_caught_up() -> void:
	var i: KvIsland = await _island()
	var g := i._seat(0, "")
	g.peer = 5
	i._by_peer[5] = g
	_put(i, g, 30, 0)
	var sent := 0
	var done := 0
	for k in range(1, 91):
		while (k <= 30 or k > 45) and sent < k:
			sent += 1
			var c := InputCommand.new()
			c.tick = sent
			c.yaw = -PI / 2
			c.move = Vector2(0, 1)
			i._packet(5, NetProtocol.encode_commands([c]))
		var was := g.ack
		i.tick += 1
		i._apply(g, 1.0 / 30.0)
		assert_true(g.ack - was <= 2 and g.ack <= k, "two at most, never ahead")
		done += 1 if g.ack == was + 1 else 2 if g.ack == was + 2 else 0
		await get_tree().physics_frame
	assert_eq(g.ack, done, "none left out")
	assert_true(90 - g.ack <= KvGuest.FEW + 1, "caught up: %d behind" % (90 - g.ack))
	i.free()


func test_a_lost_line_stands_and_loses_nothing() -> void:
	var i: KvIsland = await _island()
	var g := i._seat(0, "ticket-a")
	g.peer = 5
	i._by_peer[5] = g
	_put(i, g, 30, 0)
	var c := InputCommand.new()
	c.tick = 1
	c.yaw = -PI / 2
	c.move = Vector2(0, 1)
	i._packet(5, NetProtocol.encode_commands([c]))
	for k in 60:
		i._apply(g, 1.0 / 30.0)
		await get_tree().physics_frame
	assert_true(g.body.horizontal_speed() < 0.1, "stands")
	var at := g.body.global_position
	i._left(5)
	assert_eq(i.guests.size(), 0, "gone")
	assert_true(i._kept["ticket-a"].at.is_equal_approx(at), "the place is kept")
	i.free()


func test_you_wake_only_where_people_wake() -> void:
	var i: KvIsland = await _island()
	var g := i._seat(0, "")
	i.tick = 3000
	_put(i, g, 60, 0)
	assert_false(i.wake(g, Vector3(100, 20, 0), 0.0), "not on a roof of your choice")
	assert_true(i.wake(g, KvIsland.START, 0.0), "in your room")
	assert_false(i.wake(g, i._wakes[-1], 0.0), "not again at once")
	i.free()


func test_others_glide_between_two_places() -> void:
	var list := [{"tick": 10, "at": Vector3.ZERO, "yaw": 3.0, "doing": 0}, {"tick": 12, "at": Vector3(0.2, 0, 0), "yaw": -3.0, "doing": 0}]
	var s := KvOther.between(list, 11.0)
	assert_true(s.at.is_equal_approx(Vector3(0.1, 0, 0)), "in the middle")
	assert_true(absf(s.v.x - 0.1 * Engine.physics_ticks_per_second) < 0.01, "as fast as they went")
	assert_true(absf(absf(s.yaw) - PI) < 0.01, "turning the short way")
	assert_eq(KvOther.between(list, 30.0).v, Vector3.ZERO, "no news: they stand, they don't run on")


func test_the_server_knows_how_warm_you_are() -> void:
	var i: KvIsland = await _island()
	var g := i._seat(0, "")
	_put(i, g, 60, 0)
	await get_tree().physics_frame
	for k in 60:
		i._feel(g)
	assert_true(g.needs.wet > 3.0, "half a minute in the rain: %.1f" % g.needs.wet)
	var c: Dictionary = i._corners[0]
	assert_false(i.corner(g, c.at, true), "you don't sit where you aren't")
	g.body.global_position = c.at + Vector3(0, 0.03, 0)
	assert_true(i.corner(g, c.at, true) and not is_nan(g.sits), "there you do")
	await get_tree().physics_frame
	g.needs.warmth = 40.0
	for k in 30:
		i._feel(g)
	assert_true(g.needs.warmth > 42.0, "the candle warms: %.1f" % g.needs.warmth)
	assert_false(i.corner(g, Vector3(NAN, 0, 0), true), "a broken number")
	i.free()


func test_somebody_beside_you_warms_you() -> void:
	var i: KvIsland = await _island()
	var a := i._seat(0, "")
	var b := i._seat(0, "")
	_put(i, a, 40, 0)
	_put(i, b, 60, 0)
	await get_tree().physics_frame
	a.needs.warmth = 50.0
	i._feel(a)
	var alone := 50.0 - a.needs.warmth
	_put(i, b, 40.8, 0)
	a.needs.warmth = 50.0
	i._feel(a)
	assert_true(50.0 - a.needs.warmth < alone - 0.02, "less is lost beside a friend")
	i.free()


func test_who_faints_wakes_in_the_nearest_dry_place() -> void:
	var i: KvIsland = await _island()
	var g := i._seat(0, "")
	_put(i, g, 60, 0)
	await get_tree().physics_frame
	g.heard = true
	i.air = {"temperature": -5.0, "wind": 8.0, "rain": 1.0}
	g.needs.warmth = 0.001
	i._feel(g)
	assert_true(g.out_at >= 0, "out")
	assert_eq(i.show_sign(g, "wave"), [], "and no hand moves")
	var from := g.body.global_position
	i._carry(g)
	assert_true(i._wakes.all(func(p: Vector3) -> bool: return from.distance_to(g.body.global_position) <= from.distance_to(p) + 0.05), "the nearest")
	assert_eq([g.needs.warmth, g.out_at], [40.0, -1], "awake again")
	i.free()


func test_signs_go_only_to_those_who_can_see() -> void:
	var i: KvIsland = await _island()
	var a := i._seat(0, "")
	var b := i._seat(0, "")
	var c := i._seat(0, "")
	_put(i, a, 30, 0)
	_put(i, b, 34, 0)
	c.body.global_position = KvIsland.START
	await get_tree().physics_frame
	i.look_around(b)
	i.look_around(c)
	i.tick = 100
	assert_eq(i.show_sign(a, "wave"), [b.seat], "the one in the lane, not the one in the room")
	assert_eq(i.show_sign(a, "come"), [], "not two at once")
	i.tick = 200
	assert_eq(i.show_sign(a, "something else"), [], "only signs that exist")
	assert_eq(i.show_sign(a, "come"), [b.seat], "a moment later")
	i.free()


func test_a_sign_ends_by_itself() -> void:
	var b := KvBody.new()
	get_tree().root.add_child(b)
	for s: String in KvBody.SIGNS:
		b.gesture(s)
		for k in 30:
			b.move(1.0 / 30.0, Vector3.ZERO, 0.0, Vector3.ZERO)
		assert_true(float(b.get(s)) > 0.95, s + " is seen")
		for k in 200:
			b.move(1.0 / 30.0, Vector3.ZERO, 0.0, Vector3.ZERO)
		assert_eq(float(b.get(s)), 0.0, s + " is over")
		assert_true(KvSigns.LINES.has(s) and KvSigns.word(s) != "", "a drawing and a word")
	b.free()


func test_who_blocked_whom_never_meets() -> void:
	var i: KvIsland = await _island()
	var said := {"pairs": [[0, 1]]}
	var down := [true]
	i.brain = func(what: String, p: Dictionary) -> Dictionary:
		await get_tree().process_frame
		assert_eq([what, p.tickets.size()], ["hub_blocks", 3], "everybody with a ticket is asked for")
		return {"lost": true} if down[0] else said
	var all := []
	for k in 3:
		var g := i._seat(0, "t%d" % k)
		g.unseen = true
		_put(i, g, 40.0 + k * 0.5, 0)
		all.append(g)
	await get_tree().physics_frame
	var meet := func(a: int, b: int) -> bool: return i.may_know(all[a], all[b], i._eyes(all[a]))
	await i.blocks()
	assert_false(meet.call(0, 2) or meet.call(2, 0), "no answer yet: nobody sees anybody new")
	down[0] = false
	await i.blocks()
	assert_true(meet.call(0, 2) and meet.call(2, 1), "the others meet")
	assert_false(meet.call(0, 1) or meet.call(1, 0), "these two never")
	i.look_around(all[0])
	i.look_around(all[1])
	i.look_around(all[2])
	i.tick = 100
	assert_eq(i.show_sign(all[0], "wave"), [all[2].seat], "no sign either")
	i._leave(all[1])
	var next := i._seat(0, "t9")
	_put(i, next, 40.6, 0)
	await get_tree().physics_frame
	assert_true(i.may_know(all[0], next, i._eyes(all[0])), "the next one on that seat is somebody else")
	i.free()


## Twelve phones on bad lines, one of them silent for the last two seconds before it: 3:17 begins at the same tick on all.
func test_317_begins_at_the_same_tick_for_all() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	var links: Array[KvLink] = []
	var began := {}
	for i in 12:
		links.append(KvLink.new())
		links[i].on = true
	var minute := 26.9
	var begins := -1
	for tick in range(5000, 5000 + 400):
		if minute < KvNight.THREE_17:
			minute += 1.0 / 1800.0
			if minute >= KvNight.THREE_17:
				begins = tick
		for i in 12:
			links[i].now += 1
			if tick % 2 == 0 and rng.randf() > 0.05 * i and not (i == 11 and minute > 26.96):
				links[i].minute = PackedFloat32Array([minute])[0]                # as it comes over the line
				links[i]._tell_317(tick)
			if links[i].since_317() >= 0.0 and not began.has(i):
				began[i] = links[i].first_317
	assert_eq(began.size(), 12, "all have it")
	for i: int in began:
		assert_true(absi(began[i] - begins) <= 1, "phone %d: %d, server %d" % [i, began[i], begins])
	for l in links:
		l.free()


func test_317_for_somebody_who_comes_in_the_middle() -> void:
	var l := KvLink.new()
	l.on = true
	assert_true(l.since_317() < 0.0, "nobody told it yet")
	l._event(1, {"type": "full"})
	l.now = 9000
	l.minute = KvNight.THREE_17
	l.first_317 = 9000 - 600                 # as from "stands": 40.0
	assert_near(l.since_317(), 20.0, 0.01)
	l._tell_317(9001)
	assert_near(l.since_317(), 20.03, 0.02, "a snapshot during it doesn't move it")
	l.free()


func test_the_whole_big_island_fits_a_packet() -> void:
	for at: Vector3 in [Vector3(-110, -4, 380), Vector3(0, 0, 0), Vector3(603.4, 21.7, -319.2), Vector3(690, 60, -400)]:
		var b := StreamPeerBuffer.new()
		KvWire.put_at(b, at)
		assert_eq(b.get_size(), 6, "no longer than before")
		b.seek(0)
		assert_near(KvWire.at_in(b).distance_to(at), 0.0, 0.012, "%s comes back" % at)
