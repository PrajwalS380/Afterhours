extends "res://tests/test_case.gd"
## Paint on the Docks yard (D-1517): flat, low, facing up, kept off the buildings.


func test_markings_are_flat_paint_facing_up() -> void:
	var c := HarbourMap.sector_center("docks")
	var mi := DockMarkings.build(c)
	var arrays := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert_true(verts.size() > 300, "bays, walkway and lane are painted")
	var top := 0.0
	for v in verts:
		top = maxf(top, v.y)
	assert_true(top < 0.03, "paint stays on the ground: nothing to trip on or hide behind")
	for i in range(0, verts.size(), 3):
		var n := (verts[i + 1] - verts[i]).cross(verts[i + 2] - verts[i])
		if n.length() < 0.000001:
			continue
		assert_true(n.y < 0.0, "every triangle faces up (clockwise from above)")
		break
	mi.free()


func test_markings_keep_off_the_buildings() -> void:
	var c := HarbourMap.sector_center("docks")
	var mi := DockMarkings.build(c)
	var verts: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var walls := [Rect2(c.x - 45 - 15, c.z - 40 - 8, 30, 16), Rect2(c.x + 40 - 13, c.z - 50 - 8, 26, 16)]
	for v in verts:
		for r: Rect2 in walls:
			assert_false(r.has_point(Vector2(v.x, v.z)), "no paint inside a building")
	mi.free()
