extends "res://tests/test_case.gd"
## AVA-007 (D-1194): garment cuts on the shared body — jacket, tee (bare forearms), hoodie (hood), kurta (to the
## knees) — plus soles on every shoe; carried in the look code without changing old codes; the store and the
## character record pick the right cut. Looks only.


func _keys_below(rings: Array, y: float) -> Array:
	return rings.filter(func(r: Array) -> bool: return (r[0] as Vector3).y < y).map(func(r: Array) -> String: return r[3])


func test_tee_bares_the_forearms_with_a_hem() -> void:
	var tee: Array = BodyLoft.bare_below(BodyLoft.arm(1.0, 1.0), 1.30, 0.9)
	assert_false("top" in _keys_below(tee, 1.29), "no sleeve below the hem")
	var hem := tee.filter(func(r: Array) -> bool: return is_equal_approx((r[0] as Vector3).y, 1.30))
	assert_eq(hem.size(), 2, "a hem ring and the bare arm ring at the same height")
	var jacket: Array = BodyLoft.arm(1.0, 1.0)
	assert_true("top" in _keys_below(jacket, 1.0), "a jacket's sleeve reaches the wrist")


func test_each_cut_adds_its_parts() -> void:
	var count := func(cut: String) -> int: return BodyLoft.all(1.0, cut).size()
	assert_eq(count.call("hoodie"), count.call("jacket") + 1, "the hood")
	assert_eq(count.call("kurta"), count.call("jacket") + 1, "the kurta's long body")
	var kurta: Array = BodyLoft.kurta(1.0)
	assert_true((kurta[-1][0] as Vector3).y < 0.6, "a kurta reaches the knees")
	for r: Array in kurta:
		var total := 0.0
		for b in r[4]:
			total += float(r[4][b])
		assert_near(total, 1.0, 0.001)


func test_every_shoe_has_a_sole() -> void:
	var soles := BodyLoft.all(1.0).filter(func(l: Array) -> bool: return (l[0][0] as Array)[3] == "sole")
	assert_eq(soles.size(), 2)


func test_cut_in_the_look_code_keeps_old_codes() -> void:
	var old := "v1-s3-h2-c5-f0-t4-p1-b0"
	assert_eq(AvatarRecipe.from_code(old).to_code(), old, "an old code comes back unchanged")
	var r := AvatarRecipe.from_code(old)
	r.cut = 3
	assert_true(r.to_code().ends_with("-k3"))
	assert_true(r.to_code().length() <= 32, "fits the avatar id")
	assert_eq(AvatarRecipe.from_code(r.to_code()).cut, 3)
	var h := StandInHuman.new()
	r.apply_to(h)
	assert_eq(h.top_cut, "kurta")
	h.free()


func test_store_and_record_pick_the_cut() -> void:
	assert_eq(StorePreview.look_for({"id": "outfit_harbour_hoodie", "type": "outfit"}).top_cut, "hoodie")
	assert_eq(StorePreview.look_for({"id": "outfit_festival_kurta_x", "type": "outfit"}).top_cut, "kurta", "unknown outfits by name")
	assert_eq(StorePreview.look_for({"id": "hair_undercut_teal", "type": "hair"}).hair_style, "undercut")
	var rec := CharacterRecord.new()
	rec.data.outfit.outfit = "outfit_basic_tee"
	assert_eq(AvatarRecipe.from_code(rec.to_code()).cut, 1, "tee")
	var h := StandInHuman.new()
	rec.apply_to(h)
	assert_eq(h.top_cut, "tee")
	h.free()


func test_people_build_with_every_cut() -> void:
	for cut in BodyLoft.CUTS:
		var h := StandInHuman.new()
		h.top_cut = cut
		add_child(h)
		assert_eq(h.mesh_instance().mesh.get_surface_count(), 2, "%s: still 2 draws" % cut)
		h.queue_free()
