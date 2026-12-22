extends "res://tests/test_case.gd"
## D-1572: Market Square is a bazaar: rows of stalls and a banyan, with ways through, clear of loot and doors.


func test_the_square_is_full_with_ways_through() -> void:
	var m := HarbourMap.new()
	add_child(m)
	m.build(2026)
	var c := HarbourMap.sector_center("market")
	print("BAZAAR ", m.bazaar.size())
	assert_true(m.bazaar.size() >= 60, "stalls everywhere (%d)" % m.bazaar.size())
	assert_true(m.bazaar.any(func(b: Dictionary) -> bool: return b.id == "banyan"), "the banyan stands")
	for b: Dictionary in m.bazaar:
		var p: Vector3 = b.pos - c
		if maxf(absf(p.x), absf(p.z)) > 32.0:
			assert_true(minf(absf(p.x), absf(p.z)) > 6.0, "the middle of each side is open (%s)" % p)
		for lp: Dictionary in m.loot_points:
			assert_true(Vector2(lp.pos.x - b.pos.x, lp.pos.z - b.pos.z).length() > 1.0, "loot stays reachable")
	m.free()


func test_every_part_fits_and_is_light_enough_to_repeat() -> void:
	for id in BazaarParts.IDS:
		var mesh := BuildingParts.unit_mesh(id)
		var tris := 0
		for s in mesh.get_surface_count():
			var n := mesh.surface_get_array_index_len(s)
			tris += (n if n > 0 else mesh.surface_get_array_len(s)) / 3
		print("TRIS ", id, " ", tris)
		assert_true(tris < (45000 if id == "banyan" else 9000), "%s: %d triangles" % [id, tris])
		assert_true(mesh.get_aabb().position.y > -0.1, id + " stands on the ground")
