extends "res://tests/test_case.gd"
## The room itself shows the third board (chapter 44, D-1779): hollow under a foot, a mouse, a leak. Never a word.


func _night() -> KvNight:
	await get_tree().process_frame
	KvWake.wanted = false
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner_calls.json"
	n.case.book.file = "user://test_kv_calls.json"
	n.home.file = "user://test_kv_calls_home.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	return n


func test_a_mouse_knows_where() -> void:
	var n: KvNight = await _night()
	var c := n.calls
	c.set_process(false)
	assert_true(c.calls(), "nobody has looked yet")
	c.t = KvBoardCalls.MOUSE_AT[0] - 0.01
	c._process(0.02)
	assert_true(c.runs >= 0.0 and c.mouse.visible, "it comes out")
	for i in 40:
		c._process(1.0 / 30.0)
	assert_true(c._listens > 0.0 and c._listens < KvBoardCalls.LISTENS_S, "it stops")
	assert_true(n.lane.room.on_loose(c.mouse.global_position), "on the loose board")
	for i in 120:
		c._process(1.0 / 30.0)
	assert_true(c.runs < 0.0 and not c.mouse.visible, "gone behind the bucket")
	assert_true(n.lane.room.holds(n.lane.room.to_global(KvBoardCalls.WAY[-1])), "never through a wall")
	c.runs = c._stop_at()
	c._listens = 0.5
	c.mouse.position = KvBoardCalls.WAY[KvBoardCalls.STOPS_AT]
	c.mouse.visible = true
	n.walker.place(n.lane.room.to_global(Vector3(6.02, 0.03, -1.3)), 0.0)
	c._process(0.03)
	assert_eq(c._listens, KvBoardCalls.LISTENS_S, "you came near: it runs")
	n.free()


func test_then_the_roof_leaks_until_you_look() -> void:
	var n: KvNight = await _night()
	var c := n.calls
	c.set_process(false)
	c.t = KvBoardCalls.DRIPS_S
	c._came = 2
	for i in 200:
		c._process(1.0 / 30.0)
	assert_between(c.drops, 4, 6)
	assert_true(c._wet.visible and n.lane.room.on_loose(c._wet.global_position), "wet, there")
	assert_true(c._wet.global_position.distance_to(KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)) < 0.02)
	n.case.find("c0", "")
	await get_tree().process_frame
	c._falls = -1.0
	var was := c.drops
	for i in 90:
		c._process(1.0 / 30.0)
	assert_true(not c.calls() and c.drops == was, "you know now")
	c.new_night()
	assert_true(c.t == 0.0 and not c._wet.visible)
	n.free()


func test_it_sounds_hollow() -> void:
	var n: KvNight = await _night()
	n.lane.room.creaked.emit(Vector3.ZERO, 1.0)
	assert_true(n.calls._voice.stream == KvBoardCalls._bank.hollow)
	assert_true(KvBoardCalls._bank.hollow.data.size() > 1000)
	n.free()


func test_then_the_watch_grows_warm() -> void:
	var n: KvNight = await _night()
	var c := n.calls
	c.set_process(false)
	c._came = 9
	c.t = KvBoardCalls.WARMS_S - 1.0
	c._process(0.03)
	assert_true(not c._light.visible, "first the mouse and the rain")
	for i in 400:
		c._process(1.0 / 30.0)
	assert_true(c.warm > 0.15 and c.beats > 5 and c._seam.visible, "light in the gaps, and it beats")
	assert_eq(n.lane.room.opened, 0.0, "it still lies there")
	c.t = KvBoardCalls.LIFTS_S
	var most := 0.0
	for i in 200:
		c._process(1.0 / 30.0)
		most = maxf(most, n.lane.room.opened)
	assert_between(most, 0.05, 0.14, "the board lifts a finger's width")
	n.case.find("c0", "")
	c._process(0.03)
	assert_eq(n.lane.room.opened, 1.0, "you opened it, open it stays")
	for i in 60:
		c._process(1.0 / 30.0)
	assert_true(c.warm < 0.05, "calm again")
	n.case.say.text = ""
	n.case.say.forget()
	for i in 760:
		c._process(1.0 / 30.0)
	assert_true(c.warm > 0.5 and c.waited > 20.0, "it wants to be held")
	assert_eq(n.case.say.signs, ["watch"], "Meera says so once more")
	n.case.seen_past = true
	for i in 60:
		c._process(1.0 / 30.0)
	assert_true(c.warm == 0.0 and not c._light.visible and not c._halo.visible)
	n.free()
