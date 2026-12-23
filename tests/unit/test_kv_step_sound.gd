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
	n.wet.set_process(false)
	n.wet.filled = 1.0
	var pool := Vector3.INF                  # the deepest place in the middle of the lane
	for i in 400:
		var p := Vector3(5.0 + i * 0.2, 0.0, 0.9)
		p.y = n.lane.plan.street(p.x)
		if n.wet.deep(p) > 0.012 and s.surface(p) != "wood":
			pool = p
			break
	assert_true(pool != Vector3.INF, "a puddle stands in the lane")
	assert_eq(s.surface(pool), "water_ankle", "and splashes")
	n.wet.filled = 0.0
	assert_true(s.surface(pool) != "water_ankle", "gone when it has dried")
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


func test_climbing_and_landing_are_heard() -> void:
	await get_tree().process_frame
	for kind: String in KvStepSound.TOUCH:
		var w := KvStepSound.make(kind, 0)
		var top := 0
		for i in w.data.size() >> 1:
			top = maxi(top, absi(w.data.decode_s16(i * 2)))
		assert_true(top > 4000 and top < 32000, "%s: %d" % [kind, top])
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner4.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	var heard := {}
	n.walker.limbs.touched.connect(func(what: String, _at: Vector3, weight: float) -> void: heard[what] = [int(heard.get(what, [0])[0]) + 1, weight])
	var r: Dictionary = n.lane.plan.data.heights
	n.walker.place(Vector3(36.5, 3.03, -11.15), PI)          # the ladder in the back court
	n.walker.screen.move = Vector2(0, 1)
	for i in 90:
		await get_tree().process_frame
		await get_tree().physics_frame
	assert_true(heard.get("rung", [0])[0] >= 6, "rungs: %s" % heard)
	n.walker.screen.move = Vector2.ZERO
	n.walker.place(Vector3(46.5, r.S5 + 0.03, 4.6), -PI / 2)  # and a leap over a gap
	for i in 8:
		await get_tree().physics_frame
	n.walker.leap()
	for i in 60:
		await get_tree().process_frame
		await get_tree().physics_frame
	assert_eq(heard.get("leap", [0])[0], 1, "one push: %s" % heard)
	assert_eq(heard.get("land", [0])[0], 1, "one landing: %s" % heard)
	n.free()
