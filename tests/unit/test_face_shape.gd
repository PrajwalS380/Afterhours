extends "res://tests/test_case.gd"
## Face customization (AVA-003 via SYS-W15): every slider changes the face, the code stays small and round-trips,
## faces are symmetric unless asked, and the same recipe makes the same face on every tier.


func _arrays(h: StandInHuman) -> Array:
	var body: PackedVector3Array = h.mesh_instance().mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var face: PackedVector3Array = h._face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	return [body, face]


func _person(r: AvatarRecipe) -> StandInHuman:
	var h := StandInHuman.new()
	r.apply_to(h)
	add_child(h)
	return h


func test_every_slider_and_eye_colour_changes_the_face() -> void:
	var base := _person(AvatarRecipe.new())
	var plain := _arrays(base)
	base.free()
	for i in AvatarRecipe.FACE_SLIDERS.size():
		var r := AvatarRecipe.new()
		r.set_face(AvatarRecipe.FACE_SLIDERS[i], AvatarRecipe.FACE_STEPS - 1)
		var h := _person(r)
		var got := _arrays(h)
		assert_true(got[0] != plain[0] or got[1] != plain[1], "%s changes the face" % AvatarRecipe.FACE_SLIDERS[i])
		h.free()
	var e := AvatarRecipe.new()
	e.eye_color = 6
	var he := _person(e)
	var cols: PackedColorArray = he._face.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	assert_true(cols.has(AvatarRecipe.EYE_COLORS[6]), "the iris takes the eye colour")
	he.free()


func test_codes_stay_small_and_round_trip() -> void:
	var plain := AvatarRecipe.from_code("v1-s3-h0-c0-f0-t0-p0-b1")
	assert_eq(plain.to_code(), "v1-s3-h0-c0-f0-t0-p0-b1", "a default face keeps the old code")
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var re := RegEx.create_from_string("^[a-z0-9_\\-]{0,32}$")
	for i in 60:
		var r := AvatarRecipe.new()
		r.skin = rng.randi() % 8
		r.hair_style = rng.randi() % 6
		r.hair_color = rng.randi() % 8
		r.facial = rng.randi() % 4
		r.top = rng.randi() % 8
		r.bottom = rng.randi() % 6
		r.build = rng.randi() % 3
		r.mask = rng.randi() % 4
		r.figure = rng.randi() % 2
		r.eye_color = rng.randi() % 8
		r.height = rng.randi() % AvatarRecipe.HEIGHT_STEPS
		r.top_style = rng.randi() % AvatarRecipe.TOP_STYLES.size()
		for k in AvatarRecipe.FACE_SLIDERS.size():
			r.face[k] = rng.randi() % AvatarRecipe.FACE_STEPS
		var code := r.to_code()
		assert_true(re.search(code) != null, "fits the profile field (AC2): " + code)
		var back := AvatarRecipe.from_code(code)
		assert_eq(back.to_code(), code)
		assert_eq(back.face, r.face)
		assert_eq(back.eye_color, r.eye_color)
		assert_eq(back.height, r.height)
		assert_eq(back.top_style, r.top_style)
	assert_eq(AvatarRecipe.from_code("v2-zzzzzzzzzzzzz-0").to_code(), AvatarRecipe.new().to_code(), "too long → default")
	assert_eq(AvatarRecipe.from_code("v2-0-zzzzzzzzzzzz").to_code(), AvatarRecipe.new().to_code(), "too big → default")
	assert_eq(AvatarRecipe.from_code("v2-ab!c-1").to_code(), AvatarRecipe.new().to_code(), "junk → default")
	assert_eq(AvatarRecipe.from_code("v2-abc").to_code(), AvatarRecipe.new().to_code(), "missing part → default")


func test_faces_are_symmetric_unless_asked() -> void:
	var r := AvatarRecipe.new()
	r.set_face("nose_length", 7)
	r.set_face("eye_tilt", 1)
	r.set_face("jaw", 2)
	var h := _person(r)
	assert_true(_mirrored(h._face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]), "symmetric face mesh (AC3)")
	h.free()
	r.set_face("asymmetry", AvatarRecipe.FACE_STEPS - 1)
	var a := _person(r)
	assert_false(_mirrored(a._face.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]), "the asymmetry slider breaks it")
	a.free()


