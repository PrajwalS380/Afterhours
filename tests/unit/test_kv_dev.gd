extends "res://tests/test_case.gd"
## Dev runs past when the clocks cry out, and brings the note to whoever never got it (D-1780).


func _night() -> KvNight:
	await get_tree().process_frame
	KvWake.wanted = false
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner_dev.json"
	n.case.book.file = "user://test_kv_dev.json"
	n.home.file = "user://test_kv_dev_home.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	n.dev.set_process(false)
	n.offers.set_process(false)
	return n


func _run(d: KvDev, s: float, until := "-") -> void:
	for i in int(s * 30.0):
		if d.state == until:
			return
		d._process(1.0 / 30.0)


func test_past_you_and_on() -> void:
	var n: KvNight = await _night()
	var d := n.dev
	n.ticks.cried = true
	d._process(0.03)
	assert_eq(d.state, "", "not while you're up in your room")
	n.walker.place(Vector3(40.0, n.lane.plan.street(40.0) + 0.05, 0.0), 0.0)
	n.walker.eye.yaw = -PI / 2
	await get_tree().process_frame
	await get_tree().process_frame
	d._process(0.03)
	assert_eq(d.state, "passes")
	assert_true(not n.walker.eye.is_position_in_frustum(d._at + Vector3.UP), "from behind you")
	var nearest := INF
	for i in 400:
		d._process(1.0 / 30.0)
		if d.state == "":
			break
		nearest = minf(nearest, Vector2(d._at.x - 40.0, d._at.z).length())
		assert_true(absf(d._at.z) <= KvDev.HALF_LANE + 0.01 and absf(d._at.y - n.lane.plan.street(d._at.x)) < 0.35, "on the stones, off the walls")
	assert_between(nearest, 0.7, 1.4, "past you, not through you")
	assert_true(d._said and n.case.say.signs == ["clocks", "come"], "he says it running")
	assert_eq(d.state, "", "and he's gone")
	assert_true(not d._papers.visible and d.figure == null)
	d._process(0.03)
	assert_eq(d.state, "", "once a night")
	n.free()


func test_nobody_is_stuck_without_the_note() -> void:
	var n: KvNight = await _night()
	var d := n.dev
	n.case.carried = n.case.where.keys()[0] if n.case.carried == "" else n.case.carried
	var what: String = n.case.carried
	n.walker.place(Vector3(40.0, n.lane.plan.street(40.0) + 0.05, 0.0), 0.0)
	n.minute = KvDev.NOTE_FROM - 1.0
	d._process(0.03)
	assert_eq(d.state, "", "first the fire")
	n.minute = KvDev.NOTE_FROM + 0.1
	d._process(0.03)
	assert_eq(d.state, "comes")
	_run(d, 12.0, "offers")
	assert_eq(d.state, "offers", "he stands before you")
	_run(d, 1.0)
	assert_true(d._note.visible and d._at.distance_to(n.walker.body.global_position) < 3.0)
	assert_eq(d.options().size(), 1)
	_run(d, KvDev.WAITS_S)
	assert_eq(d.state, "passes", "you didn't want it: he runs on")
	_run(d, 12.0, "")
	assert_eq(d.state, "")
	d._process(0.03)
	assert_eq(d.state, "", "not at once again")
	n.minute = d._again + 0.1
	d._process(0.03)
	_run(d, 12.0, "offers")
	d.buy()
	assert_true(n.case.book.has_clue(what) and n.case.carried == "" and d.sold, "yours")
	_run(d, 12.0, "")
	n.minute += 10.0
	d._process(0.03)
	assert_eq(d.state, "", "sold is sold")
	n.free()
