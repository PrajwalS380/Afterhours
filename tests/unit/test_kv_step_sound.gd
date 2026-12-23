extends "res://tests/test_case.gd"
## Steps you hear.


func test_each_ground_has_its_own_sound() -> void:
	var seen := {}
	for kind: String in KvStepSound.SOUND:
		assert_true(KvContracts.file("surfaces").values.has(kind), kind + " is in the contract")
		var w := KvStepSound.make(kind, 0)
		var top := 0
		var sum := 0.0
		var clipped := 0
		for i in w.data.size() >> 1:
			var v := absi(w.data.decode_s16(i * 2))
			top = maxi(top, v)
			sum += v
			clipped += 1 if v >= 31990 else 0
		assert_true(top > 6000 and clipped < 12, "%s: loud enough, not torn (%d, %d)" % [kind, top, clipped])
		assert_true(absi(w.data.decode_s16(w.data.size() - 2)) < 400, kind + " ends quietly")
		seen[hash(w.data)] = true
	assert_eq(seen.size(), KvStepSound.SOUND.size())


func test_the_lane_underfoot() -> void:
	await get_tree().process_frame
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_night.json"
	get_tree().root.add_child(n)
	for i in 4:
		await get_tree().physics_frame
	var s := n.steps
	assert_eq(s.surface(KvNight.START), "wood", "your room")
	assert_eq(s.surface(KvPlaces.at(KvPlaces.ROOM, "c0", n.lane)), "loose_board", "the board over the hiding place creaks")
	var street := Vector3(24, n.lane.plan.street(24), 0.0)
	assert_eq(s.surface(street), "wet_stone", "the lane in the rain")
	n.sound.rain = 0.0
	assert_eq(s.surface(street), "stone", "and dry")
	n.sound.rain = 1.0
	# walking: real steps, one after the other
	n.walker.place(street + Vector3.UP * 0.05, -PI / 2)
	var count := [0]
	n.walker.look.steps.stepped.connect(func(_f: int, _at: Vector3, _w: float) -> void: count[0] += 1)
	n.walker.screen.set("move", Vector2(0, -1))
	for i in 60:
		n.walker.screen.move = Vector2(0, -1)
		await get_tree().physics_frame
	assert_true(count[0] >= 3 and count[0] <= 9, "%d steps in two seconds" % count[0])
	s._step("", street, 0.6)
	var mine: float = s.last.db
	s._step("", street, 0.2)
	assert_true(s.last.db < mine - 6.0, "creeping is quieter")
	s._step("sohan", KvNight.START, 0.6)
	assert_true(s.last.dull, "somebody upstairs sounds dull through the wall")
	var was: Dictionary = s.last
	s._step("sohan", street + Vector3(60, 0, 0), 0.6)
	assert_eq(s.last, was, "too far to hear")
	n.free()
