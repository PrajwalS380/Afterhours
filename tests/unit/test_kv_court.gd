extends "res://tests/test_case.gd"
## K-20: Farid's fire, Baba Kale's sixty clocks, the telephone box (chapters 44 and 47).

var _lane: KvLane


func _open(lamps := false) -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	_lane = KvLane.new()
	_lane.dressed = true
	_lane.lamps = lamps
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)


func _draws(n: Node) -> int:
	var sum := 0
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		sum += m.mesh.get_surface_count() if m.visible else 0
	return sum


func test_sixty_clocks_cost_two_draws() -> void:
	await _open()
	var c := _lane.clocks
	assert_eq(c.list.size(), KvClocks.COUNT)
	assert_eq(c.list.size(), 60)
	c.look_from(Vector3(55, 4.6, -3))
	assert_true(c.visible)
	assert_true(_draws(c) <= 4, "%d draws" % _draws(c))
	assert_eq(_draws(c), 2)
	print("  clocks: %d triangles" % c.triangles)
	assert_true(c.triangles < 14000, "%d triangles" % c.triangles)
	c.look_from(Vector3(20, 3, 0))
	assert_false(c.visible, "from the tea stall nobody sees them")
	_lane.free()


func test_all_tell_the_night_s_time_but_one() -> void:
	await _open()
	var c := _lane.clocks
	for told: Array in [[0.0, [2, 50]], [12.5, [3, 2]], [27.0, [3, 17]], [40.0, [3, 30]]]:
		_lane.line.minute = told[0] + 0.05                    # three seconds later, so the ones that are a second or two ahead agree
		for i in 60:
			assert_eq(c.shows(i), [3, 16] if i == c.wrong else told[1], "clock %d at minute %.1f" % [i, told[0]])
	var q := c.list[c.wrong]
	assert_eq(q.what, "alarm_clock")
	assert_true(q.foot.origin.y > 1.0 and q.foot.origin.y + 0.15 < 1.40, "it stands on the second board from above")
	for o in c.list:                                          # you look at the shelf along +x: left is −z
		if o != q and absf(o.foot.origin.x - q.foot.origin.x) < 0.3 and absf(o.foot.origin.y - 1.0) < 0.1:
			assert_true(o.foot.origin.z > q.foot.origin.z, "one stands further left")
	_lane.free()


func test_one_can_be_stopped_alone() -> void:
	await _open()
	var c := _lane.clocks
	_lane.line.minute = 5.0
	c.stop(12)
	_lane.line.minute = 9.0
	assert_eq(c.shows(12)[1], 55, "it stands where it was stopped")
	for i in 60:
		assert_eq(c.is_going(i), i != 12 and i != c.wrong)
		if i != 12 and i != c.wrong:
			assert_eq(c.shows(i)[1], 59)
	for i in 100:
		c.step(1.0 / 30.0)
	assert_eq(c._state[12].z, 0.0, "its pendulum hangs")
	assert_eq(c._state[13].z, 1.0)
	c.go(12)
	assert_eq(c.shows(12)[1], 59)
	c.set_to(12, 4, 40)
	assert_eq(c.shows(12), [4, 40])
	c.stop_all(3)
	assert_eq(range(60).filter(func(i: int) -> bool: return c.is_going(i)), [3])
	assert_eq(c.nearest(c.place(31)), 31)
	_lane.free()


func test_the_clocks_hang_in_free_places() -> void:
	await _open()
	var c := _lane.clocks
	var blocks: Array = _lane.plan.told.N6.blocks
	for i in 60:
		var q := c.list[i]
		var p: Vector3 = q.at.origin
		assert_true(p.x > 0.23 and p.x < 7.77 and p.z < -0.23 and p.z > -6.77 and p.y > 0.7 and p.y + q.r < 2.75, "clock %d is in no room: %s" % [i, p])
		if q.what != "wall_clock":
			continue
		var behind: Vector3 = q.foot * Vector3(0, 0, -0.06)
		for corner: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0, -1 if q.round else -3)]:
			var w: Vector3 = behind + q.foot.basis * Vector3(corner.x * q.r, corner.y * q.r, 0)
			assert_true(blocks.any(func(b: Array) -> bool: return b[0] == "wall" and w.x >= b[1] and w.x <= b[2] and w.y >= b[3] and w.y <= b[4] and w.z >= b[5] and w.z <= b[6]), "clock %d hangs before a hole at %s" % [i, w])
		for k in i:
			var o := c.list[k]
			if o.what == "wall_clock" and (o.foot.origin - q.foot.origin).length() < 1.0:
				var gap: Vector3 = (o.foot.origin - q.foot.origin).abs()
				var side := maxf(gap.x, gap.z)
				var upper: Dictionary = o if o.foot.origin.y > q.foot.origin.y else q
				var lower: Dictionary = q if upper == o else o
				var down: float = upper.r + 0.03 if upper.round else upper.r * 3.0 + 0.05
				assert_true(side > o.r + q.r + 0.05 or gap.y > down + lower.r + 0.03, "clocks %d and %d touch" % [i, k])
	_lane.free()