func _mirrored(verts: PackedVector3Array) -> bool:
	var keys := {}
	for v in verts:
		keys[Vector3i(roundi(v.x * 20000.0), roundi(v.y * 20000.0), roundi(v.z * 20000.0))] = true
	for v in verts:
		var m := Vector3i(roundi(-v.x * 20000.0), roundi(v.y * 20000.0), roundi(v.z * 20000.0))
		var found := false
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					if keys.has(m + Vector3i(dx, dy, dz)):
						found = true
		if not found:
			return false
	return true


func test_same_face_on_every_tier() -> void:
	var r := AvatarRecipe.from_code(AvatarRecipe.from_code("v1-s2-h1-c0-f0-t0-p0-b1").to_code())
	r.set_face("cheeks", 8)
	r.set_face("lips", 1)
	var got := []
	for tier in ["low", "high"]:
		Settings.set_value("graphics", "quality_tier", tier)
		Graphics.refresh()
		StandInHuman._mesh_cache.clear()
		StandInHuman._face_cache.clear()
		var h := _person(r)
		got.append(_arrays(h))
		h.free()
	Settings.set_value("graphics", "quality_tier", "medium")
	Graphics.refresh()
	assert_eq(got[0][0], got[1][0], "same head (AC4)")
	assert_eq(got[0][1], got[1][1], "same face features (AC4)")


func test_creator_face_sliders_zoom_and_save() -> void:
	var c := AvatarCreator.new()
	add_child(c)
	var sl: HSlider = c.find_child("Face_nose_width", true, false)
	assert_true(sl != null, "a slider per face control")
	assert_eq(c._sliders.size(), AvatarRecipe.FACE_SLIDERS.size())
	sl.value = 5
	assert_eq(c.recipe.face[AvatarRecipe.FACE_SLIDERS.find("nose_width")], 5)
	assert_true(c._preview._face_focus, "the preview zooms to the face")
	assert_true(c.recipe.to_code().begins_with("v2-"))
	c.set_part("top", 2)
	assert_false(c._preview._face_focus, "body choices zoom back out")
	c.free()


func test_height_is_bounded_and_looks_only() -> void:
	# AVA-006 AC1/AC2: bounded, and the gameplay body is identical whatever the height.
	var shapes := []
	for level in [0, AvatarRecipe.HEIGHT_STEPS - 1]:
		var r := AvatarRecipe.new()
		r.set_height(level)
		assert_between(r.height_scale(), 0.9, 1.1)
		var h := _person(r)
		assert_between(h._skel.scale.y, 0.9, 1.1)
		h.free()
		var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		add_child(b)
		b.set_avatar(r.to_code())
		var hit := []
		for n in b.find_children("*", "CollisionShape3D", true, false):
			hit.append([(n as CollisionShape3D).global_transform, var_to_str((n as CollisionShape3D).shape)])
		shapes.append(hit)
		b.free()
	assert_true(shapes[0].size() > 0)
	assert_eq(var_to_str(shapes[0]), var_to_str(shapes[1]), "hitboxes don't change with height")
	var r2 := AvatarRecipe.new()
	r2.set_height(99)
	assert_eq(r2.height, AvatarRecipe.HEIGHT_STEPS - 1, "clamped")
	assert_true(r2.to_code().begins_with("v2-"))
	assert_eq(AvatarRecipe.from_code(r2.to_code()).height, r2.height)


func test_character_record_faces_reach_the_sculpt_and_the_code() -> void:
	# DR-006 records carry 18 face sliders; the sculpted head shows them and the short code carries them.
	var r := CharacterRecord.new()
	r.set_value("face/jaw_width", 1.0)
	r.set_value("face/jaw_angle", 1.0)
	r.set_value("face/nose_length", -1.0)
	r.set_value("face/nose_bridge", -1.0)
	r.set_value("body/height", 1.0)
	var h := StandInHuman.new()
	r.apply_to(h)
	assert_near(float(h.face.jaw), 1.0, 0.001)
	assert_near(float(h.face.nose_length), -1.0, 0.001)
	h.free()
	var back := AvatarRecipe.from_code(r.to_code())
	assert_eq(back.face[AvatarRecipe.FACE_SLIDERS.find("jaw")], AvatarRecipe.FACE_STEPS - 1)
	assert_eq(back.face[AvatarRecipe.FACE_SLIDERS.find("nose_length")], 0)
	assert_eq(back.height, AvatarRecipe.HEIGHT_STEPS / 2 + 2, "1.06 × → two steps up")
	var codes := {}
	for p in CharacterRecord.presets():
		codes[p.to_code()] = true
	assert_eq(codes.size(), 12, "the 12 presets have 12 different faces")
