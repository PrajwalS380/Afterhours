extends "res://tests/test_case.gd"
## Part-built clothing details over the body's lofted clothes (D-1224), and the body skin facing outwards.


func _mesh_of(mount: Node) -> Mesh:
	return (mount.get_child(0) as MeshInstance3D).mesh


func test_front_details_sit_on_the_front() -> void:
	Greybox.force_realism = true
	for cut in ["jacket", "kurta"]:
		var h := StandInHuman.new()
		h.top_cut = cut
		add_child(h)
		var top := h.find_child("ClothesTop", true, false) as BoneAttachment3D
		assert_true(top != null and top.bone_name == "torso", "%s: rides the torso" % cut)
		var front := 0
		var back_lo := 9.0
		var back_hi := -9.0
		var m := _mesh_of(top)
		for s in m.get_surface_count():
			for v: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				# The zip / placket runs down the middle of the chest, below the collar.
				if absf(v.x) < 0.02 and v.y > 1.2 and v.y < 1.38:
					if v.z < 0.0:
						front += 1
					else:
						back_lo = minf(back_lo, v.y)
						back_hi = maxf(back_hi, v.y)
		assert_true(front > 0, "%s: has a zip or placket down the front" % cut)
		# The back may carry a seam across it (the jacket's yoke) but nothing running down the middle.
		assert_true(back_hi - back_lo < 0.04, "%s: no zip or placket on the back" % cut)
		h.free()
	Greybox.force_realism = false


func test_kurta_has_no_trousers_overlay() -> void:
	Greybox.force_realism = true
	var h := StandInHuman.new()
	h.top_cut = "kurta"
	add_child(h)
	assert_true(h.find_child("ClothesBottom", true, false) == null, "the kurta covers the trousers' pockets")
	h.free()
	var j := StandInHuman.new()
	j.top_cut = "jacket"
	add_child(j)
	var bottom := j.find_child("ClothesBottom", true, false) as BoneAttachment3D
	assert_true(bottom != null and bottom.bone_name == "hips", "trousers' details ride the hips")
	j.free()
	Greybox.force_realism = false


func test_no_clothes_overlay_without_realism() -> void:
	var h := StandInHuman.new()
	add_child(h)
	if not Greybox.use_realism():
		assert_true(h.find_child("ClothesTop", true, false) == null, "Low: no overlay")
	h.free()


func test_body_skin_faces_outwards() -> void:
	# Every lofted triangle must be front-facing from outside (Godot: clockwise), or the body's depth is its far
	# wall and anything worn on the near side shows through.
	var h := StandInHuman.new()
	add_child(h)
	var arr := h.mesh_instance().mesh.surface_get_arrays(0)
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var ix := PackedInt32Array()
	if arr[Mesh.ARRAY_INDEX] != null:
		ix = arr[Mesh.ARRAY_INDEX]
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var inward := 0
	var checked := 0
	var tri_count := ix.size() / 3 if ix.size() > 0 else vs.size() / 3
	for t in tri_count:
		var i0 := ix[t * 3] if ix.size() > 0 else t * 3
		var i1 := ix[t * 3 + 1] if ix.size() > 0 else t * 3 + 1
		var i2 := ix[t * 3 + 2] if ix.size() > 0 else t * 3 + 2
		if absf(cols[i0].a - BodyLoft.KIND.top) > 0.01:
			continue
		var face := (vs[i1] - vs[i0]).cross(vs[i2] - vs[i0])
		if face.length() < 1e-8:
			continue
		if absf(vs[i0].y - vs[i1].y) < 0.0001 and absf(vs[i0].y - vs[i2].y) < 0.0001:
			continue   # a flat step between two rings at one height (a collar's base): a ledge, facing up or down
		var cosv := face.normalized().dot((ns[i0] + ns[i1] + ns[i2]).normalized())
		if absf(cosv) < 0.3:
			continue   # a flat step (a cuff): its normals point sideways and can't tell in from out
		checked += 1
		if cosv > 0.0:
			inward += 1
	assert_true(checked > 50, "found the top's triangles")
	assert_eq(inward, 0, "no top triangle is wound inside out")
	h.free()


