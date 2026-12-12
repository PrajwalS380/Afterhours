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
