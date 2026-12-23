extends "res://tests/test_case.gd"
## The grey lane in real surfaces.


func test_every_block_has_a_surface_and_houses_differ() -> void:
	var lane := KvLane.new()
	lane.solid = false
	lane.dressed = true
	add_child(lane)
	var walls := {}
	for b in lane.plan.blocks:
		var s := lane.dress.of(b)
		assert_true(KvSurfaces.LIST.has(s[0]), "%s wears %s" % [b.name, s[0]])
		assert_true(b.name in KvLaneDress.OWN or KvLaneDress.THINGS.has(b.name) or b.name in ["neighbour", "tram street end"] or b.group in ["ground", "neighbours"], "nobody chose for " + b.name)
	for id: String in KvLaneDress.WALLS:
		walls[str(KvLaneDress.WALLS[id])] = true
	assert_eq(walls.size(), 14, "no two houses alike")
	for m: MeshInstance3D in lane.find_children("*", "MeshInstance3D", true, false):
		if m.mesh is ArrayMesh:
			assert_true(m.mesh.get_surface_count() <= 18, "few draws for one house: %d" % m.mesh.get_surface_count())
	lane.free()


func test_dry_inside_wet_outside() -> void:
	var lane := KvLane.new()
	lane.solid = false
	lane.lamps = false
	add_child(lane)
	assert_true(lane.under_roof(KvNight.START), "your room")
	assert_true(not lane.under_roof(Vector3(24, lane.plan.street(24) + 0.1, 0)), "the lane")
	assert_true(not lane.under_roof(Vector3(30, 40, -4)), "above the roofs")
	lane.free()
