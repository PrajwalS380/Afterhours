extends "res://tests/test_case.gd"
## AVA-008 saved outfits: 3 free slots, clothes only, one-tap wear, overwrite prompt, kept on the account.


class FakeApi:
	extends RefCounted
	var online := true
	var account: Array = []            ## [{slot, name, code}]
	var sets: Array = []

	func signed_in() -> bool:
		return online

	func outfits_get() -> Dictionary:
		return {"ok": true, "data": {"slots": 3, "outfits": account.duplicate(true)}}

	func outfits_set(slot: int, name: String, code: String) -> Dictionary:
		sets.append([slot, name, code])
		account = account.filter(func(o: Dictionary) -> bool: return o.slot != slot)
		if code != "":
			account.append({"slot": slot, "name": name.strip_edges(), "code": code})
		return {"ok": true, "data": {"ok": true, "outfits": account.duplicate(true)}}

	func profile_update(_f: Dictionary) -> Dictionary:
		return {"ok": true, "data": {}}


var _saved_outfits
var _saved_avatar


func _keep() -> void:
	_saved_outfits = Settings.get_value("profile", "outfits")
	_saved_avatar = Settings.get_value("profile", "avatar")
	Settings.set_value("profile", "outfits", [])


func _restore() -> void:
	Settings.set_value("profile", "outfits", _saved_outfits if _saved_outfits != null else [])
	Settings.set_value("profile", "avatar", _saved_avatar if _saved_avatar != null else "")


func _look(code := "v1-s2-h1-c1-f0-t3-p2-b1") -> AvatarRecipe:
	return AvatarRecipe.from_code(code)


func test_outfit_codes_hold_clothes_only() -> void:
	var a := _look()
	a.top_style = 2
	a.outer = 2
	a.headwear = 1
	a.glasses = 3
	var code := a.outfit_code()
	assert_true(AvatarRecipe.is_outfit_code(code), code)
	var b := _look("v1-s9-h4-c3-f2-t0-p0-b0")
	var body_before := [b.skin, b.hair_style, b.hair_color, b.facial, b.build, b.figure, b.height, b.face.duplicate()]
	assert_true(b.wear_outfit(code))
	for f: String in AvatarRecipe.OUTFIT_FIELDS:
		assert_eq(b.get(f), a.get(f), f)
	assert_eq([b.skin, b.hair_style, b.hair_color, b.facial, b.build, b.figure, b.height, b.face], body_before,
		"body, face, skin and hair stay")
	assert_false(b.wear_outfit("v1-s2"), "not an outfit")
	assert_false(b.wear_outfit("o1-zz"), "too short")


func test_an_item_no_longer_offered_shows_the_starter_item() -> void:
	var b := _look()
	var code := "o1-" + "z".repeat(AvatarRecipe.OUTFIT_FIELDS.size())   # every choice past the end
	assert_true(b.wear_outfit(code))
	for f: String in AvatarRecipe.OUTFIT_FIELDS:
		assert_eq(b.get(f), 0, f)


func _panel(api: FakeApi, look: Array) -> OutfitsPanel:
	var p := OutfitsPanel.new()
	p.api = api
	p.get_recipe = func() -> AvatarRecipe: return look[0]
	p.wear = func(r: AvatarRecipe) -> void: look[0] = r
	add_child(p)
	await get_tree().process_frame
	await get_tree().process_frame
	return p


func test_three_free_slots_save_and_wear_in_one_tap() -> void:
	_keep()
	var api := FakeApi.new()
	var look := [_look()]
	var p := await _panel(api, look)
	assert_eq(p.outfits.size(), 3, "AC1: three slots")
	look[0].outer = 2
	look[0].headwear = 2
	p._name.text = "Date night"
	assert_true(await p.save_slot(1))
	assert_eq(p.slot_name(1), "Date night")
	assert_eq(api.sets.back(), [1, "Date night", look[0].outfit_code()], "kept on the account (AC4)")
	look[0].outer = 0
	look[0].headwear = 0
	assert_true(p.wear_slot(1), "AC3: one tap")
	assert_eq(look[0].outer, 2)
	assert_eq(look[0].headwear, 2)
	assert_false(p.wear_slot(0), "an empty slot has nothing to wear")
	p.free()
	_restore()


func test_a_filled_slot_asks_before_it_is_replaced() -> void:
	_keep()
	var api := FakeApi.new()
	var look := [_look()]
	var p := await _panel(api, look)
	await p.save_slot(0)
	var first: String = p.outfits[0].code
	look[0].glasses = 3
	assert_false(await p.save_slot(0), "first tap only asks")
	assert_eq(p.outfits[0].code, first)
	assert_true(await p.save_slot(0), "second tap replaces")
	assert_eq(p.outfits[0].code, look[0].outfit_code())
	p.free()
	_restore()


func test_a_new_phone_gets_the_accounts_outfits_and_offline_saves_go_up() -> void:
	_keep()
	var api := FakeApi.new()
	api.account = [{"slot": 2, "name": "Crew colours", "code": "o1-3010020100"}]
	Settings.set_value("profile", "outfits", [{"name": "Offline fit", "code": "o1-1111111111"}, {}, {}])
	var p := await _panel(api, [_look()])
	await get_tree().process_frame
	assert_eq(p.slot_name(2), "Crew colours", "AC4: the account's outfit on this phone")
	assert_eq(p.slot_name(0), "Offline fit")
	assert_true(api.account.any(func(o: Dictionary) -> bool: return o.slot == 0 and o.code == "o1-1111111111"),
		"the phone-only slot went up to the account")
	assert_eq(OutfitsPanel.load_local()[2].get("code", ""), "o1-3010020100", "kept on the phone too")
	p.free()
	_restore()


func test_creator_shows_outfits_and_wearing_saves_the_look() -> void:
	_keep()
	var api := FakeApi.new()
	api.account = [{"slot": 0, "name": "Combat", "code": "o1-0000110000"}]
	var c := AvatarCreator.new()
	c.api = api
	add_child(c)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(c.outfits != null, "the wardrobe opens with the saved outfits")
	var got := [""]
	c.saved.connect(func(code: String) -> void: got[0] = code)
	c.outfits.wear_slot(0)
	await get_tree().process_frame
	assert_eq(c.recipe.outer, 1)
	assert_eq(got[0], c.recipe.to_code(), "worn at once: the look is saved")
	c.free()
	_restore()
