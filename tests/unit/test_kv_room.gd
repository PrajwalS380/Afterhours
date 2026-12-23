extends "res://tests/test_case.gd"
## Your room, 3-A (K-13): the third board, and the same room eleven years ago.


func _room() -> KvRoom:
	var r := KvRoom.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(r)
	return r


func _middle(r: KvRoom, i: int, x := 6.1) -> Vector3:
	return Vector3(x, 0.0, -r._edge(i) - KvRoom.WIDE * 0.5)


func test_the_third_board_moves_and_no_other() -> void:
	await get_tree().process_frame
	var r := _room()
	var count := [0]
	r.creaked.connect(func(_at: Vector3, _k: float) -> void: count[0] += 1)
	var at := [Vector3.ZERO]
	r.feet = func() -> Array: return [at[0]]
	var still := r._floor.map(func(m: MeshInstance3D) -> Transform3D: return m.global_transform)
	for i in KvRoom.BOARDS:
		at[0] = _middle(r, i)
		assert_eq(r.board_at(at[0]), i)
		for k in 30:
			r.step(1.0 / 30.0)
		assert_eq(r.given > 0.5, i == KvRoom.LOOSE, "board %d" % (i + 1))
		assert_eq(count[0], 0 if i < KvRoom.LOOSE else 1, "it creaks once, under a foot that comes")
		var moved := 0
		for k in r._floor.size():
			if not r._floor[k].global_transform.is_equal_approx(still[k]):
				moved += 1
		assert_eq(moved, 1 if i == KvRoom.LOOSE else 0, "board %d" % (i + 1))
	at[0] = _middle(r, KvRoom.LOOSE, 7.2)
	for k in 30:
		r.step(1.0 / 30.0)
	assert_true(not r.on_loose(at[0]) and r.given == 0.0, "past the saw cut it is nailed")
	at[0] = Vector3(9.5, 0, -0.9)
	assert_eq(r.board_at(at[0]), -1, "the room next door")
	r.queue_free()


func test_it_gives_a_few_millimetres_and_comes_back() -> void:
	await get_tree().process_frame
	var r := _room()
	var on := [true]
	r.feet = func() -> Array: return [_middle(r, KvRoom.LOOSE, 6.3)] if on[0] else []
	for k in 60:
		r.step(1.0 / 60.0)
	assert_near(r.board.position.y, -KvRoom.GIVES, 0.0006, "down")
	assert_true(absf(r.board.rotation.z) > 0.003, "and it leans to the foot")
	on[0] = false
	for k in 60:
		r.step(1.0 / 60.0)
	assert_eq(r.board.position.y, 0.0)
	r.queue_free()


func test_turned_over_it_lies_on_the_floor_beside_the_hole() -> void:
	await get_tree().process_frame
	var r := _room()
	r.open(1.0)
	var box: AABB = (r.board.get_child(0) as MeshInstance3D).global_transform * (r.board.get_child(0) as MeshInstance3D).mesh.get_aabb()
	assert_true(box.position.y > -0.001 and box.end.y < KvRoom.THICK + 0.002, "flat on its back: %s" % box)
	assert_true(-box.end.z > r._edge(KvRoom.LOOSE + 1) - 0.004, "and the hole is free")
	for hand: String in ["left", "right"]:
		r.evidence("wax", hand)
		assert_eq([r._marks.wax_left.visible, r._marks.wax_right.visible, r._marks.lever.visible], [hand == "left", hand == "right", false])
	r.evidence("lever", "left")
	assert_true(r._marks.lever.visible and not r._marks.wax_left.visible)
	var left: float = r._marks.lever.position.x
	r.evidence("lever", "right")
	assert_true(left < 0.0 and r._marks.lever.position.x > 0.0, "the side says which hand")
	assert_near(r.told.board.deep, 0.09, 0.001)
	r.queue_free()


