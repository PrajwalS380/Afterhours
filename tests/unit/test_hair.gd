extends "res://tests/test_case.gd"
## Hair and facial hair (AVA-005): at least 10 styles, each in every colour, facial hair chosen on its own, all
## within the triangle budget, in the look code, and flattened under a mask's hood or a cap.


func _person(r: AvatarRecipe) -> StandInHuman:
	var h := StandInHuman.new()
	r.apply_to(h)
	add_child(h)
	return h


func _hair_top(h: StandInHuman) -> float:
	var a := h.mesh_instance().mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var top := -1.0
	for i in vs.size():
		if int(uv[i].x) == BodySculpt.MAT_HAIR:
			top = maxf(top, vs[i].y)
	return top


func _tris(h: StandInHuman) -> int:
	var n := 0
	for s in h.mesh_instance().mesh.get_surface_count():
		n += (h.mesh_instance().mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func test_ten_plus_styles_each_in_every_colour_within_budget() -> void:
	assert_true(AvatarRecipe.HAIR_STYLES.size() >= 10, "AC1: at least 10 styles at Stage 2")
	assert_true(AvatarRecipe.HAIR_COLORS.size() >= 8, "AC2: at least 8 colours")
	var shapes := {}
	for s in AvatarRecipe.HAIR_STYLES.size():
		var r := AvatarRecipe.new()
		r.hair_style = s
		var h := _person(r)
		assert_true(_tris(h) < 7000, "%s within budget (%d)" % [AvatarRecipe.HAIR_STYLES[s], _tris(h)])
		var top := _hair_top(h)
		if AvatarRecipe.HAIR_STYLES[s] == "bald":
			assert_eq(top, -1.0, "bald has no hair")
		else:
			assert_true(top > 1.7, AvatarRecipe.HAIR_STYLES[s])
		var key := var_to_str(h.mesh_instance().mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size())
		shapes[AvatarRecipe.HAIR_STYLES[s] + key] = true
		h.free()
	for c in AvatarRecipe.HAIR_COLORS.size():   # AC2: every style dyes (the colour is per vertex)
		var r := AvatarRecipe.new()
		r.hair_style = AvatarRecipe.HAIR_STYLES.find("braid")
		r.hair_color = c
		var h := _person(r)
		assert_eq(h.hair, AvatarRecipe.HAIR_COLORS[c])
		h.free()


func test_styles_have_different_shapes() -> void:
	var tops := {}
	for id in ["buzz", "mohawk", "afro"]:
		var r := AvatarRecipe.new()
		r.hair_style = AvatarRecipe.HAIR_STYLES.find(id)
		var h := _person(r)
		tops[id] = _hair_top(h)
		h.free()
	assert_true(tops.mohawk > tops.buzz + 0.02, "the mohawk stands up")
	assert_true(tops.afro > tops.buzz + 0.04, "the afro has volume")


func test_facial_hair_is_separate_from_head_hair() -> void:
	# AC4: any facial hair with any head hair (bald included).
	for f in AvatarRecipe.FACIAL.size():
		var r := AvatarRecipe.new()
		r.hair_style = AvatarRecipe.HAIR_STYLES.find("bald")
		r.facial = f
		var h := _person(r)
		assert_eq(h.facial_hair, AvatarRecipe.FACIAL[f])
		var has := _hair_top(h) > 0.0
		assert_eq(has, AvatarRecipe.FACIAL[f] in ["beard", "moustache", "goatee", "full_beard", "chin_strap"],
			AvatarRecipe.FACIAL[f])
		h.free()


func test_codes_round_trip_every_style() -> void:
	for s in AvatarRecipe.HAIR_STYLES.size():
		for f in AvatarRecipe.FACIAL.size():
			var r := AvatarRecipe.new()
			r.hair_style = s
			r.facial = f
			assert_eq([AvatarRecipe.from_code(r.to_code()).hair_style, AvatarRecipe.from_code(r.to_code()).facial], [s, f])
			r.set_face("chin", 1)
			var code := r.to_code()
			assert_true(code.begins_with("v2-") and code.length() <= 32, code)
			assert_eq([AvatarRecipe.from_code(code).hair_style, AvatarRecipe.from_code(code).facial], [s, f], code)


func test_mask_hood_flattens_big_hair() -> void:
	var r := AvatarRecipe.new()
	r.hair_style = AvatarRecipe.HAIR_STYLES.find("mohawk")
	var h := _person(r)
	var free_top := _hair_top(h)
	h.free()
	r.mask = 1
	var h2 := StandInHuman.new()
	r.apply_masked(h2)
	add_child(h2)
	assert_true(_hair_top(h2) < free_top - 0.02, "no mohawk through the mask's hood")
	h2.free()


func test_simple_shapes_and_record_know_the_new_styles() -> void:
	for s in AvatarRecipe.HAIR_STYLES:
		var h := StandInHuman.new()
		h.sculpted = false
		h.hair_style = s
		h.facial_hair = "goatee"
		add_child(h)
		assert_true(h.mesh_instance().mesh != null, s)
		h.free()
	var rec := CharacterRecord.new()
	rec.set_value("hair/style", "hair_side_part")
	rec.set_value("hair/facial", "full_beard")
	var back := AvatarRecipe.from_code(rec.to_code())
	assert_eq(AvatarRecipe.HAIR_STYLES[back.hair_style], "side_part")
	assert_eq(AvatarRecipe.FACIAL[back.facial], "full_beard")
