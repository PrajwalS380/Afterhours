extends "res://tests/test_case.gd"
## Wardrobe slots (AVA-007): trouser cuts, shoes, a jacket over the top, headwear, glasses and accessories, all
## sculpted on the shared skeleton, worn together on every body, in the look code, free in the creator.


func _person(code: String) -> StandInHuman:
	var h := StandInHuman.new()
	AvatarRecipe.from_code(code).apply_to(h)
	add_child(h)
	return h


func _verts(h: StandInHuman, pick: Callable) -> int:
	var a := h.mesh_instance().mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var n := 0
	for i in vs.size():
		if pick.call(vs[i], cs[i], int(uv[i].x)):
			n += 1
	return n


func _tris(h: StandInHuman) -> int:
	var n := 0
	for s in h.mesh_instance().mesh.get_surface_count():
		n += (h.mesh_instance().mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func test_everything_worn_together_on_every_body_within_budget() -> void:
	# AC1: every slot at once, on both figures and all three builds.
	for g in 2:
		for b in 3:
			for combo in ["-o1-q3-z1-j1-x2-w1-y1-a1", "-o2-q2-z2-j2-x5-w2-y3-a2", "-o3-q1-z0-j1-x0-w0-y2-a3"]:
				var h := _person("v1-s2-h3-c0-f2-t1-p1-b%d-g%d%s" % [b, g, combo])
				assert_true(_tris(h) < 8000, "budget (%d triangles)" % _tris(h))
				h.free()


func test_codes_round_trip_every_slot() -> void:
	var slots := {"bottom_style": AvatarRecipe.BOTTOM_STYLES, "shoe_style": AvatarRecipe.SHOE_STYLES,
		"outer": AvatarRecipe.OUTERS, "outer_color": AvatarRecipe.OUTER_COLORS, "headwear": AvatarRecipe.HEADWEAR,
		"glasses": AvatarRecipe.GLASSES, "accessory": AvatarRecipe.ACCESSORIES}
	for slot in slots:
		for v in (slots[slot] as Array).size():
			var r := AvatarRecipe.new()
			r.set(slot, v)
			assert_eq(AvatarRecipe.from_code(r.to_code()).get(slot), v, "%s v1" % slot)
			r.set_face("jaw", 6)
			var code := r.to_code()
			assert_true(code.length() <= 32, code)
			assert_eq(AvatarRecipe.from_code(code).get(slot), v, "%s v2 %s" % [slot, code])
	assert_eq(AvatarRecipe.new().to_code(), "v1-s3-h0-c0-f0-t0-p0-b1", "a plain look keeps its old code")


func test_shorts_show_the_legs_and_boots_cover_the_ankles() -> void:
	var skin: Color = AvatarRecipe.SKIN[2]
	var jeans := _person("v1-s2-h0-c0-f0-t1-p1-b1")
	var shorts := _person("v1-s2-h0-c0-f0-t1-p1-b1-q3")
	var shin := func(p: Vector3, c: Color, _m: int) -> bool: return p.y > 0.25 and p.y < 0.45 and c.is_equal_approx(skin)
	assert_eq(_verts(jeans, shin), 0)
	assert_true(_verts(shorts, shin) > 20, "bare shins")
	var high_shoe := func(p: Vector3, _c: Color, m: int) -> bool: return m == int(BodySculpt.MAT_SHOE) and p.y > 0.15
	assert_eq(_verts(jeans, high_shoe), 0, "sneakers stay low")
	var boots := _person("v1-s2-h0-c0-f0-t1-p1-b1-z1")
	assert_true(_verts(boots, high_shoe) > 10, "the boot shaft")
	for h in [jeans, shorts, boots]:
		h.free()


func test_open_jacket_shows_the_top_down_the_front() -> void:
	var top: Color = AvatarRecipe.TOP_COLORS[7]
	var jacket: Color = AvatarRecipe.OUTER_COLORS[3]
	var h := _person("v1-s2-h0-c0-f0-t7-p1-b1-o1-j1-x3")
	var chest_top := func(p: Vector3, c: Color, _m: int) -> bool: return p.y > 1.1 and p.y < 1.4 and p.z < -0.05 and c.is_equal_approx(top)
	var sleeve := func(p: Vector3, c: Color, _m: int) -> bool: return p.y > 1.0 and p.y < 1.2 and absf(p.x) > 0.2 and c.is_equal_approx(jacket)
	assert_true(_verts(h, chest_top) > 5, "the top shows between the open fronts")
	assert_true(_verts(h, sleeve) > 10, "jacket sleeves over the tee's bare arms")
	h.free()


func test_headwear_glasses_and_accessories_are_where_they_belong() -> void:
	var hair_top := func(h: StandInHuman) -> float:
		var top := -1.0
		var a := h.mesh_instance().mesh.surface_get_arrays(0)
		for i in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			if int(a[Mesh.ARRAY_TEX_UV][i].x) == int(BodySculpt.MAT_HAIR):
				top = maxf(top, a[Mesh.ARRAY_VERTEX][i].y)
		return top
	var bare := _person("v1-s2-h10-c0-f0-t1-p1-b1")
	var capped := _person("v1-s2-h10-c0-f0-t1-p1-b1-w1")
	assert_true(hair_top.call(capped) < hair_top.call(bare) - 0.03, "the afro lies flat under the cap")
	var eyes := func(p: Vector3, _c: Color, m: int) -> bool: return (m == int(BodySculpt.MAT_HARD) or m == int(BodySculpt.MAT_SHOE)) and p.y > 1.6 and p.z < -0.08
	assert_eq(_verts(bare, eyes), 0)
	for y in [1, 2, 3]:
		var g := _person("v1-s2-h0-c0-f0-t1-p1-b1-y%d" % y)
		assert_true(_verts(g, eyes) > 40, "frames in front of the eyes (%s)" % AvatarRecipe.GLASSES[y])
		g.free()
	var watch := _person("v1-s2-h0-c0-f0-t1-p1-b1-a1")
	var wrist := func(p: Vector3, _c: Color, m: int) -> bool: return m == int(BodySculpt.MAT_HARD) and p.y > 0.94 and p.y < 0.98
	assert_true(_verts(watch, wrist) > 10)
	var chain := _person("v1-s2-h0-c0-f0-t1-p1-b1-a2")
	var chest := func(p: Vector3, _c: Color, m: int) -> bool: return m == int(BodySculpt.MAT_HARD) and p.y > 1.4 and p.y < 1.52
	assert_true(_verts(chain, chest) > 20)
	for h in [bare, capped, watch, chain]:
		h.free()


func test_creator_offers_every_slot_and_the_store_previews_use_them() -> void:
	var c := AvatarCreator.new()
	add_child(c)
	for part in ["bottom_style", "shoe_style", "outer", "outer_color", "headwear", "glasses", "accessory"]:
		assert_true(c._rows.has(part), "AC2: %s in the starter wardrobe" % part)
	c.set_part("glasses", 2)
	assert_eq(AvatarRecipe.from_code(c.recipe.to_code()).glasses, 2)
	c.free()
	assert_eq(StorePreview.look_for({"id": "acc_round_glasses"}).get("glasses"), "round")


func test_random_people_wear_varied_wardrobes() -> void:
	var seen := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 40:
		var r := AvatarRecipe.random(rng)
		seen["%d-%d-%d" % [r.outer, r.headwear, r.glasses]] = true
	assert_true(seen.size() > 8, "varied")
