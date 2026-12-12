extends "res://tests/test_case.gd"
## AVA-007 wardrobe slots (D-1200): shoes, headwear, eyewear and accessories in the look code and on the body.


func test_codes_stay_short_and_old_codes_unchanged() -> void:
	var r := AvatarRecipe.from_code("v1-s3-h10-c5-f0-t4-p1-b0-m3-k3")
	assert_eq(r.to_code(), "v1-s3-h10-c5-f0-t4-p1-b0-m3-k3", "no slot set: the old code, unchanged")
	r.headwear = 2
	r.eyewear = 1
	r.shoes = 1
	r.accessory = 3
	var code := r.to_code()
	assert_true(code.begins_with("v2-"))
	assert_true(code.length() <= 32, "fits the profile's avatar id")
	assert_true(RegEx.create_from_string("^[a-z0-9_\\-]{0,32}$").search(code) != null)
	var back := AvatarRecipe.from_code(code)
	for f in AvatarRecipe.FIELDS:
		assert_eq(back.get(f), r.get(f), f)
	var junk := AvatarRecipe.from_code("v2-zzzzzzzzzzzzz")
	assert_eq(junk.hair_style, 0, "out-of-range parts fall back")
	for i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var rr := AvatarRecipe.random(rng)
		assert_eq(AvatarRecipe.from_code(rr.to_code()).to_code(), rr.to_code())
		assert_true(rr.to_code().length() <= 32)


func _parts_count(h: StandInHuman) -> int:
	var m := h.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	return (m.mesh as ArrayMesh).surface_get_array_len(0)


func _person(set: Dictionary) -> StandInHuman:
	var h := StandInHuman.new()
	for k in set:
		h.set(k, set[k])
	add_child(h)
	return h


func test_every_slot_adds_something_and_shoes_change_shape() -> void:
	var base := _person({})
	var n0 := _parts_count(base)
	for set in [{"headwear": "beanie"}, {"headwear": "headband"}, {"eyewear": "shades"}, {"accessory": "watch"},
			{"accessory": "chain"}, {"accessory": "earrings"}]:
		var h := _person(set)
		assert_true(_parts_count(h) > n0, "%s adds vertices" % str(set))
		h.queue_free()
	var boot := _person({"shoes": "boot"})
	var b_aabb := (boot.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_aabb()
	assert_true(b_aabb.size.y > 1.0)
	boot.queue_free()
	base.queue_free()
	# boots stand taller at the toe box than loafers
	var tall := 0.0
	for st in ["boot", "loafer"]:
		var top := -1.0
		for ring: Array in BodyLoft.shoe(1.0, st):
			top = maxf(top, (ring[0] as Vector3).y + float(ring[2]))
		if st == "boot":
			tall = top
		else:
			assert_true(tall > top + 0.02, "boot higher than loafer")


func test_beanie_tucks_the_hair_cards_and_recipe_applies() -> void:
	var r := AvatarRecipe.new()
	r.hair_style = AvatarRecipe.HAIR_STYLES.find("long")
	r.headwear = AvatarRecipe.HEADWEAR.find("beanie")
	r.shoes = 2
	r.eyewear = 2
	r.accessory = 1
	var h := StandInHuman.new()
	r.apply_to(h)
	assert_eq([h.headwear, h.shoes, h.eyewear, h.accessory], ["beanie", "loafer", "shades", "watch"])
	var free_cards := HairCards.build(Vector3(0, 1.6, 0), 0, "long", Color.BLACK, false)
	var capped := HairCards.build(Vector3(0, 1.6, 0), 0, "long", Color.BLACK, true)
	assert_true(capped.surface_get_array_len(0) < free_cards.surface_get_array_len(0), "only the hanging hair shows under a beanie")
	h.free()
