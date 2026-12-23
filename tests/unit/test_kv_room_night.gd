extends "res://tests/test_case.gd"
## Your room in the night itself: the board, the old night, the lightning, and places you can really reach.


func _night() -> KvNight:
	KvWake.wanted = false
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_room_night.json"
	get_tree().root.add_child(n)
	return n


func test_the_board_and_the_old_night() -> void:
	await get_tree().process_frame
	var n := _night()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var room := n.lane.room
	var board := KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)
	assert_true(room.on_loose(board), "the first clue lies below the third board")
	assert_eq(n.steps.surface(board), "loose_board")
	assert_eq(n.steps.surface(board + Vector3(0, 0, KvRoom.WIDE)), "wood", "the board beside it is quiet")
	assert_eq(n.steps.surface(board - Vector3(0, 0, KvRoom.WIDE)), "wood", "and the other one")
	n.walker.place(board + Vector3(0, 0.03, 0), 0.0)
	for i in 30:
		await get_tree().physics_frame
		room.step(0.033)
	assert_true(room.given > 0.8, "it goes down under you: %.2f" % room.given)
	n.walker.place(board + Vector3(0.3, 0.03, 0.9), 0.0)
	while n.case.book.clues.is_empty() and not n.case.judge.find("c0"):
		await get_tree().process_frame
	n.case.find("c0")
	assert_eq(room.opened, 1.0, "who finds it leaves the board open")
	for scene: String in ["promise", "alone", "last_week"]:
		n.past.start(scene, "wax", "left", board)
		assert_eq(room.old, scene != "last_week", scene)
		assert_true(absf(n.past._lid.global_basis.x.normalized().x) > 0.99, "%s: the lid lies along the boards" % scene)
		n.past._process(0.1)
		assert_eq(room.board.visible, scene == "last_week", "%s: one board, not two" % scene)
		n.past._stop(true)
		assert_true(not room.old and room.opened == 1.0 and room.board.visible, "%s: today again" % scene)
		await get_tree().process_frame
	n.free()


func test_every_place_in_the_room_can_be_reached() -> void:
	await get_tree().process_frame
	var n := _night()
	await get_tree().physics_frame
	await get_tree().physics_frame
	n.past._board = KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)
	var space := n.get_world_3d().direct_space_state
	for k in KvPlaces.IN_ROOM.size():
		var at := KvPlaces.at(KvPlaces.ROOM, "c%d" % k, n.lane)
		var ways := 0
		for i in 24:
			for r: float in [0.7, 1.1, 1.6]:
				var me := Vector3(at.x + cos(TAU * i / 24.0) * r, KvNight.START.y + 1.0, at.z + sin(TAU * i / 24.0) * r)
				if n.lane.room.holds(me) and n.past._free(Vector3(me.x, 0, me.z)) and KvCaseNight.open_way(space, me, at, [n.walker.body.get_rid()]):
					ways += 1
		assert_true(ways >= 6, "place %d: %d ways to it" % [k, ways])
	n.free()


func test_lightning_shows_the_room() -> void:
	await get_tree().process_frame
	KvWake.wanted = true
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_room_night.json"
	get_tree().root.add_child(n)
	await get_tree().process_frame
	n.wake._go("flash")
	var most := 0.0
	for i in 60:
		n.wake._process(0.02)
		most = maxf(most, n.lane.room._sky[0].light_energy)
	assert_true(most > 5.0 and n.lane.bulb < 0.1, "light %.1f, bulb %.2f" % [most, n.lane.bulb])
	n.wake._go("open")
	assert_false(n.lane.room._sky[0].visible, "and it's gone when your eyes open")
	n.wake._go("")
	n.free()
