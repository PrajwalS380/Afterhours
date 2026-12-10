extends "res://tests/test_case.gd"
## AVA-012 AC4 face review fixes: every face triangle faces out (the right brow used to be wound backwards and lit
## from behind), features use the body's shading (lids and lips match the skin) without the head's coarse
## self-shadow, lips suit the skin tone, and the lid rests on the eye instead of floating above it.


func _arrays(skin: Color) -> Array:
	return StandInFace.build(Vector3(0, 1.6, 0), 0, skin, Color("16110e")).surface_get_arrays(0)


func test_every_triangle_faces_out() -> void:
	var a := _arrays(Color("e0b48f"))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var backwards := 0
	for t in v.size() / 3:
		var i := t * 3
		if (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).dot(n[i] + n[i + 1] + n[i + 2]) > 0.0:
			backwards += 1
	assert_eq(backwards, 0, "clockwise seen from outside (Godot's front face)")


func test_features_carry_the_body_shader_materials() -> void:
	var a := _arrays(Color("e0b48f"))
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var mats := {}
	for u in uv:
		mats[int(u.x)] = true
	assert_true(mats.has(int(StandInFace.MAT_EYE)) and mats.has(int(BodySculpt.MAT_SKIN)) and mats.has(int(BodySculpt.MAT_HAIR)))
	assert_eq((a[Mesh.ARRAY_TEX_UV2] as PackedVector2Array).size(), uv.size())
	var h := StandInHuman.new()
	add_child(h)
	var m := h._face.get_surface_override_material(0) as ShaderMaterial
	assert_true(m != null and m.shader == StandInHuman.FACE_SHADER, "the face variant of the body shader")
	assert_true(m.shader.code.contains("shadows_disabled"), "features don't take the head's coarse self-shadow")
	h.free()


func test_lips_suit_the_skin_tone() -> void:
	var lips := []
	for skin in [AvatarRecipe.SKIN[8], AvatarRecipe.SKIN[11]]:
		var a := _arrays(skin)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in v.size():
			if absf(v[i].y - 1.6 - StandInFace.MOUTH_Y - 0.004) < 0.0015 and absf(v[i].x) < 0.005:
				lips.append(c[i])
				break
	assert_eq(lips.size(), 2)
	assert_true(lips[0].r > lips[0].b and lips[1].r > lips[1].b, "rose, not grey-blue")
	assert_true(lips[1].get_luminance() < lips[0].get_luminance() * 0.6, "deeper lips on a deeper tone")


func test_lid_rests_on_the_eye() -> void:
	var a := _arrays(Color("e0b48f"))
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var eye_top := -INF
	var lid_low := INF
	for i in v.size():
		if v[i].x < 0.0:
			continue
		if int(uv[i].x) == int(StandInFace.MAT_EYE):
			eye_top = maxf(eye_top, v[i].y)
		elif int(uv[i].x) == int(BodySculpt.MAT_SKIN) and v[i].y > 1.6 + 0.1 and c[i].get_luminance() < 0.1:
			lid_low = minf(lid_low, v[i].y)   # the lash line, on the lid's lower edge
	assert_true(lid_low < eye_top, "the lid overlaps the top of the eye (it used to float above it)")
	assert_true(lid_low > eye_top - 0.02, "but leaves the eye open")