func test_nothing_stands_where_people_sit_at_the_fire() -> void:
	await _open(true)
	assert_true(Vector2(KvCourt.FIRE.x, KvCourt.FIRE.z).distance_to(KvFire.AT) < 0.01, "crates turn to the real fire")
	var v: PackedVector3Array = _lane.court.place.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for at: Array in [[KvFire.FARID, 0.42], [KvSleeper.SEAT, 0.42], [KvFire.GLASS, 0.15]]:
		for p in v:
			assert_true(Vector2(p.x, p.z).distance_to(at[0]) > at[1], "%s stands %.2f m from %s" % [p, Vector2(p.x, p.z).distance_to(at[0]), at[0]])
	_lane.court.look_from(Vector3(24, 4.6, -15))
	assert_eq(_draws(_lane.court), 3)
	_lane.free()


func test_the_fire_stands_still_at_3_17_and_can_go_out() -> void:
	await _open(true)
	var court := _lane.court
	var l: Dictionary = _lane.lights._by["lane/lamp/%d" % KvCourt.LAMP]
	assert_eq(l.kind, "fire")
	assert_true(Vector2(l.at.x - KvCourt.FIRE.x, l.at.z - KvCourt.FIRE.z).length() < 0.05)
	var m := court.flames.material_override as ShaderMaterial
	court.look_from(Vector3(24, 4.6, -15))
	_lane.lights.step(0.1, Vector3(24, 4.6, -15))
	court._process(0.1)
	var before: float = m.get_shader_parameter("t")
	_lane.line.still = true
	for i in 20:
		_lane.lights.step(0.1, Vector3(24, 4.6, -15))
	court._process(0.1)
	assert_eq(m.get_shader_parameter("t"), before)
	_lane.line.still = false
	_lane.lights.dim("lane/lamp/21", 0.0)
	_lane.lights.step(0.2, Vector3(24, 4.6, -15))
	court._process(0.1)
	assert_eq(m.get_shader_parameter("burns"), 0.0)
	_lane.free()


func test_only_one_fire_burns_in_the_court() -> void:
	await _open()
	_lane.free()
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_court.json"
	(Engine.get_main_loop() as SceneTree).root.add_child(n)
	await (Engine.get_main_loop() as SceneTree).physics_frame
	assert_eq(n.fire.find_children("*", "OmniLight3D", true, false).size(), 0, "lamp 21 shines, and nothing else")
	assert_true(get_tree().get_nodes_in_group("kv_fire").has(n.fire), "KvFire warms")
	assert_true(n.fire._steam.position.distance_to(KvCourt.SPOUT) < 0.01)
	n.free()


func test_one_can_stand_below_the_tarpaulin() -> void:
	await _open()
	var c := _lane.court
	for i in 21:
		for k in 21:
			var p := c.cloth(i / 20.0, k / 20.0)
			assert_true(p.y > KvLanePlan.COURT + 2.1, "only %.2f m high at %s" % [p.y - KvLanePlan.COURT, p])
			assert_true(p.y < 5.70)
	for m: Dictionary in _lane.plan.marks:                    # the dry place of the plan lies below it
		if m.mark.kind == "dry" and m.mark.id.begins_with("lane"):
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, 1)]:
				var p := Vector3(m.at[0] + s.x * m.mark.width * 0.5, 0, m.at[2] + s.y * m.mark.depth * 0.5)
				assert_true(p.x > 22.3 and p.x < 25.7 and p.z < -10.6 and p.z > -13.8, "%s gets wet" % p)
	for m: MeshInstance3D in [c.tent, c.place]:
		assert_true(m.mesh.surface_get_array_index_len(0) / 3 < 14000, "%s has %d triangles" % [m.name, m.mesh.surface_get_array_index_len(0) / 3])
	_lane.free()


func test_the_slip_lies_in_the_telephone_box() -> void:
	await _open()
	var t := _lane.telephone
	var at: Vector3 = KvPlaces.at("the telephone box in the stair hall", "c5", _lane)
	var p := t.transform.affine_inverse() * at
	assert_true(absf(p.x) < 0.34 and p.y > 1.0 and p.y < 1.3 and p.z > 0.0 and p.z < 0.30, "the clue lies at %s of the box" % p)
	t.look_from(Vector3(16, 4.6, -3))
	assert_eq(_draws(t), 2)
	t.lift(true)
	assert_eq(_draws(t), 1)
	t.look_from(Vector3(16, 4.6, -3))
	assert_eq(_draws(t), 1, "it stays in the hand")
	t.lift(false)
	t.ring(1.0)
	t._process(0.05)
	assert_true(t.handset.transform.origin.distance_to(t.cradle.origin) < 0.002)
	t._process(2.0)
	assert_eq(t.handset.transform.origin, t.cradle.origin)
	_lane.free()