func test_the_past_comes_in_one_frame_and_goes_without_a_trace() -> void:
	await get_tree().process_frame
	var l := KvLane.new()
	l.dressed = true
	l.lamps = false
	l.solid = false
	get_tree().root.add_child(l)
	var r := l.room
	var coats: PackedVector4Array = r.house.walls.get_shader_parameter("coats")
	var lists: PackedVector4Array = r.house.walls.get_shader_parameter("coat_lists")
	var frame := Engine.get_process_frames()
	var t := Time.get_ticks_usec()
	r.past(true)
	t = Time.get_ticks_usec() - t
	assert_true(t < 8000, "%d µs of a frame of 33,000" % t)
	assert_eq(Engine.get_process_frames(), frame)
	assert_true(r.then.all(func(m: MeshInstance3D) -> bool: return m.visible and m.mesh != null) and not r.now.any(func(m: MeshInstance3D) -> bool: return m.visible))
	var k := KvRoom.told_list(r.house)
	var old: PackedVector4Array = r.house.walls.get_shader_parameter("coats")
	assert_eq(old[k * 5], coats[k * 5 + 1], "the paint from before")
	assert_true(old[k * 5] != coats[k * 5])
	for q in 8:
		if q != k:
			assert_eq(old.slice(q * 5, q * 5 + 5), coats.slice(q * 5, q * 5 + 5), "only this room")
	r.past(false)
	assert_eq(r.house.walls.get_shader_parameter("coats"), coats)
	assert_eq(r.house.walls.get_shader_parameter("coat_lists"), lists)
	assert_true(r.now.all(func(m: MeshInstance3D) -> bool: return m.visible) and not r.lamp.visible and not r.house.finest)
	var spot := l.marks.by_id("N3/spot/1")
	assert_true(r.on_loose(spot.at.origin), "the first clue's place is the loose board")
	l.look_from(Vector3(100, 5, 0))
	assert_true(not r.visible, "from the steps nobody pays for it")
	l.look_from(KvLanePlan.in_lane(l.plan.plot("N3"), 5.0, 10.5, -1.6))
	assert_true(r.visible)
	l.queue_free()


func test_everything_fits_and_the_ways_stay_free() -> void:
	var r := KvRoom.new()
	var span: Array = r.told.room
	for time: String in ["now", "then"]:
		var sum := 0
		for t: Dictionary in r.told[time]:
			sum += int(t.triangles)
			var who := "%s: %s" % [time, t.what]
			assert_true(t.low[0] > span[0] - 0.08 and t.high[0] < span[1] + 0.03 and -t.high[2] > span[2] - 0.03 and (-t.low[2] < span[3] + 0.03 or t.what == "stove"), who + " stays in the room")
			assert_true(t.high[1] < 2.85 + 0.75 / 3.4 * (-t.high[2] - 3.63) + 0.02, who + " is below the tin")
			var over := func(x0: float, x1: float, d0: float, d1: float, y1: float) -> bool: return t.low[0] < x1 and t.high[0] > x0 and -t.high[2] < d1 and -t.low[2] > d0 and t.low[1] < y1 and t.high[1] > 0.12
			assert_true(not over.call(3.8, 5.0, 1.25, 2.05, 2.0), who + " leaves the door free")
			assert_true(not over.call(4.5, 5.0, 2.95, 3.6, 2.0) or t.what in ["back curtain", "back wire"], who + " leaves the back window free")
			assert_true(not over.call(5.72, 6.48, 0.75, 1.5, 1.9), who + " leaves room to kneel at the board")
		assert_true(sum <= 32000, "%s: %d triangles" % [time, sum])
	assert_near(r.told.board.x[1] - r.told.board.x[0], 0.8, 0.001)
	assert_near(-KvLanePlan.z_of("N", r._edge(2) + 0.12), KvLanePlan.HALF + 0.85, 0.005, "the third from the lane window")
	for f in DirAccess.get_files_at(KvRoom.DIR + "shapes"):
		if f.ends_with(".res"):
			assert_true(FileAccess.get_file_as_bytes(KvRoom.DIR + "shapes/" + f).size() <= 204800, f)
	r.free()


func test_what_is_gone_has_its_mark() -> void:
	var p := KvLanePlan.make()
	var was := {}
	for m: Dictionary in p.marks:
		if m.mark.kind == "past" and m.mark.id.begins_with("N3/"):
			was[m.mark.was] = m
	assert_true(was.has("door") and was.has("child_bed") and was.has("toy_tram"), str(was.keys()))
	assert_near(was.door.at[0], 22.06, 0.05, "east wall")
	assert_near(-was.door.at[2] - KvLanePlan.HALF, 1.33, 0.02)
	assert_eq(was.door.mark.hides, ["N3/3A/case_wall"], "it hangs where the door was")
	assert_true(not was.has("bed") and not was.has("table"), "the landlady's furniture was there before you")


func test_every_side_can_be_seen_from_outside() -> void:
	var r := KvRoom.new()
	for m in r._floor + r.now + r.then + [r.hole]:
		var wrong := 0
		var all := 0
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
			for k in range(0, idx.size(), 3):
				var out := (v[idx[k + 2]] - v[idx[k]]).cross(v[idx[k + 1]] - v[idx[k]])
				if out.length() > 1e-8:
					all += 1
					if out.dot(n[idx[k]] + n[idx[k + 1]] + n[idx[k + 2]]) < 0.0:
						wrong += 1
		assert_true(wrong <= (0 if m in r._floor else all / 100), "%s: %d of %d triangles look inwards" % [m.name, wrong, all])
	r.free()
