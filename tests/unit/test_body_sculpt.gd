extends "res://tests/test_case.gd"
## The realistic body (SYS-W15 v1, D-1142): sculpted skin on the same skeleton, both figures, every hair style,
## smooth joint weights, the frame budget (AVA-011) and old recipe codes still working.


func _person(code: String) -> StandInHuman:
	var h := StandInHuman.new()
	AvatarRecipe.from_code(code).apply_to(h)
	add_child(h)
	return h


func test_old_codes_keep_their_look_and_figure_round_trips() -> void:
	var old := AvatarRecipe.from_code("v1-s3-h0-c0-f0-t0-p0-b1")
	assert_eq(old.figure, 0, "codes from before SYS-W15 are figure 0")
	assert_eq(old.to_code(), "v1-s3-h0-c0-f0-t0-p0-b1", "and keep their exact code")
	var two := AvatarRecipe.from_code("v1-s3-h0-c0-f0-t0-p0-b1-m2-g1")
	assert_eq(two.figure, 1)
	assert_eq(two.mask, 2)
	assert_eq(AvatarRecipe.from_code(two.to_code()).to_code(), two.to_code())
	assert_true("v1-s7-h5-c7-f3-t7-p5-b2-m3-g1".length() <= 32, "longest code fits the profile field")


func test_every_style_builds_within_budget() -> void:
	for g in BodySculpt.FIGURES.size():
		for hs in AvatarRecipe.HAIR_STYLES.size():
			for f in AvatarRecipe.FACIAL.size():
				var h := _person("v1-s2-h%d-c1-f%d-t2-p1-b%d-g%d" % [hs, f, (hs + f) % 3, g])
				var mesh := h.mesh_instance().mesh
				assert_eq(mesh.get_surface_count(), 2, "body + sash: 2 draw calls")
				var verts := 0
				var tris := 0
				for s in 2:
					var a := mesh.surface_get_arrays(s)
					verts += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
					tris += (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				assert_true(verts < 4000 and tris < 7000, "AVA-011 budget: %d verts, %d triangles" % [verts, tris])
				h.free()


func test_joints_blend_between_bones_and_weights_sum_to_one() -> void:
	var h := _person("v1-s3-h1-c0-f0-t0-p0-b1")
	var a := h.mesh_instance().mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
	var shared := {}
	for v in weights.size() / 4:
		var sum := weights[v * 4] + weights[v * 4 + 1] + weights[v * 4 + 2] + weights[v * 4 + 3]
		assert_near(sum, 1.0, 0.001)
		if weights[v * 4 + 1] > 0.05:
			shared[[bones[v * 4], bones[v * 4 + 1]]] = true
	for pair in [["hip_l", "knee_l"], ["shoulder_r", "elbow_r"], ["hips", "torso"], ["torso", "neck"]]:
		assert_true(shared.has([h._bone[pair[0]], h._bone[pair[1]]]), "%s bends smoothly into %s" % pair)
	h.free()


func test_face_features_sit_on_the_sculpted_head() -> void:
	# The face mesh (eyes, lids, mouth) is placed on StandInFace's ellipsoid; the sculpt must stay close to it there.
	var s := BodySculpt.new()
	for spot in [Vector2(-0.032, 0.117), Vector2(0.032, 0.117), Vector2(0.0, 0.056), Vector2(0.02, 0.056)]:
		var on := StandInFace.on_head(spot.x, spot.y, 0.0)
		var best := INF
		for i in 60:
			for j in 120:
				var p := s.head_point(PI * (0.3 + 0.4 * i / 60.0), lerpf(-0.8, 0.8, j / 120.0))
				best = minf(best, p.distance_to(on))
		assert_true(best < 0.006, "the head surface is within 6 mm of the feature at %s (%.4f)" % [spot, best])


func test_same_look_shares_a_mesh_but_not_team_colours() -> void:
	var a := _person("v1-s1-h3-c2-f0-t4-p2-b0-g1")
	var b := _person("v1-s1-h3-c2-f0-t4-p2-b0-g1")
	assert_true(a.mesh_instance().mesh == b.mesh_instance().mesh, "built once per look")
	a.set_accent(Color.RED)
	b.set_accent(Color.CYAN)
	assert_true(a.mesh_instance().get_surface_override_material(1) != b.mesh_instance().get_surface_override_material(1))
	assert_eq((a.mesh_instance().get_surface_override_material(1) as StandardMaterial3D).albedo_color, Color.RED)
	a.free()
	b.free()


func test_figures_differ_but_hitbox_height_does_not() -> void:
	var one := _person("v1-s3-h0-c0-f0-t0-p0-b1")
	var two := _person("v1-s3-h0-c0-f0-t0-p0-b1-g1")
	assert_true(one.mesh_instance().mesh != two.mesh_instance().mesh)
	assert_near(one.mesh_instance().mesh.get_aabb().size.y, two.mesh_instance().mesh.get_aabb().size.y, 0.03,
		"same height: looks only")
	one.free()
	two.free()
