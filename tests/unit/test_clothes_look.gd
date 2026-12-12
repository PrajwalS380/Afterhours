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
		var cosv := face.normalized().dot((ns[i0] + ns[i1] + ns[i2]).normalized())
		if absf(cosv) < 0.3:
			continue   # a flat step (a cuff): its normals point sideways and can't tell in from out
		checked += 1
		if cosv > 0.0:
			inward += 1
	assert_true(checked > 50, "found the top's triangles")
	assert_eq(inward, 0, "no top triangle is wound inside out")
	h.free()
