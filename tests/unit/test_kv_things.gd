extends "res://tests/test_case.gd"
## K-10: the first 120 things: their shapes, contract 5, and where hands go.

const GROUPS := 12


func test_twelve_groups_of_ten_as_the_plan_names_them() -> void:
	var by := {}
	for n in KvThings.names():
		by[KvThings.table()[n].group] = by.get(KvThings.table()[n].group, 0) + 1
	assert_eq(KvThings.names().size(), 120)
	assert_eq(by.size(), GROUPS)
	for g: String in by:
		assert_eq(by[g], 10, g)


func test_every_thing_keeps_contract_5() -> void:
	for n in KvThings.names():
		assert_eq(KvContracts.check_thing(n, KvThings.hands(n)), PackedStringArray(), n)
		assert_true(KvThings.table()[n].words != "", n + " has a name for people")


func test_shapes_are_light_whole_and_as_large_as_they_say() -> void:
	var sum := 0
	for n in KvThings.names():
		var m := KvThings.shape(n)
		var box := m.get_aabb()
		var count := 0
		for i in m.get_surface_count():
			count += m.surface_get_array_index_len(i) / 3
		sum += count
		assert_true(m.get_surface_count() <= 2, n + ": one draw, or two with glass")
		assert_true(count <= 4500, "%s: %d triangles" % [n, count])
		assert_true(box.size.distance_to(KvThings.hands(n).size) < 0.005, "%s is %s and says %s" % [n, box.size, KvThings.hands(n).size])
		assert_true(box.size[box.size.max_axis_index()] >= 0.02, n + ": nothing under 2 cm costs a draw of its own")
		if not KvThings.table()[n].wall:
			assert_near(box.position.y, 0.0, 0.004, n + " stands on the ground")
		assert_true(FileAccess.get_file_as_bytes(KvThings.DIR + "shapes/" + n + ".res").size() < 200000, n + ": a small file")
	assert_true(sum < 160000, "%d triangles for all 120" % sum)


func test_hands_find_the_thing() -> void:
	for n in KvThings.names():
		var h: Dictionary = KvThings.table()[n].hands
		if h.form == "none":
			assert_false(h.takeable, n + " stays where it is")
			continue
		assert_true(h.grips.size() >= (2 if h.form == "two_flat" else 1), "%s: %d grips" % [n, h.grips.size()])
		for i: int in h.grips.size():
			var t := KvThings.grip(n, i)
			assert_true(KvThings.shape(n).get_aabb().grow(0.03).has_point(t.origin), "%s: hand %d is at the thing" % [n, i])
			assert_near(t.basis.determinant(), 1.0, 0.001, n + ": a right hand stays a right hand")


func test_light_comes_from_outside() -> void:
	for n in KvThings.names():
		var m := KvThings.shape(n)
		for s in m.get_surface_count():
			var a := m.surface_get_arrays(s)
			var at: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var facing: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var wrong := 0
			for k in range(0, ix.size(), 3):
				var out := (at[ix[k + 2]] - at[ix[k]]).cross(at[ix[k + 1]] - at[ix[k]])
				if out.dot(facing[ix[k]] + facing[ix[k + 1]] + facing[ix[k + 2]]) < 0.0:
					wrong += 1
			assert_true(wrong <= ix.size() / 3 * 0.03, "%s: %d triangles whose light comes from the wrong side" % [n, wrong])


func test_rain_makes_a_thing_wet() -> void:
	var t := KvThings.make("kettle")
	KvThings.wet(t, 0.8)
	assert_near(t.get_instance_shader_parameter("wet"), 0.8, 0.001)
	assert_eq(t.get_meta("thing"), "kettle")
	t.free()
