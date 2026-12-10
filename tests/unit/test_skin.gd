extends "res://tests/test_case.gd"
## Skin (AVA-004): 12 tones from very light to very deep, three undertones, and optional detail (freckles,
## moles, a scar, age lines) that the shader draws — all in the look code and the character record.


func _person(r: AvatarRecipe) -> StandInHuman:
	var h := StandInHuman.new()
	r.apply_to(h)
	add_child(h)
	return h


func test_twelve_tones_light_to_deep() -> void:
	assert_eq(AvatarRecipe.SKIN.size(), 12)
	assert_eq(AvatarRecipe.SKIN_ORDER.size(), 12)
	var seen := {}
	var last := 2.0
	for i in AvatarRecipe.SKIN_ORDER:
		seen[i] = true
		var c: Color = AvatarRecipe.SKIN[i]
		assert_true(c.get_luminance() < last, "SKIN_ORDER goes light to deep")
		last = c.get_luminance()
	assert_eq(seen.size(), 12, "every tone once")


func test_codes_round_trip_tone_undertone_and_detail() -> void:
	for skin in 12:
		for u in 3:
			for d in [0, 1, 5, 15]:
				var r := AvatarRecipe.new()
				r.skin = skin
				r.undertone = u
				r.skin_detail = d
				var back := AvatarRecipe.from_code(r.to_code())
				assert_eq([back.skin, back.undertone, back.skin_detail], [skin, u, d], r.to_code())
				r.set_face("jaw", 0)   # v2 codes carry them too
				var code := r.to_code()
				assert_true(code.begins_with("v2-") and code.length() <= 32, code)
				back = AvatarRecipe.from_code(code)
				assert_eq([back.skin, back.undertone, back.skin_detail], [skin, u, d], code)
	assert_eq(AvatarRecipe.new().to_code().find("-u"), -1, "defaults keep old codes unchanged")


func test_undertones_shift_the_tone_a_little() -> void:
	var c: Color = AvatarRecipe.SKIN[3]
	var warm := AvatarRecipe.skin_with_undertone(c, "warm")
	var cool := AvatarRecipe.skin_with_undertone(c, "cool")
	assert_eq(AvatarRecipe.skin_with_undertone(c, "neutral"), c)
	assert_true(warm.b < c.b and cool.b > c.b)
	assert_true(absf(warm.get_luminance() - c.get_luminance()) < 0.05, "same depth, different warmth")


func test_detail_reaches_the_mesh() -> void:
	var r := AvatarRecipe.new()
	r.set_detail("freckles", true)
	r.set_detail("scar", true)
	assert_true(r.has_detail("freckles") and r.has_detail("scar") and not r.has_detail("moles"))
	var h := _person(r)
	assert_eq(h.skin_detail, r.skin_detail)
	var uv: PackedVector2Array = h.mesh_instance().mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	assert_eq(int(uv[0].y), r.skin_detail, "the shader reads the bits from UV.y")
	h.free()
	r.set_detail("freckles", false)
	assert_false(r.has_detail("freckles"))


func test_creator_detail_toggles() -> void:
	var c := AvatarCreator.new()
	add_child(c)
	c.set_recipe(AvatarRecipe.new())   # whatever look this device saved before
	for id in AvatarRecipe.SKIN_DETAILS:
		var b: Button = c.find_child("Detail_" + id, true, false)
		assert_true(b != null, id)
		assert_false(b.button_pressed, "off by default")
	(c.find_child("Detail_moles", true, false) as Button).button_pressed = true
	assert_true(c.recipe.has_detail("moles"))
	assert_eq(AvatarRecipe.from_code(c.recipe.to_code()).skin_detail, c.recipe.skin_detail)
	c.free()


func test_record_skin_reaches_the_look() -> void:
	var rec := CharacterRecord.new()
	rec.set_value("skin/freckles", 0.8)
	rec.set_value("skin/wrinkles", 0.6)
	rec.set_value("skin/undertone", "warm")
	rec.set_value("skin/tone", 1.0)
	var back := AvatarRecipe.from_code(rec.to_code())
	assert_true(back.has_detail("freckles") and back.has_detail("age") and not back.has_detail("scar"))
	assert_eq(AvatarRecipe.UNDERTONES[back.undertone], "warm")
	assert_eq(back.skin, AvatarRecipe.SKIN_ORDER[11], "deepest tone")
