extends "res://tests/test_case.gd"
## AVA-008 (D-1181): three saved outfits; one tap wears one; kept on the account.


class Api:
	var slots := {"combat": "", "date": "v1-s2-h3-c1-f0-t4-p2-b1", "crew": ""}
	var saved_profile: Array = []

	func signed_in() -> bool:
		return true

	func outfit_slots_get() -> Dictionary:
		return {"ok": true, "data": {"slots": slots.duplicate()}}

	func outfit_slot_save(slot: String, code: String) -> Dictionary:
		slots[slot] = code
		return {"ok": true, "data": {"ok": true, "slots": slots.duplicate()}}

	func profile_update(fields: Dictionary) -> Dictionary:
		saved_profile.append(fields)
		return {"ok": true, "data": {}}


func test_slots_show_save_and_wear() -> void:
	var before = Settings.get_value("profile", "avatar")
	var api := Api.new()
	var c := AvatarCreator.new()
	c.api = api
	add_child(c)
	for i in 3:
		await get_tree().process_frame
	assert_eq(c.outfit_slots.get("date"), "v1-s2-h3-c1-f0-t4-p2-b1")
	assert_true(c.find_child("Wear_date", true, false) != null, "a saved slot can be worn")
	assert_true(c.find_child("Wear_combat", true, false) == null, "an empty slot can't")
	var shown := c.recipe.to_code()
	await c.save_outfit("combat")
	assert_eq(api.slots.combat, shown, "the look on screen is kept in the slot")
	await c.wear_outfit("date")
	assert_eq(c.recipe.to_code(), "v1-s2-h3-c1-f0-t4-p2-b1")
	assert_eq(api.saved_profile.back(), {"avatar_id": "v1-s2-h3-c1-f0-t4-p2-b1"}, "one tap: worn and saved")
	c.free()
	Settings.set_value("profile", "avatar", before if before != null else "")
