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
	var data := KvWire.encode(700, 650, 12.5, a.body, [{"seat": b.seat, "body": b.body}])
	assert_eq(data.size(), 52, "43 bytes and 9 for each other person")
	var s := KvWire.decode(data)
	assert_eq([s.tick, s.ack], [700, 650], "ticks")
	assert_true(s.at.is_equal_approx(a.body.global_position) and s.v.is_equal_approx(a.body.velocity), "yourself exactly")
	var o: Dictionary = s.others[b.seat]
	assert_true(o.at.distance_to(b.body.global_position) < 0.01, "others to the centimetre")
	assert_true(absf(angle_difference(o.yaw, -2.0)) < 0.02 and absf(o.tired - 0.7) < 0.08, "turned and tired")
	for n in [0, 1, 20, 51]:
		assert_eq(KvWire.decode(data.slice(0, n)), {}, "cut to %d bytes" % n)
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
	assert_true(way > 8.0 and way < 3.4 * 4.0 + 0.1, "4 s of running: %.1f m" % way)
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
