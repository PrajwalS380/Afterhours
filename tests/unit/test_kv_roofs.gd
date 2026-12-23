extends "res://tests/test_case.gd"
## K-18: the way over the roofs as it looks, and the plank that bends (chapter 47).

var _lane: KvLane


func _open() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	_lane = KvLane.new()
	_lane.dressed = true
	_lane.lamps = false
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)
	_lane.roofs.set_physics_process(false)


func _middle() -> Vector3:
	var b: KvLanePlan.Block = _lane.roofs._plank
	return Vector3(35.0, b.top(35.0, 0.0), 0.0)


func test_the_plank_goes_down_3_cm_under_one_person_and_comes_back() -> void:
	await _open()
	var r := _lane.roofs
	var y0: float = r._shape.position.y
	for i in 60:
		r.bend(1.0 / 30.0, [_middle()])
	assert_near(r.sag, 0.03, 0.001)
	assert_near(r._shape.position.y - y0, -0.03, 0.001)
	assert_near(r.plank.get_blend_shape_value(0), 1.0, 0.03)
	for i in 60:
		r.bend(1.0 / 30.0, [_middle() + Vector3(0, 0, 1.9)])      # near its end it hardly gives
	assert_true(r.sag < 0.008, "%.3f m near the end" % r.sag)
	for i in 60:
		r.bend(1.0 / 30.0, [_middle() + Vector3(2.0, 0, 0), _middle() - Vector3(0, 3.0, 0)])      # beside it, and below it in the lane
	assert_eq(r.sag, 0.0)
	assert_near(r._shape.position.y, y0, 0.0001)
	_lane.free()


func test_feet_stand_on_the_plank_you_see() -> void:
	await _open()
	var r := _lane.roofs
	var a := r._boards(0.0)
	var bent := r._boards(KvRoofs.SAG)
	var low := 0.0
	for i in a[Mesh.ARRAY_VERTEX].size():
		var p: Vector3 = a[Mesh.ARRAY_VERTEX][i]
		var gone: float = p.y - bent[Mesh.ARRAY_VERTEX][i].y
		low = maxf(low, gone)
		assert_true(gone > -0.0005, "a part goes up")
		assert_true(p.y <= r._plank.top(p.x, clampf(p.z, r._plank.lo.z, r._plank.hi.z)) + 0.004, "it's higher than what feet touch")
	assert_near(low, 0.03, 0.0015)
	_lane.free()


func test_nothing_stands_in_the_way() -> void:
	await _open()
	var r := _lane.roofs
	assert_eq(r.poles.size(), KvRoofs.AERIALS.size())
	for p: Vector3 in r.poles + r.left:
		assert_true(p.y > 5.0 and p.y < 40.0, "%s is on no roof" % p)
	var ends := []
	for m: Dictionary in _lane.plan.route:
		ends.append([m.from, m.to])
	for i in _lane.plan.route.size() - 1:                      # and from where one move ends to where the next begins
		ends.append([_lane.plan.route[i].to, _lane.plan.route[i + 1].from])
	for p: Vector3 in r.poles + r.left:
		for e: Array in ends:
			var on := Geometry3D.get_closest_point_to_segment(p, e[0], e[1])
			assert_true(on.distance_to(p) > 0.5, "%s stands %.2f m from the way" % [p, on.distance_to(p)])
	_lane.free()


func test_pipes_and_ladders_are_where_hands_hold() -> void:
	await _open()
	var v: PackedVector3Array = _lane.roofs.far.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for h in _lane.plan.holds:
		var low := INF
		var high := -INF
		for p in v:
			if Vector2(p.x - h.a.x, p.z - h.a.z).length() < h.wide * 0.5 + 0.06:
				low = minf(low, p.y)
				high = maxf(high, p.y)
		assert_true(low < h.a.y + 0.1 and high > h.b.y - 0.1, "%s is drawn from %.2f to %.2f, held from %.2f to %.2f" % [h.name, low, high, h.a.y, h.b.y])
	_lane.free()


func test_every_side_can_be_seen_from_outside() -> void:
	await _open()
	var lights := KvLamps.new()
	lights.setup(_lane)
	var all := {"far": _lane.roofs.far, "near": _lane.roofs.near, "plank": _lane.roofs.plank, "deck": _lane.roofs.deck, "lamps": lights.look.things,
		"clocks": _lane.clocks.cases, "dials": _lane.clocks.dials, "tent": _lane.court.tent, "court": _lane.court.place, "telephone": _lane.telephone.body, "handset": _lane.telephone.handset}
	for name_: String in all:
		var a: Array = all[name_].mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(v.size()))
		var wrong := 0
		for i in range(0, ix.size(), 3):
			var c := (v[ix[i + 2]] - v[ix[i]]).cross(v[ix[i + 1]] - v[ix[i]])      # the engine sees sides that run clockwise
			if c.length() > 1e-9 and c.normalized().dot(n[ix[i]] + n[ix[i + 1]] + n[ix[i + 2]]) < -0.1:
				wrong += 1
		assert_true(wrong * 200 < ix.size() / 3, "%s: %d of %d sides are inside out" % [name_, wrong, ix.size() / 3])
	lights.free()
	_lane.free()


func test_what_the_roofs_cost() -> void:
	await _open()
	var r := _lane.roofs
	r.look_from(Vector3(50, _lane.plan.street(50) + 1.6, 0))
	assert_true(r.far.visible and not r.near.visible and not r.deck.visible, "from the lane only what stands against the sky")
	r.look_from(Vector3(83, 17.2, 4))
	assert_true(r.near.visible and r.deck.visible)
	var far: int = r.far.mesh.surface_get_array_index_len(0) / 3
	var near: int = r.near.mesh.surface_get_array_index_len(0) / 3
	print("  roofs: far %d triangles, near %d, plank %d" % [far, near, r.plank.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size() / 3])
	assert_true(far <= 7000, "%d triangles far" % far)
	assert_true(near <= 20000, "%d triangles near" % near)
	_lane.free()


func test_the_plank_is_calm_while_nobody_is_known() -> void:
	await _open()
	assert_eq(_lane.roofs.feet.call(), [], "the room was told of nobody yet")
	_lane.room.feet = func() -> Array: return [_middle()]
	assert_eq(_lane.roofs.feet.call().size(), 1)
	_lane.free()
