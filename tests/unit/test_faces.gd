extends "res://tests/test_case.gd"
## AVA-012 (D-1067): faces with smile, laugh, surprise, sad and wink; emotes pick the matching face; Low tier keeps
## smile and laugh; neutral in combat and when downed; faces aren't drawn far away.


func _person() -> StandInHuman:
	var h := StandInHuman.new()
	add_child(h)
	return h


func test_five_expressions_and_blink() -> void:
	var h := _person()
	await get_tree().process_frame
	var mesh := h._face.mesh as ArrayMesh
	assert_eq(mesh.get_blend_shape_count(), 7)   # + "talk" for avatar video calls (PHN-005)
	for i in 7:
		assert_eq(str(mesh.get_blend_shape_name(i)), StandInFace.SHAPES[i])
	h.expression = "surprise"
	for i in 40:
		await get_tree().process_frame
	assert_true(h.face_weight("surprise") > 0.9, "shows surprise")
	assert_true(h.face_weight("smile") < 0.05)
	h.free()


func test_emotes_pick_the_face() -> void:
	for e in ["gg", "wave", "clap", "laugh", "fire", "thanks", "salute", "nice_save", "rematch", "toast", "high_five"]:
		assert_true(StandInFace.EMOTE_FACE.has(e), "Afterparty emote %s has a face (AC2)" % e)
	assert_eq(StandInFace.expression_for("laugh"), "laugh")
	assert_eq(StandInFace.expression_for("peace"), "wink")
	assert_eq(StandInFace.expression_for("unknown"), "")
	var h := _person()
	h.emote = "wave"
	for i in 40:
		await get_tree().process_frame
	assert_true(h.face_weight("smile") > 0.9, "waving smiles")
	h.free()


func test_low_tier_keeps_smile_and_laugh() -> void:
	assert_eq(StandInFace.expression_for("laugh", true), "laugh")
	assert_eq(StandInFace.expression_for("wave", true), "smile")
	assert_eq(StandInFace.expression_for("fire", true), "", "surprise isn't on Low")
	assert_eq(StandInFace.expression_for("peace", true), "smile", "wink becomes a smile on Low")
	var h := _person()
	await get_tree().process_frame
	h._low_tier = true
	h.expression = "sad"
	assert_eq(h.face_expression(), "")
	h.expression = "laugh"
	assert_eq(h.face_expression(), "laugh")
	h.free()


func test_neutral_in_combat_and_when_downed() -> void:
	var h := _person()
	h.emote = "laugh"
	h.armed = true
	assert_eq(h.face_expression(), "", "combat: neutral")
	h.armed = false
	h.pose = StandInHuman.Pose.DOWNED
	assert_eq(h.face_expression(), "", "never laughing while downed")
	h.free()


func test_faces_not_drawn_far_away() -> void:
	var h := _person()
	await get_tree().process_frame
	assert_eq(h._face.visibility_range_end, StandInHuman.FACE_RANGE_M)
	h.set_far_range(12.0)
	assert_eq(h._face.visibility_range_end, 12.0)
	h.set_layers(4)
	assert_eq(h._face.layers, 4, "the first-person body hides its face too")
	h.free()


func test_faces_have_a_nose_and_ears() -> void:
	# AVA-012 AC4 review (D-1195): the head is no longer an egg — a nose stands out of the face and ears out of the
	# sides, in the body's one draw.
	var h := StandInHuman.new()
	add_child(h)
	var verts: PackedVector3Array = h.mesh_instance().mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var nose := false
	var ears := 0
	for v in verts:
		if v.y > 1.70 and v.y < 1.76 and v.z < -0.118 and absf(v.x) < 0.02:
			nose = true
		if v.y > 1.72 and v.y < 1.78 and absf(v.x) > 0.095 and absf(v.z) < 0.02:
			ears += 1
	assert_true(nose, "a nose in front of the face")
	assert_true(ears > 10, "ears at the sides")
	h.queue_free()