func test_hands_have_fingers_and_sleeves_have_cuffs() -> void:
	var lofts: Array = BodyLoft.all(1.0, "jacket")
	var right_skin := lofts.filter(func(l: Array) -> bool:
		var r0: Array = l[0][0]
		return r0[3] == "skin" and (r0[0] as Vector3).x > 0.1 and (r0[0] as Vector3).y < 0.92)   # the thumb starts at the wrist (D-1301)
	assert_eq(right_skin.size(), 5, "a thumb and four fingers on the right hand")
	var arm: Array = BodyLoft.arm(1.0, 1.0)
	var trim := arm.filter(func(r: Array) -> bool: return r[3] == "trim")
	assert_true(trim.size() >= 2, "a long sleeve ends in a cuff band")
	var cuff_top: Array = trim[0]
	var sleeve := arm.filter(func(r: Array) -> bool: return r[3] == "top" and is_equal_approx((r[0] as Vector3).y, (cuff_top[0] as Vector3).y))
	assert_true(float(cuff_top[1]) > float(sleeve[0][1]), "the cuff stands a little proud of the sleeve")
	var tee: Array = BodyLoft.bare_below(arm, 1.30, 0.9)
	assert_false(tee.any(func(r: Array) -> bool: return r[3] == "trim"), "a tee has no cuff")
	# The hand hangs palm in: deeper front to back than it is wide.
	var palm: Array = arm.filter(func(r: Array) -> bool: return is_equal_approx((r[0] as Vector3).y, 0.86))[0]
	assert_true(float(palm[2]) > float(palm[1]) * 2.0, "the palm faces the thigh")


func test_collars_stand_and_every_head_has_a_jaw() -> void:
	for cut in BodyLoft.CUTS:
		var lofts: Array = BodyLoft.all(1.0, cut)
		var torso: Array = lofts[0][0]
		var trim := torso.filter(func(r: Array) -> bool: return r[3] == "trim").map(func(r: Array) -> float: return (r[0] as Vector3).y)
		if cut == "jacket" or cut == "kurta":
			assert_true(trim.max() - trim.min() > 0.025, "%s: a collar standing round the neck" % cut)
		else:
			assert_true(trim.is_empty(), "%s: no standing collar" % cut)
		var jaws := lofts.filter(func(l: Array) -> bool: return (l[0][0] as Array)[4].has("head") and (l[0][0][0] as Vector3).y < 1.66)
		assert_eq(jaws.size(), 1, "%s: a jaw under the head" % cut)
		# The chin sits a little behind the lips (StandInFace's mouth, on the head's ellipsoid).
		var chin: Array = jaws[0][0].filter(func(r: Array) -> bool: return is_equal_approx((r[0] as Vector3).y, 1.668 - BodyLoft.HEAD_DROP))[0]
		var chin_front := (chin[0] as Vector3).z - float(chin[2])
		var lips := StandInFace.on_head(0.0, StandInFace.MOUTH_Y).z
		assert_between(chin_front, lips, lips + 0.02, "%s: chin just behind the lips" % cut)


func test_face_proportions_and_material() -> void:
	var lofts: Array = BodyLoft.all(1.0, "tee")
	var heads := lofts.filter(func(l: Array) -> bool: return l.size() > 2)
	assert_eq(heads.size(), 1, "the head is the one finer loft")
	assert_eq(int(heads[0][2]), BodyLoft.HEAD_SIDES)
	var base_y := float(StandInFace.NOSE_PROFILE[-1][0])   # where the nose meets the upper lip (D-1259)
	assert_between(base_y - StandInFace.MOUTH_Y, 0.01, 0.022, "about 1.5–2 cm from the nose to the lips")
	assert_true(StandInHuman.face_material() is ShaderMaterial, "lids and lips shade like skin on Medium/High")
	assert_true((StandInHuman.face_material() as ShaderMaterial).shader.code.contains("cull_disabled"), "thin lips seen from both sides")


func test_sling_crosses_the_body_to_a_bag() -> void:
	var tris: Array = ClothesLook.sling(1.0)
	assert_true(tris.size() % 3 == 0 and tris.size() > 300, "a strap, a bag and its fittings")
	var lo := Vector3(9, 9, 9)
	var hi := Vector3(-9, -9, -9)
	for v: Array in tris:
		lo = lo.min(v[0])
		hi = hi.max(v[0])
	assert_true(lo.x < -0.08 and hi.x > 0.15, "from the left shoulder across to the right hip")
	assert_true(hi.y > 1.5 and lo.y < 1.02, "over the shoulder and down to the bag")
	assert_true(lo.z < -0.1 and hi.z > 0.08, "on the front and down the back")
	var faced := 0
	for i in range(0, tris.size(), 3):
		var a: Vector3 = tris[i][0]
		var f := (tris[i + 1][0] as Vector3 - a).cross(tris[i + 2][0] as Vector3 - a)
		if f.length() > 1e-10 and f.dot(tris[i][1]) < 0.0:
			faced += 1
	assert_true(faced > tris.size() / 3 * 0.95, "faces wound to face out")
