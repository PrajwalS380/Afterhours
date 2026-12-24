extends "res://tests/test_case.gd"
## Your clues on the real boards of the dry corner (D-1773).


func test_what_you_pin_hangs_there() -> void:
	await get_tree().process_frame
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner_board.json"
	n.case.book.file = "user://test_kv_board.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	n.corner.mine = ""
	n.offers.on = false
	n.walker.place(Vector3(89.5, float(n.lane.plan.data.heights.godown) + 0.05, 12.8), 0.0)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(not n.board._quad.visible, "nobody's boards are empty")
	assert_eq(n.board.options(), [], "nothing to pin while you stand")
	n.corner.sit(n.corner.places.filter(func(c: Dictionary) -> bool: return str(c.id).begins_with("godown"))[0].id)
	n.case.find(n.case.carried, "")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(n.board._quad.visible, "now they're yours")
	assert_eq(n.board.options().map(func(o: Dictionary) -> String: return o.verb), ["pin"], "the big button offers it")
	n.board._sat = KvBoard.SAYS_S
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(n.board._said, "Meera asks what you know")
	n.walker.screen.hand.done.emit(n.board.options()[0])
	assert_true(n.case.page is KvWall and not n.case.page.bare, "it opens your wall")
	n.board._view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	n.case.book.pin(n.case.book.clues[0].id, Vector2(0.5, 0.5))
	assert_eq(n.board._view.render_target_update_mode, SubViewport.UPDATE_ONCE, "a new nail is drawn once")
	n.case.close_page()
	n.free()


func test_a_loose_thread_sounds_duller() -> void:
	assert_true(KvWall.make_thread(1.0).data != KvWall.make_thread(0.45).data)
	assert_between(KvWall.make_nail().get_length(), 0.3, 0.6)
	assert_between(KvWall.make_paper().get_length(), 0.1, 0.4)
