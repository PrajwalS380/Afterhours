extends "res://tests/test_case.gd"
## Avatar performance budget (AVA-011): every sculpted person also has a lighter far version that takes over
## past a distance (nearer on Low), with the same skeleton, materials and look; at most 3 draw calls each.


func _person(code: String) -> StandInHuman:
	var h := StandInHuman.new()
	AvatarRecipe.from_code(code).apply_to(h)
	add_child(h)
	return h


func _tris(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func test_far_version_is_lighter_and_shares_everything() -> void:
	for code in ["v1-s3-h0-c0-f0-t0-p0-b1", "v1-s0-h2-c3-f5-t4-p1-b2-g1-o3", "v1-s7-h14-c1-f2-t3-p3-b0-o2"]:
		var h := _person(code)
		var near := h.mesh_instance()
		var far := h.far_instance()
		assert_true(far != null, "sculpted people have a far version")
		assert_true(_tris(far.mesh) < _tris(near.mesh) * 0.6, "about half the triangles (%d vs %d)" % [_tris(far.mesh), _tris(near.mesh)])
		assert_eq(far.mesh.get_surface_count(), near.mesh.get_surface_count(), "same surfaces: no extra draw calls")
		assert_eq(far.skin, near.skin, "same skeleton binding")
		for s in near.mesh.get_surface_count():
			assert_eq(far.get_surface_override_material(s), near.get_surface_override_material(s), "same materials")
		assert_eq(far.visibility_range_begin, StandInHuman.lod_distance())
		assert_eq(near.visibility_range_end, StandInHuman.lod_distance(), "one or the other, never both")
		h.free()


func test_draw_calls_per_person_stay_within_three() -> void:
	# AC1: body (2 surfaces) + face; the far version replaces the body, it isn't added to it.
	var h := _person("v1-s2-h1-c1-f3-t3-p3-b1-o2")
	var drawn := 0
	for mi in h.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m == h.far_instance():
			continue
		drawn += m.mesh.get_surface_count()
	assert_true(drawn <= 3, "near: %d draw calls" % drawn)
	h.free()


func test_far_range_and_layers_reach_both_versions() -> void:
	var h := _person("v1-s3-h0-c0-f0-t0-p0-b1")
	h.set_far_range(40.0)
	assert_eq(h.far_instance().visibility_range_end, 40.0)
	assert_eq(h.mesh_instance().visibility_range_end, StandInHuman.lod_distance())
	h.set_layers(4)
	assert_eq(h.far_instance().layers, 4)
	h.set_shadows(false)
	assert_eq(h.far_instance().cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	h.set_accent(Color.GREEN)
	assert_eq((h.far_instance().get_surface_override_material(1) as StandardMaterial3D).albedo_color, Color.GREEN)
	h.free()


func test_low_tier_switches_nearer_and_capsules_have_no_far_version() -> void:
	assert_true(StandInHuman.LOD_M_LOW < StandInHuman.LOD_M)
	var h := StandInHuman.new()
	h.sculpted = false
	add_child(h)
	assert_true(h.far_instance() == null)
	h.set_far_range(30.0)
	assert_eq(h.mesh_instance().visibility_range_end, 30.0)
	h.free()


func test_same_look_builds_once() -> void:
	var a := _person("v1-s4-h6-c2-f4-t2-p2-b1")
	var b := _person("v1-s4-h6-c2-f4-t2-p2-b1")
	assert_true(a.far_instance().mesh == b.far_instance().mesh, "cached like the near mesh")
	a.free()
	b.free()
