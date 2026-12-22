extends "res://tests/test_case.gd"
## D-1573: the Metro, Nightclub, Fish Market and Rooftops yards are full of real things, clear of loot and doors.


func test_the_four_yards_are_full() -> void:
	var m := HarbourMap.new()
	add_child(m)
	m.build(2026)
	var n := {}
	for y: Dictionary in m.yard_props:
		n[y.sector] = int(n.get(y.sector, 0)) + 1
		for lp: Dictionary in m.loot_points:
			assert_true(Vector2(lp.pos.x - y.pos.x, lp.pos.z - y.pos.z).length() > 0.9, "loot stays reachable at %s" % y.id)
	print("YARDS ", n, " of ", HarbourMap.YARDS.size())
	for sector in ["metro", "nightclub", "fish_market", "rooftops"]:
		assert_true(int(n.get(sector, 0)) >= 13, "%s has %d things" % [sector, int(n.get(sector, 0))])
	m.free()


func test_every_part_fits_its_box_and_is_light_enough_to_repeat() -> void:
	for id in YardParts.IDS:
		var mesh := BuildingParts.unit_mesh(id)
		var tris := 0
		for s in mesh.get_surface_count():
			var i := mesh.surface_get_array_index_len(s)
			tris += (i if i > 0 else mesh.surface_get_array_len(s)) / 3
		print("TRIS ", id, " ", tris, " surfaces ", mesh.get_surface_count())
		assert_true(tris < 13000, "%s: %d triangles" % [id, tris])
		assert_true(mesh.get_aabb().position.y > -0.1, id + " stands on the ground")
		var box: Array = YardParts.BODIES[id][0]
		assert_true(mesh.get_aabb().grow(0.12).encloses(AABB(box[0] - box[1] * 0.5, box[1])), id + " fills its collision box")
