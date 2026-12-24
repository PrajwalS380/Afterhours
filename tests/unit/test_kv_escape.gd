extends "res://tests/test_case.gd"
## After the stranger: steps, the window, the ledge, somebody on the ledge behind you. It always ends, whatever you do.


func _night() -> KvNight:
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_escape.json"
	get_tree().root.add_child(n)
	return n


func _run(e: KvEscape, s: float) -> void:
	for i in int(s / 0.05):
		e._process(0.05)


func test_out_of_the_window_and_someone_looks_after_you() -> void:
	await get_tree().process_frame
	KvWake.wanted = false
	var n := _night()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var e := n.escape
	var how := []
	e.ended.connect(func(h: String) -> void: how.append(h))
	n.doorway.done = false
	n.doorway.start()
	n.doorway._stop()
	assert_eq(e.state, "steps", "the stranger was here")
	e.set_process(false)
	_run(e, KvEscape.BANG_S + 0.5)
	assert_true(e._cold.visible and e._hall.visible, "light at the window, light on the stairs")
	assert_eq(n.lane.lights._places(), KvLamps.SHARES[KvHouse.level] - 2, "two lamps of the lane make room for them")
	assert_true(not n.offers.on or e.is_on())
	n.walker.place(Vector3(18.95, 12.4, -4.95), 0.0)      # and now really climb out
	for i in 20:
		await get_tree().physics_frame
	assert_eq(n.walker._way.get("what", ""), "window", "the window can be climbed through")
	n.walker.leap()
	for i in 90:
		await get_tree().physics_frame
		e._process(1.0 / 30.0)
	assert_eq(e.state, "ledge")
	assert_true(e.on_ledge(), "you stand on the ledge: %s" % n.walker.body.global_position)
	n.walker.eye.yaw = -PI / 2
	n.walker.screen.move = Vector2(0, 0.6)
	var lowest := INF
	for i in 200:
		await get_tree().physics_frame
		e._process(1.0 / 30.0)
		lowest = minf(lowest, n.walker.body.global_position.y)
		if e.state == "wing":
			break
	assert_true(e.slipped, "one foot slipped")
	assert_true(lowest > 11.4, "but nobody falls")
	assert_eq(e.state, "wing")
	assert_true(e.figure != null and e._behind.visible, "somebody stands where you stood")
	n.walker.screen.move = Vector2.ZERO
	n.walker.place(Vector3(23.6, 12.1, -8.2), 0.0)
	n.walker.eye.yaw = atan2(23.6 - 20.35, -8.2 + 5.66)      # look back at it
	for i in 60:
		await get_tree().physics_frame
		await get_tree().process_frame
		e._process(1.0 / 30.0)
	assert_eq(e.state, "dark", "seen: and the light goes out")
	_run(e, KvEscape.DARK_S + 2.0)
	assert_eq(how, ["seen"])
	assert_true(e.figure == null and n.lane.bulb > 0.5 and not e.is_on())
	n.free()


func test_who_stays_is_left_alone() -> void:
	await get_tree().process_frame
	var n := _night()
	await get_tree().physics_frame
	var e := n.escape
	var how := []
	e.ended.connect(func(h: String) -> void: how.append(h))
	e.set_process(false)
	e.start()
	_run(e, KvEscape.HERE_S + KvEscape.WAITS_S + 12.0)
	assert_eq(how, ["stayed"], "they went down again")
	assert_true(not e._hall.visible and not e._cold.visible)
	e.start()
	_run(e, 3.0)
	n.walker.place(Vector3(16.0, 12.4, -3.0), 0.0)
	_run(e, 0.2)
	assert_eq(how, ["stayed"], "out by the door: nobody is there")
	assert_eq(e.state, "stairs")
	assert_true(e._prints != null and n.lane.lights.power("house/N3") == 0.0, "wet feet, and the house is dark")
	_run(e, 3.0)
	assert_between(n.walker.body.global_position.y - e._low, KvEscape.AHEAD - 0.1, KvEscape.AHEAD + 0.1, "the light waits one turn below, it wants you to come")
	var ground: float = n.lane.plan.plot("N3").floor
	n.walker.place(Vector3(16.9, ground + 0.05, -2.4), 0.0)
	_run(e, 5.0)
	assert_eq(how, ["stayed", "door"], "out by the back door")
	assert_true(n.lane.lights.power("house/N3") == 1.0 and not e._hall.visible, "the lamps are back")
	e.new_night()
	assert_true(e._prints == null, "dry again")
	n.walker.place(KvNight.START, 0.0)
	e.start()
	_run(e, 3.0)
	n.walker.place(Vector3(16.0, 12.4, -3.0), 0.0)
	_run(e, 0.2)
	n.walker.place(KvNight.START, 0.0)
	_run(e, 6.0)
	assert_eq(how, ["stayed", "door", "stayed"], "back in your room: it's over too")
	n.free()