func test_eyes_close_along_their_own_curve() -> void:
	# Eyes part by part (D-1258): the opening is ~9 mm tall at the middle and its outer corner a little higher than the
	# inner; a blink brings the upper lid's edge right down onto the lower lid; the lids stay in front of the ball.
	var gap := StandInFace.eye_upper(0.0) - StandInFace.eye_lower(0.0)
	assert_true(gap > 0.008 and gap < 0.011, "the opening's height (%.4f)" % gap)
	assert_true(StandInFace.eye_upper(1.0) > StandInFace.eye_upper(-1.0) - 0.0001, "the outer corner tilts up")
	assert_true(StandInFace.eye_upper(-1.0) == StandInFace.eye_lower(-1.0), "the lids meet at the corners")
	var ex := StandInFace.EYE_X
	var ball := StandInFace._eye_front(ex, ex, StandInFace.EYE_Y)
	assert_true(ball < StandInFace.on_head(ex, StandInFace.EYE_Y, 0.0).z, "the ball stands in front of the socket's skin")
	var f := StandInFace._Face.new()
	f.lids(ex, 1.0, Color(0.5, 0.35, 0.25, 0.8), Color(0.05, 0.04, 0.03, 0.0))
	var biggest := 0.0
	var blink: Array = f.moves["blink"]
	for i in f.verts.size():
		if i < f.verts.size() - 16 * 3:   # the lids (the 16 lashes, added last, also swing down)
			biggest = maxf(biggest, -(blink[i] as Vector3).y)
		assert_true((f.moves["wink"][i] as Vector3) == Vector3.ZERO, "only the left eye winks")
	assert_true(absf(biggest - (gap - 0.0003)) < 0.0012, "a blink closes the eye (%.4f)" % biggest)
	var whole := StandInFace.build(Vector3(0, 1.65, 0), 0, Color(0.5, 0.35, 0.25), Color(0.1, 0.08, 0.06))
	assert_true(whole.surface_get_array_len(0) > 4000, "lids, lashes, iris and brow hairs (%d)" % whole.surface_get_array_len(0))


func test_the_nose_grows_out_of_the_face() -> void:
	# The nose part by part (D-1259): nothing at the patch's edges (so no seam with the face), most of it at the tip
	# about 1.8 cm out, nostril wings either side of its base, and dark nostrils underneath.
	assert_true(absf(StandInFace.nose_height(StandInFace.NOSE_HALF, 0.5)) < 0.0002, "fades out at its sides")
	assert_true(StandInFace.nose_height(0.0, 0.0) < 0.0002, "and at its root")
	assert_true(StandInFace.nose_height(0.0, 1.0) < 0.0002, "and where it meets the lip")
	var tip := 0.0
	for i in 21:
		tip = maxf(tip, StandInFace.nose_height(0.0, i / 20.0))
	assert_between(tip, 0.016, 0.021, "the tip stands out")
	var v_wing := 0.75
	assert_true(StandInFace.nose_height(0.0128, v_wing) > StandInFace.nose_height(0.0128, 0.3) + 0.003, "the wings flare near the base")
	assert_true(StandInFace.nostril(0.0062, 0.0618) > 0.9 and StandInFace.nostril(0.0, 0.0618) < 0.1, "two nostrils, apart")
	var mesh := StandInFace.nose_mesh(Color(0.5, 0.35, 0.25))
	assert_true(mesh.has_meta("own_colors"), "its own colours: the nostrils dark")
	assert_true(mesh == StandInFace.nose_mesh(Color(0.5, 0.35, 0.25)), "one mesh per skin colour")


func test_teeth_show_only_when_the_mouth_opens() -> void:
	# D-1307: ivory teeth in the mouth, flat (no height) when closed, a real band when laughing.
	var f := StandInFace._Face.new()
	f.mouth(Color(0.55, 0.3, 0.25, 0.8), Color(0.6, 0.42, 0.32, 0.8))
	var vs := f.verts
	var cs := f.colors
	var laugh := PackedVector3Array()
	for i in vs.size():
		laugh.append(vs[i] + (f.moves["laugh"][i] as Vector3))
	var rest_h := [INF, -INF]
	var open_h := [INF, -INF]
	var teeth := 0
	for i in vs.size():
		var c := cs[i]
		if c.r > 0.55 and c.g > 0.5 and c.b > 0.45 and absf(vs[i].x) < 0.01 and vs[i].y < 0.06:
			teeth += 1
			rest_h = [minf(rest_h[0], vs[i].y), maxf(rest_h[1], vs[i].y)]
			open_h = [minf(open_h[0], laugh[i].y), maxf(open_h[1], laugh[i].y)]
	assert_true(teeth > 20, "teeth in the mouth (%d)" % teeth)
	assert_true(rest_h[1] - rest_h[0] < 0.0025, "closed: the teeth hide in the thin line (%.4f)" % (rest_h[1] - rest_h[0]))
	assert_true(open_h[1] - open_h[0] > 0.008, "laughing: teeth show (%.4f)" % (open_h[1] - open_h[0]))
