extends "res://tests/test_case.gd"
## Garments (AVA-007 via SYS-W15): the cut of the top is real geometry — tee, jacket, hoodie, kurta — on every
## figure and build, travels in the look code, and comes from the character record's outfit.


func _person(code: String) -> StandInHuman:
	var h := StandInHuman.new()
	AvatarRecipe.from_code(code).apply_to(h)
	add_child(h)
	return h


func _verts_with(h: StandInHuman, c: Color, y_from: float, y_to: float) -> int:
	var a := h.mesh_instance().mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var n := 0
	for i in vs.size():
		if vs[i].y >= y_from and vs[i].y <= y_to and cs[i].is_equal_approx(c):
			n += 1
	return n


func test_every_cut_builds_on_every_body_within_budget() -> void:
	for st in AvatarRecipe.TOP_STYLES.size():
		for g in 2:
			for b in 3:
				var h := _person("v1-s2-h0-c0-f0-t1-p1-b%d-g%d-o%d" % [b, g, st])
				assert_eq(h.top_style, AvatarRecipe.TOP_STYLES[st])
				var tris := 0
				for s in 2:
					tris += (h.mesh_instance().mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				assert_true(tris < 7000, "budget (%d triangles)" % tris)
				h.free()


func test_tee_shows_forearms_and_kurta_reaches_the_thigh() -> void:
	var skin: Color = AvatarRecipe.SKIN[2]
	var top: Color = AvatarRecipe.TOP_COLORS[1]
	var jacket := _person("v1-s2-h0-c0-f0-t1-p1-b1")
	var tee := _person("v1-s2-h0-c0-f0-t1-p1-b1-o1")
	assert_eq(_verts_with(jacket, skin, 1.0, 1.2), 0, "jacket sleeves cover the forearms")
	assert_true(_verts_with(tee, skin, 1.0, 1.2) > 20, "a tee shows them")
	var kurta := _person("v1-s2-h0-c0-f0-t1-p1-b1-o3")
	assert_eq(_verts_with(jacket, top, 0.6, 0.8), 0)
	assert_true(_verts_with(kurta, top, 0.6, 0.8) > 20, "the kurta hangs to mid-thigh")
	for h in [jacket, tee, kurta]:
		h.free()


func test_codes_and_records_carry_the_cut() -> void:
	var r := AvatarRecipe.from_code("v1-s1-h0-c0-f0-t0-p0-b1-o2")
	assert_eq(r.top_style, 2)
	assert_eq(r.to_code(), "v1-s1-h0-c0-f0-t0-p0-b1-o2")
	assert_eq(AvatarRecipe.from_code("v1-s1-h0-c0-f0-t0-p0-b1").top_style, 0, "older codes wear the jacket")
	var rec := CharacterRecord.new()
	rec.data.outfit.outfit = "outfit_basic_kurta"
	assert_eq(AvatarRecipe.from_code(rec.to_code()).top_style, AvatarRecipe.TOP_STYLES.find("kurta"))
	var h := StandInHuman.new()
	rec.apply_to(h)
	assert_eq(h.top_style, "kurta")
	h.free()


func test_animation_still_bends_every_cut() -> void:
	for st in AvatarRecipe.TOP_STYLES.size():
		var h := _person("v1-s2-h0-c0-f0-t1-p1-b1-o%d" % st)
		h.driven = true
		h.pose = StandInHuman.Pose.CROUCH
		h.armed = true
		for i in 20:
			h._process(1.0 / 30.0)
		assert_between(h.hips_height(), 0.55, 0.7, "crouches in %s" % h.top_style)
		h.free()
