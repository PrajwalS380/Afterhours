extends "res://tests/test_case.gd"
## SYS-W15 part 3 (D-1193): hair as cards over the cap, 11 styles, drawn only up close and without shadows; old
## look codes keep their hair; a cap hides the cards except the parts that hang below it.


func test_eleven_styles_and_old_codes_keep_their_hair() -> void:
	assert_true(AvatarRecipe.HAIR_STYLES.size() >= 10, "10+ styles (gap plan)")
	assert_eq(AvatarRecipe.HAIR_STYLES.slice(0, 6), ["short", "buzz", "long", "bun", "curly", "bald"], "old order kept")
	assert_eq(AvatarRecipe.from_code("v1-s3-h4-c0-f0-t0-p0-b1").hair_style, 4, "an old code still means curly")
	assert_eq(AvatarRecipe.HAIR_STYLES[AvatarRecipe.from_code("v1-h9").hair_style], "undercut")


func test_every_style_builds() -> void:
	for style in AvatarRecipe.HAIR_STYLES:
		var m := HairCards.build(Vector3(0, 1.65, 0), 3, style, Color.BLACK)
		if HairCards.has_cards(style):
			assert_eq(m.get_surface_count(), 1, "%s: one draw" % style)
			var verts: PackedVector3Array = m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			assert_true(verts.size() > 0, "%s: has cards" % style)
			for v in verts:
				assert_between(v.y, 1.2, 1.95, "%s: hair stays between the shoulders and above the head" % style)
		else:
			assert_eq(m.get_surface_count(), 0, "%s: the cap alone" % style)


func test_long_hair_hangs_and_nothing_covers_the_face() -> void:
	var cards := HairCards.cards_for("long")
	var hanging := cards.filter(func(c: Dictionary) -> bool: return float(c.get("drop", 0.0)) > 0.2)
	assert_true(hanging.size() >= 8, "long hair hangs down the back and sides")
	for c: Dictionary in hanging:
		assert_true((c.to as Vector3).z > -0.6, "no long card hangs in front of the face")


func test_a_cap_leaves_only_what_hangs_below_it() -> void:
	var full := HairCards.build(Vector3(0, 1.65, 0), 3, "long", Color.BLACK)
	var capped := HairCards.build(Vector3(0, 1.65, 0), 3, "long", Color.BLACK, true)
	var a: int = full.surface_get_array_len(0)
	var b: int = capped.surface_get_array_len(0)
	assert_true(b > 0 and b < a, "fewer cards under a cap (%d < %d)" % [b, a])
	assert_eq(HairCards.build(Vector3(0, 1.65, 0), 3, "short", Color.BLACK, true).get_surface_count(), 0, "short hair hides under a cap")


func test_cards_on_people_up_close_only() -> void:
	var h := StandInHuman.new()
	h.hair_style = "ponytail"
	add_child(h)
	var hair := h.find_child("HairCards", true, false) as MeshInstance3D
	assert_true(hair != null, "a ponytail has cards")
	assert_true(hair.visibility_range_end <= 18.0, "drawn up close only (LOD1+ stays within budget)")
	assert_eq(hair.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow pass for hair")
	h.queue_free()
	var bald := StandInHuman.new()
	bald.hair_style = "bald"
	add_child(bald)
	assert_true(bald.find_child("HairCards", true, false) == null, "no cards for bald")
	bald.queue_free()


func test_side_part_comes_through_from_the_character_record() -> void:
	var r := CharacterRecord.new()
	r.data.hair.style = "hair_side_part"
	assert_eq(AvatarRecipe.HAIR_STYLES[AvatarRecipe.from_code(r.to_code()).hair_style], "side_part")
