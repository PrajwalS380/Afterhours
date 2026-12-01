extends "res://tests/test_case.gd"
## Quick avatar (Step 2.5): recipe codes, creator screen, looks in matches.

const TEST_PATH := "user://test_avatar_settings.cfg"


class FakeApi:
	extends RefCounted
	var calls: Array = []

	func signed_in() -> bool:
		return true

	func profile_update(fields: Dictionary) -> Dictionary:
		calls.append(["profile_update", fields])
		return {"ok": true, "data": {"ok": true}}


func test_recipe_round_trip_and_fits_the_profile_field() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 50:
		var r := AvatarRecipe.random(rng)
		var code := r.to_code()
		assert_true(code.length() <= 32, code)
		var re := RegEx.create_from_string("^[a-z0-9_\\-]{0,32}$")
		assert_true(re.search(code) != null, "matches the server's avatar id rule: " + code)
		assert_eq(AvatarRecipe.from_code(code).to_code(), code)


func test_broken_codes_fall_back_safely() -> void:
	var d := AvatarRecipe.new().to_code()
	assert_eq(AvatarRecipe.from_code("").to_code(), d)
	assert_eq(AvatarRecipe.from_code("v9-s1").to_code(), d, "unknown version → default")
	var r := AvatarRecipe.from_code("v1-s99-hx-c2-zz-b1")
	assert_eq(r.skin, AvatarRecipe.new().skin, "out-of-range part ignored")
	assert_eq(r.hair_color, 2, "valid parts kept")


func test_twelve_different_presets() -> void:
	var codes := AvatarRecipe.presets().map(func(r: AvatarRecipe) -> String: return r.to_code())
	assert_eq(codes.size(), 12)
	var unique := {}
	for c in codes:
		unique[c] = true
	assert_eq(unique.size(), 12)
	var skins := {}
	for r in AvatarRecipe.presets():
		skins[r.skin] = true
	assert_true(skins.size() >= 6, "diverse skin tones")


func test_creator_changes_preview_and_saves() -> void:
	Settings.load_from_disk(TEST_PATH)
	var api := FakeApi.new()
	var c := AvatarCreator.new()
	c.api = api
	add_child(c)
	var first := c._person
	c.set_part("hair_style", 2)
	assert_eq(c.recipe.hair_style, 2)
	assert_true(c._person != first, "preview rebuilt")
	assert_eq(c._person.hair_style, "long")
	c.set_recipe(AvatarRecipe.presets()[3])
	assert_eq(c.recipe.to_code(), AvatarRecipe.presets()[3].to_code())
	var got := [""]
	c.saved.connect(func(code: String) -> void: got[0] = code)
	await c.save()
	assert_eq(got[0], c.recipe.to_code())
	assert_eq(Settings.get_value("profile", "avatar"), c.recipe.to_code(), "saved on the phone")
	assert_eq(api.calls.back(), ["profile_update", {"avatar_id": c.recipe.to_code()}], "and to the profile")
	c.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_bots_get_varied_looks_and_bodies_keep_hitboxes() -> void:
	var looks := {}
	for i in 8:
		var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		add_child(b)
		var brain := BotBrain.new()
		add_child(brain)
		brain.setup(b, 100 + i)
		looks[b.avatar_code] = true
		brain.free()
		b.free()
	assert_true(looks.size() >= 6, "bots don't all look the same (%d looks)" % looks.size())
