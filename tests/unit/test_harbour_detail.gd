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


func test_tanks_and_ac_units_are_shared_part_models() -> void:
	# D-1273: rooftop water tanks and window AC units are one modelled part set each, drawn as instances — not boxes,
	# and not one merged copy per building.
	var root := Node3D.new()
	add_child(root)
	var lamps: Array[Vector3] = []
	var added := HarbourDetail.add(root, _buildings(), lamps)
	var tanks := 0
	var acs := 0
	for n in added:
		if n is MultiMeshInstance3D:
			var mm := (n as MultiMeshInstance3D).multimesh
			var nm := str(n.name)
			if nm.begins_with("BuildingParts_apartments_roof_tank"):
				tanks += mm.instance_count
			elif nm == "BuildingParts_apartments_win_ac":
				acs += mm.instance_count
			assert_true((n as GeometryInstance3D).visibility_range_end > 0.0, "drawn up close only")
	assert_true(tanks >= 1 and tanks <= 3, "one to three tanks on the closed roof only (the open roof has none)")
	assert_true(acs >= 1, "AC units under the upper windows")
	var tank := BuildingParts.unit_mesh("roof_tank")
	assert_true(tank.get_faces().size() / 3 > 400, "a modelled tank (ribs, lid, pipes, valve), not a cylinder")
	var box := tank.get_aabb()
	assert_true(box.position.y >= -0.01 and box.size.y > 1.2 and box.size.y < 2.4, "stands on the roof, tank height")
	assert_true(BuildingParts.unit_mesh("roof_tank_b") != tank, "a blue tank as well as black")
	assert_eq(root.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing collides")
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


func test_hoardings_are_lit_by_their_lamps_not_glowing_boxes() -> void:
	# D-1272: the face is brightest under its three lamps and falls off down and along it, and never blows out.
	var root := Node3D.new()
	add_child(root)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glow := SurfaceTool.new()
	glow.begin(Mesh.PRIMITIVE_TRIANGLES)
	HarbourDetail._hoarding(root, st, glow, Vector3.ZERO, 12.0, ["TEST", Color(1, 1, 1)], 0.0)
	var arrays := glow.commit_to_arrays()
	var cols: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var hi := 0.0
	var lo := 9.0
	var top_sum := 0.0
	var bottom_sum := 0.0
	for i in cols.size():
		if absf(verts[i].z + 0.08) > 0.001:
			continue   # the lamps' lenses, not the face
		var b := cols[i].r
		hi = maxf(hi, b)
		lo = minf(lo, b)
		if verts[i].y > 3.9:
			top_sum += b
		elif verts[i].y < 2.4:
			bottom_sum += b
	assert_true(hi <= 0.75, "the face never blows out (%.2f)" % hi)
	assert_true(hi > lo * 1.8, "pools of light under the lamps (%.2f … %.2f)" % [lo, hi])
	assert_true(top_sum > bottom_sum, "brighter near the lamps at the top")
	root.free()
