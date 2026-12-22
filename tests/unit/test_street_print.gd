extends "res://tests/test_case.gd"
## C-07 (D-3009, D-3010): posters, painted adverts and shutters on LAST CALL's streets.


func _row(n: int, w := 7.5) -> Array:
	var out := []
	for i in n:
		out.append({"shop": true, "front": Vector3(1, 0, 0), "along": Vector3(0, 0, 1), "group": "shops_t", "sector": "docks",
			"c": Vector3(0, 0, i * w), "w": 9.0, "d": w, "height": 6.0, "mat": "shop_a", "roof_access": false})
	return out


func test_only_the_two_outer_walls_of_a_row_show() -> void:
	var ends := ShopFace.row_ends(_row(4))
	assert_eq(ends.size(), 2, "a row has two end walls")
	assert_true(ends.has(WallWear.edge_key(Vector3(0, 0, -3.75))))
	assert_true(ends.has(WallWear.edge_key(Vector3(0, 0, 26.25))))


func test_no_paper_over_doors_and_none_between_houses() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var seen := 0
	for round_ in 12:
		var b := BuildingParts.Batch.new()
		var houses := _row(4)
		var ends := ShopFace.row_ends(houses)
		var gaps := houses.map(func(h: Dictionary) -> Vector3: return (h.c as Vector3) + Vector3(4.5, 0, -1.5))
		for h: Dictionary in houses:
			WallWear.add(b, h, {}, rng, gaps, ends)
		if not b._parts["shops_t"].has("print"):
			continue
		var marks: PackedColorArray = b._parts["shops_t"]["print"][2]
		var at: PackedVector3Array = b._parts["shops_t"]["print"][0]
		for i in at.size():
			var v := at[i]
			if absf(marks[i].g - 0.15) < 0.02:                   # moss grows from the ground
				assert_true(v.y > -0.01 and v.y < 0.8, "moss stays low (%.2f)" % v.y)
			else:
				seen += 1
				assert_true(v.y > 0.4 and v.y < 2.9, "at eye height, not under the eaves (%.2f)" % v.y)
			if v.x > 4.6 and v.z > -3.6 and v.z < 26.1:      # on the fronts
				for g: Vector3 in gaps:
					if absf(v.z - g.z) < 1.1:
						assert_true(false, "paper across a shutter at %s" % v)
			elif absf(v.x) < 4.4:                            # on side walls: only the outer ones
				assert_true(v.z < -3.75 or v.z > 26.25, "paper inside a shared wall at %s" % v)
	assert_true(seen > 100, "there is paper on the walls (%d)" % seen)


func test_the_sheet_has_a_place_for_everything_and_no_two_overlap() -> void:
	var all: Array[Rect2] = []
	for i in StreetPrint.POSTERS:
		all.append(StreetPrint.poster_uv(i))
	for i in StreetPrint.ADS:
		all.append(StreetPrint.ad_uv(i))
	for i in StreetPrint.NAMES:
		all.append(StreetPrint.name_uv(i))
	for i in all.size():
		assert_true(Rect2(0, 0, 1.0001, 1.0001).encloses(all[i]), "on the sheet")
		for j in i:
			assert_false(all[i].intersects(all[j]), "%d over %d" % [i, j])


func test_a_shutter_is_one_draw_and_its_marked_parts_are_there() -> void:
	var m := BuildingParts.unit_mesh("door_shutter_down")
	assert_eq(m.get_surface_count(), 1, "frame, curtain, lock and light under it: one draw")
	assert_eq((m.surface_get_material(0) as ShaderMaterial).shader.resource_path.get_file(), "shutter.gdshader")
	var marks := {}
	for uv in m.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
		marks[int(round(uv.y / 10.0)) * 10] = true
	for want in [0, 10, 20, 30, 40]:
		assert_true(marks.has(want), "part %d" % want)


func test_clutter_faces_outwards_when_mirrored() -> void:
	var part := ShopFace._design("clutter|4", func(k: PartKit) -> void: ShopFace._clutter(k, 4))
	var acc := ShopFace._empty()
	ShopFace._stamp_turned(acc, part[1], Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3(3, 0, 0)))
	var v: PackedVector3Array = acc[0]
	var n: PackedVector3Array = acc[1]
	var wrong := 0
	for i in range(0, v.size(), 3):
		if (v[i + 2] - v[i]).cross(v[i + 1] - v[i]).dot(n[i] + n[i + 1] + n[i + 2]) < -1e-7:
			wrong += 1
	assert_eq(wrong, 0, "every face still looks out")


func test_some_end_walls_carry_a_painted_advert() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5150
	var ads := 0
	for i in 10:
		var b := BuildingParts.Batch.new()
		var houses := _row(3)
		for h: Dictionary in houses:
			WallWear.add(b, h, {}, rng, [], ShopFace.row_ends(houses))
		var acc: Array = b._parts["shops_t"].get("print", [[], [], [], [], []])
		for k in acc[2].size():
			if absf(acc[2][k].g - 0.6) < 0.01 and k % 6 == 0:
				ads += 1
	assert_true(ads >= 5 and ads < 20, "%d of 20 end walls" % ads)
