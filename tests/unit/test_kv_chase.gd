extends "res://tests/test_case.gd"
## The chase (piece 21): they follow over the roofs, lose you, catch you, and nothing that counts is ever lost.


func _night() -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner2.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	n.offers.on = false
	return n


func _go(n: KvNight, to: Vector3, s := 10.0, sprint := true) -> bool:
	for i in int(s * 30.0):
		var b := n.walker.body
		var gap := (to - b.global_position) * Vector3(1, 0, 1)
		if gap.length() < 0.4 and not b.is_climbing() and not b.is_mantling():
			n.walker.screen.move = Vector2.ZERO
			n.walker.screen.sprinting = false
			return true
		if b.is_climbing():
			n.walker.screen.move = Vector2(0, 1.0 if to.y > b.global_position.y else -1.0)
		else:
			n.walker.eye.yaw = atan2(-gap.x, -gap.z)
			n.walker.screen.move = Vector2(0, 1.0 if gap.length() > 1.0 else 0.5)
		n.walker.screen.sprinting = sprint and gap.length() > 2.0
		await get_tree().physics_frame
	return false


func _leap(n: KvNight, way: Vector3) -> void:
	n.walker.eye.yaw = atan2(-way.x, -way.z)
	n.walker.screen.move = Vector2.ZERO
	n.walker.leap()
	for i in 60:
		await get_tree().physics_frame
		if i > 3 and not n.walker.body.is_mantling():
			return


func test_they_follow_over_the_roofs() -> void:
	var n: KvNight = await _night()
	var r: Dictionary = n.lane.plan.data.heights
	n.walker.place(Vector3(41.1, n.lane.plan.street(41.1) + 0.05, 0), 0.0)
	n.chase.start()
	assert_eq(n.chase.state, "whistle", "first a whistle")
	# through the pump court into the back court, up the ladder, over the plank to S4, up to S5
	for p: Vector3 in [Vector3(41.1, 3.4, -8.0), Vector3(41.0, 3.1, -11.9), Vector3(36.5, 3.0, -11.6)]:
		assert_true(await _go(n, p), "you: %s, at %s" % [p, n.walker.body.global_position])
	assert_true(await _go(n, Vector3(36.5, r.N5, -9.9), 16.0), "you: up the ladder, at %s" % n.walker.body.global_position)
	assert_true(await _go(n, Vector3(35.0, r.N5, -2.6)), "you: before the plank")
	assert_true(await _go(n, Vector3(35.0, r.S4, 2.8), 10.0, false), "you: over the plank, at %s" % n.walker.body.global_position)
	n.walker.screen.move = Vector2.ZERO
	var most := 0
	for i in 1500:
		await get_tree().physics_frame
		most = 0
		for h in n.chase.runners:
			if h.at().y > r.N5 - 0.4:
				most += 1
		if n.chase.state == "caught" or n.chase.state == "":
			break
	assert_eq(n.chase.state, "caught", "who stops is caught, also on a roof: %s %s" % [most, n.chase.runners.map(func(h: KvRunner) -> Array: return [h.at(), h.next, h.trail.size(), h.lost])])
	var clues: int = n.case.book.clues.size()
	n.chase._answer("")
	assert_eq(n.chase.state, "", "pushed, and over")
	assert_eq(n.case.book.clues.size(), clues, "no clue is lost")
	assert_true(n.chase.runners.is_empty() and n.folk.elsewhere.is_empty(), "they're back in their own night")
	n.free()


func test_answers() -> void:
	var n: KvNight = await _night()
	n.walker.place(Vector3(60, n.lane.plan.street(60) + 0.05, 0), 0.0)
	for a: String in ["talk", "give", "run"]:
		n.chase.done = false
		n.chase.start()
		n.chase._t = 99.0
		for i in 700:
			await get_tree().physics_frame
			if n.chase.state == "caught":
				break
		assert_eq(n.chase.state, "caught", a + ": they come from both sides")
		assert_true(n.case.round_.is_open(), "answers")
		n.chase.talker = n.chase.by.who
		n.case.round_.close()
		n.chase._answer(a)
		assert_eq(n.chase.state, "run" if a == "run" else "", a)
	n.chase.stop("stopped")
	n.free()


func test_when_it_starts_and_when_not() -> void:
	var n: KvNight = await _night()
	n.walker.place(Vector3(60, n.lane.plan.street(60) + 0.05, 0), 0.0)
	n.minute = 12.0
	n.case.book.clues = []
	for i in 5:
		await get_tree().physics_frame
	assert_eq(n.chase.state, "", "nobody hunts somebody who knows nothing")
	n.chase.soon = 0.1
	for i in 8:
		await get_tree().physics_frame
	assert_eq(n.chase.state, "whistle", "after taking the paper")
	n.chase.stop("lost")
	for i in 8:
		await get_tree().physics_frame
	assert_eq(n.chase.state, "", "once a night")
	n.free()
