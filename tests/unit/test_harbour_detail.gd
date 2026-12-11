extends "res://tests/test_case.gd"
## LC-002 / SYS-W4 realism pass (D-1196): tanks, AC units, hoardings and wires are looks only — no collisions,
## nothing on roofs people can reach or on the ground, fictional brands, and drawn only up close.


func _buildings() -> Array:
	var c := HarbourMap.sector_center("apartments")
	return [{"sector": "apartments", "c": c + Vector3(-50, 0, -45), "w": 20.0, "d": 18.0, "height": 9.0, "roof_access": false},
		{"sector": "apartments", "c": c + Vector3(0, 0, -45), "w": 20.0, "d": 18.0, "height": 6.0, "roof_access": true}]


func test_detail_is_looks_only_and_off_the_ground() -> void:
	var root := Node3D.new()
	add_child(root)
	var lamps: Array[Vector3] = [Vector3(-108.2, 0, -285), Vector3(-91.8, 0, -255), Vector3(-108.2, 0, -225)]
	var added := HarbourDetail.add(root, _buildings(), lamps)
	assert_true(added.size() >= 3, "a detail mesh, its lit panel, the hoarding words, the wires")
	assert_eq(root.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing collides")
	var b: Array = _buildings()
	for n in added:
		if n is MeshInstance3D and str(n.name).begins_with("Detail"):
			var mi := n as MeshInstance3D
			assert_true(mi.visibility_range_end > 0.0 and mi.visibility_range_end <= 160.0, "drawn up close only")
			for v: Vector3 in (mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				assert_true(v.y > 2.5, "nothing on the ground (cover and paths unchanged)")
				var on_open_roof := absf(v.x - b[1].c.x) < 10.0 and absf(v.z - b[1].c.z) < 9.0 and v.y > 6.0
				assert_false(on_open_roof, "nothing on a roof people can reach")
	root.queue_free()


func test_wires_join_neighbouring_lamps_only() -> void:
	var root := Node3D.new()
	add_child(root)
	var lamps: Array[Vector3] = [Vector3(-108.2, 0, -285), Vector3(-91.8, 0, -255), Vector3(200, 0, 200)]
	HarbourDetail.add(root, [], lamps)
	var wires := root.find_child("Wires", true, false) as MeshInstance3D
	assert_true(wires != null)
	var verts: PackedVector3Array = wires.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in verts:
		assert_true(v.x < 0.0, "no wire runs to the far lamp")
		assert_between(v.y, 5.0, 7.5, "overhead, sagging between the poles")
	root.queue_free()


func test_brands_are_fictional() -> void:
	for b: Array in HarbourDetail.BRANDS:
		for real in ["COCA", "PEPSI", "AIRTEL", "JIO", "TATA", "AMUL", "SAMSUNG", "VODAFONE"]:
			assert_false(str(b[0]).contains(real), "%s is not a real brand" % b[0])
