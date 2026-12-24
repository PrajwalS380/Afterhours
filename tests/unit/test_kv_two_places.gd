extends "res://tests/test_case.gd"
## The telephone on the stairs and the sixty clocks (chapter 44, 18:00, D-1774).


func _night() -> KvNight:
	await get_tree().process_frame
	KvWake.wanted = false
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner_two.json"
	n.case.book.file = "user://test_kv_two.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	n.corner.mine = ""
	n.offers.on = false
	n.minute = 1.0
	KvCall._bank = {"bell": KvCall.make_bell(), "line": KvOffers.make("whistle")}
	return n


func test_it_rings_you_lift_you_go() -> void:
	var n: KvNight = await _night()
	var floor_y: float = n.lane.plan.plot("N3").floor
	n.minute = 7.0                                       # she's at the flowers
	n.walker.place(Vector3(24.0, n.lane.plan.street(24.0) + 0.05, 0.0), 0.0)
	await get_tree().physics_frame
	assert_true(not n.ring._would_ring(), "not before your first clue hangs")
	n.case.find(n.case.carried, "")
	n.case.close_page()
	n.case.book.pin(n.case.book.clues[0].id, Vector2(0.4, 0.4))
	n.folk.minute = 7.0
	assert_true(n.ring._would_ring(), "then it does, when you pass")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(n.ring.state, "rings")
	n.walker.place(Vector3(16.9, floor_y + 0.05, -2.95), -PI / 2)
	await get_tree().physics_frame
	assert_true(KvHand.score(n.ring.options()[0], n.walker.body.global_position + Vector3.UP * 1.6, Vector3.RIGHT) < INF, "the button is there")
	n.walker.screen.hand.done.emit(n.ring.options()[0])
	for i in 40:
		await get_tree().process_frame
	assert_eq(n.ring.state, "talks")
	assert_true(n.walker.look.phone > 0.9 and n.lane.telephone.handset.get_meta("lifted"), "it's in your hand, not on the cradle")
	var at := n.walker.look.at_ear().origin
	assert_true(at.distance_to(n.walker.look.bone_at("head")) < 0.2, "at your ear")
	assert_true(at.distance_to(n.walker.look.bone_at("wrist_R")) < 0.16, "and in your hand: %.2f" % at.distance_to(n.walker.look.bone_at("wrist_R")))
	n.walker.place(Vector3(20.0, n.lane.plan.street(20.0) + 0.05, 0.0), 0.0)
	for i in 40:
		await get_tree().process_frame
	assert_eq(n.ring.state, "", "whoever goes hangs up")
	assert_true(not n.lane.telephone.handset.get_meta("lifted") and n.sound.hush < 0.01, "all is as before")
	assert_true(not n.ring._would_ring(), "once a night is enough")
	n.free()


func test_she_holds_it_in_her_minutes() -> void:
	var n: KvNight = await _night()
	n.walker.place(Vector3(20.0, n.lane.plan.street(20.0) + 0.05, 0.0), 0.0)
	n.minute = 12.0
	for i in 60:
		await get_tree().process_frame
	assert_true(n.folk.bodies.has("dsouza"), "she's near")
	assert_true(n.ring._holder == n.folk.bodies.dsouza, "Mrs D'Souza telephones")
	assert_true(not n.ring._would_ring(), "it can't ring while she speaks")
	n.free()


func test_the_clock_that_stands() -> void:
	var n: KvNight = await _night()
	n.minute = 5.0
	n.folk.minute = 5.0
	var c := n.lane.clocks
	var w := c.place(c.wrong)
	var stand := Vector3(w.x, c.position.y + 0.05, w.z + 1.0)
	n.walker.place(stand, 0.0)
	for i in 4:
		await get_tree().process_frame
	assert_eq(c.shows(c.wrong), [3, 16])
	assert_eq(n.ticks.options().size(), 1)
	assert_true(KvHand.score(n.ticks.options()[0], stand + Vector3.UP * 1.6, Vector3.FORWARD) < INF, "from where you can stand")
	n.walker.screen.hand.done.emit(n.ticks.options()[0])
	for i in 45:
		await get_tree().process_frame
	assert_true(n.sound.hush > 0.8, "the others hold their breath")
	n.ticks.listening = KvTicks.ONE_TICK_S
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(n.ticks._ticked, "one tick")
	n.ticks.listening = KvTicks.LISTENS_S
	for i in 45:
		await get_tree().process_frame
	assert_true(n.sound.hush < 0.01 and n.ticks.listening < 0.0)
	assert_eq(c.shows(c.wrong), [3, 16], "it still stands")
	n.free()


func test_their_sounds() -> void:
	assert_between(KvTicks.make_loop().get_length(), 5.9, 6.1)
	assert_between(KvCall.make_bell().get_length(), 2.9, 3.1)
	var t := Time.get_ticks_msec()
	assert_between(KvCall.make_line().get_length(), 11.9, 12.1)
	print("line made in ", Time.get_ticks_msec() - t, " ms")
