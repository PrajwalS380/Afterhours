extends "res://tests/test_case.gd"
## The watch: eight seconds of the past.


func _night(watch: bool) -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	for k in n.case.judge.cases.size():
		if (n.case.judge.cases[k].watch != "") == watch:
			n.case.judge.n = k
			break
	n.case.book.file = "user://test_kv_night.json"
	get_tree().root.add_child(n)
	for i in 6:
		await get_tree().physics_frame
	return n


## In front of the board, looking at it (or the other way).
func _stand(n: KvNight, turn := 0.0) -> Vector3:
	var board := KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)
	n.walker.place(Vector3(board.x + 1.4, board.y + 0.05, board.z), PI / 2 + turn)
	n.walker.eye.pitch = -0.35
	return board


func _frames(k: int) -> void:
	for i in k:
		await get_tree().physics_frame


func test_the_hand_becomes_a_clue_only_when_seen() -> void:
	var n: KvNight = await _night(true)
	var id: String = n.case.judge.cases[n.case.judge.n].watch
	assert_true(not n.case.where.has(id), "it lies in no drawer")
	assert_true(not n.case.options().any(func(o: Dictionary) -> bool: return o.verb == "watch"), "no watch before the board is open")
	_stand(n, PI)
	n.case.find("c0")
	await _frames(3)
	n.case._do({"id": "watch", "verb": "watch"})
	assert_true(n.past.on and n.case.options().is_empty(), "in the past nothing can be touched")
	await _frames(32)
	n.walker.eye.yaw = -PI / 2
	n.walker.eye.pitch = 0.2
	await _frames(218)
	assert_true(not n.past.on and not n.case.book.clues.any(func(c: Dictionary) -> bool: return c.id == id), "you looked away")
	assert_true(n.case.options().any(func(o: Dictionary) -> bool: return o.verb == "watch"), "but can hold it again")
	var clock := n.minute
	_stand(n)
	n.case._do({"id": "watch", "verb": "watch"})
	await _frames(100)
	assert_eq(n.minute, clock, "no time goes by")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(KvSound.WORLD)) and not n.folk.visible, "no rain and nobody of today")
	assert_true(n.past._saw > 0.5, "your eyes went there")
	var hand := 0 if n.past._hand == "left" else 1
	await _frames(60)
	var f := n.past.figure
	var board := n.past._board
	var names := ["finger3-1_L", "finger3-1_R"]
	assert_true(f.bone_at(names[hand]).distance_to(board) < 0.30, "this hand works at the board: %.2f" % f.bone_at(names[hand]).distance_to(board))
	assert_true(f.bone_at(names[1 - hand]).y > board.y + 0.3, "the other rests on the knee")
	assert_true(f.bone_at("lowerleg01_L" if f.knee_down == 0 else "lowerleg01_R").y < board.y + 0.16, "one knee on the ground")
	await _frames(100)
	assert_true(n.case.book.clues.any(func(c: Dictionary) -> bool: return c.id == id), "now it's yours")
	assert_true(not AudioServer.is_bus_mute(AudioServer.get_bus_index(KvSound.WORLD)) and n.folk.visible and not n.walker.eye.first_person, "today again")
	assert_true(absf(n._moon.light_energy - 0.32) < 0.001 and not n._air.adjustment_enabled, "the light too")
	n.free()


func test_without_a_clue_it_shows_both_hands() -> void:
	var n: KvNight = await _night(false)
	_stand(n)
	n.case.find("c0")
	n.case._do({"id": "watch", "verb": "watch"})
	await _frames(150)
	var f := n.past.figure
	for b in ["finger3-1_L", "finger3-1_R"]:
		assert_true(f.bone_at(b).distance_to(n.past._board) < 0.34, "both hands press")
	var had := n.case.book.clues.size()
	n.walker.place(Vector3(24, n.lane.plan.street(24) + 0.05, 0), 0.0)
	await _frames(3)
	assert_true(not n.past.on and n.case.book.clues.size() == had, "out of the room it's over")
	n.free()


func test_every_night_has_room_for_its_people() -> void:
	var n: KvNight = await _night(true)
	var board := _stand(n)
	for s: String in ["promise", "alone", "last_week"]:
		for does: String in ["wax", "lever", "knot"]:
			n.past.start(s, does, "right", board)
			await _frames(8)
			assert_true(n.past._free(n.past.figure.steps.pos), "%s: not in a wall" % s)
			assert_eq(n.past.other != null, s == "promise", "the man who cries")
			n.past._stop(false)
			await _frames(1)
	n.free()
