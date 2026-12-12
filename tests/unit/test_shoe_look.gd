extends "res://tests/test_case.gd"
## Part-built shoes over the body's lofted shoes (D-1223).


func _loft_shoe_box(h: StandInHuman) -> AABB:
	var arr := h.mesh_instance().mesh.surface_get_arrays(0)
	var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var box := AABB()
	var first := true
	for i in vs.size():
		if absf(cols[i].a - BodyLoft.KIND.shoe) < 0.01 and vs[i].x > 0.0 and vs[i].y < 0.13:
			box = AABB(vs[i], Vector3.ZERO) if first else box.expand(vs[i])
			first = false
	return box


func test_shoes_sit_on_the_lofted_shoes() -> void:
	Greybox.force_realism = true
	for style in BodyLoft.SHOE_STYLES:
		var h := StandInHuman.new()
		h.shoes = style
		add_child(h)
		var mount := h.find_child("Shoe_r", true, false) as BoneAttachment3D
		assert_true(mount != null and mount.bone_name == "ankle_r", "%s: rides the right ankle (D-1264)" % style)
		var mi := mount.get_child(0) as MeshInstance3D
		var ov := (Transform3D(Basis(), Vector3(0.095, 0.08, 0)) * mi.transform) * mi.mesh.get_aabb()   # rest pose (the ankle)
		var loft := _loft_shoe_box(h)
		assert_true(absf(ov.position.z - loft.position.z) < 0.03, "%s: toe ends where the shoe does" % style)
		assert_true(absf(ov.end.z - loft.end.z) < 0.03, "%s: heel ends where the shoe does" % style)
		assert_true(ov.position.y < 0.0 and ov.position.y > -0.03, "%s: sole on the ground" % style)
		h.free()
	Greybox.force_realism = false
