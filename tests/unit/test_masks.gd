extends "res://tests/test_case.gd"
## AVA-013: a selectable mask that strangers (below Reveal Level 1) see instead of the face.


func test_mask_is_part_of_the_code_and_old_codes_stay_the_same() -> void:
	var old := "v1-s3-h2-c5-f0-t4-p1-b0"
	assert_eq(AvatarRecipe.from_code(old).to_code(), old, "no mask part for the default mask")
	var r := AvatarRecipe.from_code(old + "-m3")
	assert_eq(r.mask, 3)
	assert_eq(r.to_code(), old + "-m3")
	assert_true(r.to_code().length() <= 32, "fits the avatar id")
	assert_eq(AvatarRecipe.from_code(old + "-m99").mask, 0, "unknown → default")


func test_masked_until_connected() -> void:
	assert_true(AvatarRecipe.masked_at(0))
	assert_false(AvatarRecipe.masked_at(1))
	assert_false(AvatarRecipe.masked_at(5))


func test_mask_goes_on_the_person() -> void:
	var r := AvatarRecipe.from_code("v1-s3-h2-c5-f0-t4-p1-b0-m1")
	var h := StandInHuman.new()
	r.apply_masked(h)
	assert_eq(h.mask_style, "cat")
	r.apply_to(h)
	assert_eq(h.mask_style, "", "the face, for connections")
	h.mask_style = "fox"
	add_child(h)
	await get_tree().process_frame
	var plain := StandInHuman.new()
	add_child(plain)
	await get_tree().process_frame
	assert_true(h._mesh.mesh.get_faces().size() > plain._mesh.mesh.get_faces().size(), "the mask adds shapes")
	h.free()
	plain.free()


func test_strangers_in_a_match_are_masked_and_i_am_not() -> void:
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	b.set_avatar("v1-s3-h2-c5-f0-t4-p1-b0-m2")
	add_child(b)
	await get_tree().process_frame
	if b.human:
		assert_eq(b.human.mask_style, "plain")
		b.set_avatar("v1-s3-h2-c5-f0-t4-p1-b0-m2", true)
		assert_eq(b.human.mask_style, "", "my own body shows my face")
	else:
		assert_false(b.shows_face)
	b.free()


func test_creator_picks_a_mask_and_previews_it() -> void:
	Settings.load_from_disk("user://test_masks_settings.cfg")
	var c := AvatarCreator.new()
	add_child(c)
	await get_tree().process_frame
	c.set_part("mask", 3)
	assert_eq(c.recipe.mask, 3)
	assert_true(c.preview_masked)
	assert_eq(c._preview.person.mask_style, "neon")
	c.set_part("skin", 1)
	assert_false(c.preview_masked, "back to the face")
	c.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute("user://test_masks_settings.cfg")
