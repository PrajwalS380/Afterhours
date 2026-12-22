extends "res://tests/test_case.gd"
## L-517: the realistic people of matches, on StandInHuman's own skeleton.


func _person(code: String) -> StandInHuman:
	MatchPerson.force = true
	var h := StandInHuman.new()
	h.driven = true
	AvatarRecipe.from_code(code).apply_to(h)
	add_child(h)
	MatchPerson.force = false
	return h


func test_every_look_has_its_parts_for_both_bodies() -> void:
	for body in [1, 2]:
		for i in AvatarRecipe.HAIR_STYLES.size():
			var r := AvatarRecipe.new()
			r.body = body
			r.hair_style = i
			r.cut = i % BodyLoft.CUTS.size()
			r.shoes = i % AvatarRecipe.SHOES.size()
			var h := _person(r.to_code())
			assert_eq(h.body, AvatarRecipe.BODIES[body])
			assert_true(h._person.size() >= 8, "%s %s" % [h.body, h.hair_style])
			for m in h._person:
				assert_true(m.mesh != null and m.mesh.get_surface_count() > 0, String(m.name))
				for b in m.skin.get_bind_count():
					if m.skin.get_bind_name(b) != &"":
						assert_true(h._skel.find_bone(m.skin.get_bind_name(b)) >= 0, "bone %s" % m.skin.get_bind_name(b))
			h.free()


func test_the_body_stands_in_the_same_space_as_before() -> void:
	for body in [1, 2]:
		var r := AvatarRecipe.new()
		r.body = body
		var h := _person(r.to_code())
		for m in h._person:
			var box := m.mesh.get_aabb()
			if String(m.name).begins_with("Person_shoes"):
				assert_near(box.position.y, 0.0, 0.01, "soles on the ground")
			if m.name == &"Person_face":
				assert_near(box.end.y, 1.822, 0.02, "the head where hats, helmets and headshots expect it")
				assert_true(box.get_center().z < 0.02, "facing forward")
		assert_true(h._person[0].visible and not h._mesh.visible, "never both bodies at once")
		h.free()


func test_the_face_moves_and_layers_and_shadows_follow() -> void:
	var h := _person("v1-s3-h0-c0-f0-t0-p1-b1")
	h.expression = "smile"
	for i in 30:
		h._process(1.0 / 30.0)
	var face: MeshInstance3D = h._person[0]
	for i in StandInFace.SHAPES.size():
		assert_eq(String((face.mesh as ArrayMesh).get_blend_shape_name(i)), StandInFace.SHAPES[i], "same order as the light face")
	assert_true(face.get_blend_shape_value(StandInFace.SHAPES.find("smile")) > 0.8)
	h.set_layers(2)
	h.set_shadows(false)
	h.set_far_range(12.0)
	for m in h._person:
		assert_eq(m.layers, 2, "hidden from my own first-person camera")
		assert_eq(m.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	h.free()


func test_the_body_choice_travels_in_the_code_and_old_codes_still_work() -> void:
	var r := AvatarRecipe.new()
	r.body = 2
	assert_eq(AvatarRecipe.from_code(r.to_code()).body, 2)
	assert_true(r.to_code().length() <= 32)
	assert_eq(AvatarRecipe.from_code("v2-3000010000000").body, 0, "a look saved before the choice existed")
	assert_eq(AvatarRecipe.from_code("v1-s3-h0-c0-f0-t0-p1-b1").to_code(), "v1-s3-h0-c0-f0-t0-p1-b1", "unchanged")


func test_the_sling_lies_on_the_clothes() -> void:
	var h := _person("v1-s3-h0-c0-f0-t0-p1-b1")
	var plain := ClothesLook.sling(1.0)
	var fitted := MatchPerson.sling(h, 1.0)
	assert_eq(fitted.size(), plain.size())
	for i in fitted.size():
		assert_true((fitted[i][0] as Vector3).distance_to(plain[i][0]) < 0.14, "moved a little, never torn off")
	h.free()


func test_far_away_the_whole_person_changes_to_the_light_shape_at_once() -> void:
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.make_current()
	var h := _person("v1-s3-h0-c0-f0-t0-p1-b1")
	for step: Array in [[10.0, true], [30.0, false], [18.8, false], [17.0, true], [18.8, true], [40.0, false]]:
		cam.global_position = Vector3(0, 0, step[0])
		h._process(1.0 / 30.0)
		assert_eq(h._mesh.visible, not step[1], "%s m" % step[0])
		for m in h._person:
			assert_eq(m.visible, step[1], "%s at %s m" % [m.name, step[0]])
	h.free()
	cam.free()
