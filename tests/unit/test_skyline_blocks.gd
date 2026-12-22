extends "res://tests/test_case.gd"
## D-1567: the city behind the fences: three draws, no collision, all of it outside the map.


func test_the_city_is_three_meshes_outside_the_fence() -> void:
	var s := SkylineBlocks.build(300.0)
	assert_eq(s.get_child_count(), 3, "one mesh a side")
	var tris := 0
	for mi: MeshInstance3D in s.get_children():
		tris += mi.mesh.surface_get_array_len(0) / 3
		for v: Vector3 in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if maxf(absf(v.x), absf(v.z)) < 310.0:
				assert_true(false, "nothing reaches into the map (%s)" % v)
				break
	assert_between(float(tris), 8000.0, 60000.0, "rich, but light enough for a phone (%d)" % tris)
	assert_eq(s.find_children("*", "CollisionObject3D", true, false).size(), 0)
	s.free()


func test_everyone_sees_the_same_city() -> void:
	var a := SkylineBlocks.build(300.0)
	var b := SkylineBlocks.build(300.0)
	assert_eq((a.get_child(0) as MeshInstance3D).get_aabb(), (b.get_child(0) as MeshInstance3D).get_aabb())
	a.free()
	b.free()
