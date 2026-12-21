extends "res://tests/test_case.gd"
## The face's bone structure, ears and hair cards (D-1248).


func test_the_face_has_sockets_brows_cheekbones_and_a_chin() -> void:
	var socket := StandInFace.relief(0.032, 0.118)
	var brow := StandInFace.relief(0.032, 0.139)
	var cheek := StandInFace.relief(0.052, 0.093)
	var mouth := StandInFace.relief(0.0, 0.041)
	assert_true(socket < -0.004, "the eyes sit in sockets (%.4f)" % socket)
	assert_true(brow > socket + 0.006, "the brow ridge stands over them")
	assert_true(cheek > 0.002, "cheekbones")
	assert_true(mouth > 0.004, "the lips lie on the curve of the teeth")
	assert_true(absf(StandInFace.relief(0.0, -0.2)) < 0.0001, "nothing far from the face")
	# Things placed on the face follow it: the eye is further back than the plain ellipsoid would put it.
	assert_true(StandInFace.on_head(0.032, 0.118).z > StandInFace.on_head(0.032, 0.139).z, "the eye sits behind the brow")


func test_ears_are_shaped_and_mirrored() -> void:
	var r := StandInFace.ear(1.0).get_aabb()
	var l := StandInFace.ear(-1.0).get_aabb()
	assert_true(r.size.y > 0.055 and r.size.y < 0.08, "about 6 cm tall (%s)" % r)
	assert_true(r.end.x > 0.014 and r.end.x < 0.03, "stands out from the head (%s)" % r)
	assert_true(absf(l.position.x + r.end.x) < 0.001, "the left ear mirrors the right")


func test_hair_cards_have_no_glare() -> void:
	# A highlight on cards seen edge-on flared white; hair cards are matte.
	assert_eq(HairCards.material().specular_mode, BaseMaterial3D.SPECULAR_DISABLED)


func test_shoulders_slope_into_the_neck() -> void:
	# The torso narrows in steps from the shoulder to the neck (the trapezius), and the deltoid is no ball (D-1249).
	var torso: Array = BodyLoft.torso(1.0)
	var at := func(y: float) -> float:
		for r: Array in torso:
			if absf((r[0] as Vector3).y - y) < 0.0005 and r[3] == "top":
				return float(r[1])
		return -1.0
	assert_true(at.call(1.466) > 0.0 and at.call(1.494) > 0.0, "rings for the slope of the shoulders")
	assert_true(at.call(1.44) > at.call(1.466) and at.call(1.466) > at.call(1.494), "narrowing to the neck")
	var arm: Array = BodyLoft.arm(1.0, 1.0)
	var deltoid: Array = arm.filter(func(r: Array) -> bool: return is_equal_approx((r[0] as Vector3).y, 1.405))[0]
	assert_true((deltoid[0] as Vector3).x + float(deltoid[1]) < 0.25, "shoulders not wider than real ones")
	# The arm's cap starts at the shoulder point, under the trapezius: no padded shoulders (D-1288).
	var cap_top := 0.0
	for r: Array in arm:
		cap_top = maxf(cap_top, (r[0] as Vector3).y)
	assert_true(cap_top < 1.49, "the sleeve's cap tops out at the shoulder point (%.3f m)" % cap_top)


func test_beards_grow_over_the_jaw_and_leave_the_lips_clear() -> void:
	# Beards, stubble and moustaches are shells over the shaped skin, not a ball over the jaw (D-1250).
	assert_true(StandInFace.beard_cover("beard", PI * 0.5, 0.01) > 0.9, "the chin is covered")
	assert_true(StandInFace.beard_cover("beard", PI * 0.5, 0.04) < 0.1, "the lips are clear")
	assert_true(StandInFace.beard_cover("beard", PI * 0.5, 0.052) > 0.9, "a moustache over the upper lip")
	assert_true(StandInFace.beard_cover("beard", PI * 0.5, 0.11) < 0.01, "nothing on the cheeks under the eyes")
	assert_true(StandInFace.beard_cover("moustache", PI * 0.5, 0.01) < 0.01, "a moustache alone leaves the chin bare")
	var beard := StandInFace.beard("beard").get_aabb()
	var stubble := StandInFace.beard("stubble").get_aabb()
	assert_true(beard.position.z < stubble.position.z - 0.004, "a beard stands proud of stubble")
	assert_true(beard.end.y < 0.125 and beard.position.y > -0.03, "on the lower face (%s)" % beard)
	assert_true(StandInFace.beard("beard").has_meta("own_colors"), "it carries its own skin-to-hair colours")
	assert_eq(StandInFace.beard("none").get_surface_count(), 0)


func test_a_relaxed_hand_curls_and_has_nails() -> void:
	# Fingers curl in toward the palm, the little finger most, and carry nails on their backs (D-1251).
	for s: float in [-1.0, 1.0]:
		var curls: Array[float] = []
		for f: Array in BodyLoft.fingers(s):
			var knuckle: Vector3 = f[0][0]
			var tip: Vector3 = f[f.size() - 1][0]
			curls.append((knuckle.x - tip.x) * s)
		for c in curls:
			assert_true(c > 0.015, "each finger curls toward the palm (%.3f)" % c)
		assert_true(curls[3] >= curls[0], "the little finger curls most")
		var nails := BodyLoft.nails(s)
		assert_eq(nails.size(), 4)
		for n: Array in nails:
			assert_true(((n[0] as Vector3).x - 0.2 * s) * s > -0.02, "nails on the back of the fingers")


func test_skin_has_pores_and_blotches() -> void:
	# Skin isn't one flat colour (D-1254): the people shader carries pores and tone variation.
	assert_true(StandInHuman.PEOPLE.contains("pore_fade") and StandInHuman.PEOPLE.contains("blot"), "skin detail in the shader")



func test_ears_open_to_the_front_with_the_rim_at_the_back() -> void:
	# D-1297: the rolled rim runs from above the hole, over the top and down the back into the lobe; below the hole,
	# toward the cheek (−z is the face's front), is the open notch, so nothing there stands far off the head.
	for side: float in [-1.0, 1.0]:
		var v := StandInFace.ear(side).surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var front_low := 0
		var back_low := 0
		for p in v:
			if p.y > -0.024 and p.y < -0.016 and absf(p.x) > 0.008:
				if p.z < -0.005:
					front_low += 1
				elif p.z > 0.005:
					back_low += 1
		assert_eq(front_low, 0, "side %d: no rim in front below the hole" % side)
		assert_true(back_low > 20, "side %d: the rim comes down the back (%d points)" % [side, back_low])
