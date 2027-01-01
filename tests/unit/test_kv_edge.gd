extends "res://tests/test_case.gd"
## The city around the lane and the first look over the edge (piece 21, K-19).


func _night() -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner3.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	n.offers.on = false
	return n


func test_far_city_is_cheap_and_leaves_the_lane_free() -> void:
	await get_tree().process_frame
	var f := KvFar.new()
	get_tree().root.add_child(f)
	var draws := f.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D and c not in f.city).size()
	assert_true(draws <= 5, "at most 5 draws: %d" % draws)
	assert_true(f.city.size() <= KvFar.PIECES, "and the city in pieces, of which one sees four (K-64): %d" % f.city.size())
	var points := PackedVector3Array()
	for m in f.city:
		points.append_array(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
	assert_true(points.size() < 65000, "points: %d" % points.size())
	assert_true(f.houses > 2000, "a city: %d" % f.houses)
	var inside := 0
	for v in points:
		if v.y > KvFar.LAND + 0.1 and KvFar.KEEP_FREE.grow(-0.5).has_point(Vector2(v.x, v.z)):
			inside += 1
	assert_eq(inside, 0, "no far house stands in the first lane")
	var fort := KvFar.on_map(Vector2(201, 61))
	assert_true(fort.x < -1000 and fort.z < -2000, "the fort is north-west, as on the map: %s" % fort)
	f.free()


func test_the_edge_once_a_night() -> void:
	var n: KvNight = await _night()
	var top: float = n.lane.plan.data.heights.godown
	n.walker.place(Vector3(86, top + 0.05, 8), 0.0)
	for i in 10:
		await get_tree().process_frame
	assert_true(not n.edge.on, "not in the middle of the roof")
	n.walker.place(Vector3(79.2, top + 0.05, 3.2), 0.0)
	for i in 10:
		await get_tree().process_frame
	assert_true(n.edge.on, "at the edge")
	n.edge._t = KvEdge.BOLT_S - 0.05
	var most := 0.0
	for i in 12:
		await get_tree().process_frame
		most = maxf(most, n.far.flash)
	assert_true(most > 0.2, "lightning: %s" % most)
	assert_true(n.edge.title.visible, "the title")
	n.edge._t = KvEdge.LONG_S
	for i in 5:
		await get_tree().process_frame
	assert_true(not n.edge.on, "over")
	for i in 5:
		await get_tree().process_frame
	assert_true(not n.edge.on, "and not again tonight")
	n.free()


func test_your_thumb_wins() -> void:
	var n: KvNight = await _night()
	n.walker.place(Vector3(79.2, float(n.lane.plan.data.heights.godown) + 0.05, 3.2), 0.0)
	for i in 30:
		await get_tree().process_frame
	n.walker.eye.yaw = -1.0
	for i in 40:
		await get_tree().process_frame
	assert_near(n.walker.eye.yaw, -1.0, 0.001, "the view stays where you turn it")
	n.free()


func test_sounds_and_letters() -> void:
	assert_true(KvEdge.make_thunder().get_length() > 6.0, "thunder")
	var city := KvEdge.make_city()
	assert_true(city.get_length() > 9.0, "melody")
	var loud := 0
	for i in range(0, city.data.size() - 1, 2):
		loud = maxi(loud, absi(city.data.decode_s16(i)))
	assert_true(loud > 6000 and loud < 31900, "heard and not broken: %d" % loud)
	for c in "KAALVANSH":
		assert_true(KvTitle.width(c) > 0.0 and not KvTitle._strokes(c).is_empty(), c)
