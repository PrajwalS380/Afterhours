extends "res://tests/test_case.gd"
## SYS-W15 v1 (D-1191): people are one shaped skin, not capsules. Every ring has real measurements, rings at a
## joint are weighted to both bones (no gaps when knees and elbows bend), weights add up to 1, and the body still
## costs the same two draw calls.


func test_rings_are_real_measurements_and_weights_add_up() -> void:
	var lofts: Array = []
	for cut in BodyLoft.CUTS:
		lofts.append_array(BodyLoft.all(1.0, cut))
	for loft in lofts:
		for r: Array in loft[0]:
			assert_between(float(r[1]), 0.002, 0.2, "half-width in metres (a fingertip's is ~2.5 mm)")
			assert_between(float(r[2]), 0.002, 0.2, "half-depth in metres")
			var total := 0.0
			for b in (r[4] as Dictionary):
				assert_true(StandInHuman.BONES.any(func(x: Array) -> bool: return x[0] == b), "%s is a bone" % b)
				total += float(r[4][b])
			assert_near(total, 1.0, 0.001, "weights add up to 1")
			assert_true(r[3] in BodyLoft.KIND.keys() and r[3] != "plain" and r[3] != "hair", "colour key")


func test_knees_and_elbows_blend_two_bones() -> void:
	var blended := {}
	for loft in BodyLoft.all(1.0):
		for r: Array in loft[0]:
			if (r[4] as Dictionary).size() >= 2:
				for b in r[4]:
					blended[b] = true
	for b in ["hip_l", "knee_l", "shoulder_r", "elbow_r", "hips", "torso", "neck", "head"]:
		assert_true(blended.has(b), "%s shares a ring with its neighbour" % b)


func test_body_is_one_skin_in_two_draws() -> void:
	var h := StandInHuman.new()
	add_child(h)
	var m := h.mesh_instance()
	assert_eq(m.mesh.get_surface_count(), 2, "body + strap, as before")
	var aabb := m.mesh.get_aabb()
	assert_between(aabb.size.y, 1.7, 1.9, "about 1.78 m tall")
	assert_between(aabb.size.x, 0.4, 0.75, "shoulders and hands, not wider")
	h.queue_free()


func test_build_changes_width_only() -> void:
	var slim: Array = BodyLoft.torso(0.88)
	var broad: Array = BodyLoft.torso(1.14)
	assert_true(float(broad[3][1]) > float(slim[3][1]), "broad is wider")
	assert_eq((broad[3][0] as Vector3).y, (slim[3][0] as Vector3).y, "same height")


func test_skin_cloth_and_shoes_shade_differently_in_one_draw() -> void:
	assert_true(StandInHuman.body_material(false) is ShaderMaterial, "Medium/High: the people shader")
	assert_true(StandInHuman.body_material(true) is StandardMaterial3D, "Low: one plain material")
	var h := StandInHuman.new()
	add_child(h)
	var arrays := h.mesh_instance().mesh.surface_get_arrays(0)
	var kinds := {}
	for c: Color in arrays[Mesh.ARRAY_COLOR]:
		kinds[roundi(c.a * 10.0)] = true
	for k in [8, 6, 4, 2, 0]:
		assert_true(kinds.has(k), "surface kind 0.%d is in the body" % k)
	assert_true(arrays[Mesh.ARRAY_TANGENT] != null, "tangents for the cloth weave")
	h.queue_free()
