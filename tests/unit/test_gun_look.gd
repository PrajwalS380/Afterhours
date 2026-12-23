extends "res://tests/test_case.gd"
## Realism pass (D-1210): every gun is a real model built part by part, held on the hands' bone.

const IDS := ["kestrel_ar", "mamba", "vesper9", "breaker", "longshot", "volt_t2"]


func _tris(n: Node) -> int:
	var t := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := (c as MeshInstance3D).mesh
		for i in m.get_surface_count():
			t += (m.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return t


func test_every_gun_is_built_and_cheap() -> void:
	for id in IDS:
		var g := GunLook.build(id)
		add_child(g)
		var t := _tris(g)
		assert_true(t > 1500, "%s has real detail (%d triangles)" % [id, t])
		assert_true(t < 40000, "%s stays phone-sized (%d triangles)" % [id, t])
		var surfaces := 0
		for c in g.find_children("*", "MeshInstance3D", true, false):
			surfaces += (c as MeshInstance3D).mesh.get_surface_count()
		assert_true(surfaces <= 4, "%s: few draw calls (%d)" % [id, surfaces])
		g.queue_free()


func test_guns_differ_by_weapon() -> void:
	var a := GunLook.build("kestrel_ar")
	var b := GunLook.build("vesper9")
	add_child(a)
	add_child(b)
	assert_true(_tris(a) != _tris(b), "a rifle and a pistol are different models")
	a.queue_free()
	b.queue_free()


func test_the_hands_hold_the_current_weapon() -> void:
	var h := StandInHuman.new()
	h.gun_id = "breaker"
	add_child(h)
	assert_true(h.held_gun() != null and h.held_gun().weapon_id == "breaker")
	h.gun_id = "longshot"
	assert_eq(h.held_gun().weapon_id, "longshot", "switching weapons swaps the model")
	assert_true(h.held_gun().get_parent() is BoneAttachment3D, "the gun rides the hands' bone")
	h.queue_free()


func test_weapon_skin_tints_the_gun() -> void:
	var h := StandInHuman.new()
	h.gun_color = Color("4a6a8a")
	add_child(h)
	var m := h.held_gun().find_child("Body", false, false) as GeometryInstance3D
	var t: Color = m.get_instance_shader_parameter("tint")
	assert_true(t.a > 0.5 and absf(t.b - Color("4a6a8a").b) < 0.01, "store skins recolour the real model")
	h.queue_free()


func test_palms_land_on_each_guns_grip_and_fore_end() -> void:
	for id: String in ["kestrel_ar", "breaker", "longshot", "vesper9"]:
		var h := StandInHuman.new()
		h.armed = true
		h.gun_id = id
		add_child(h)
		for i in 60:
			h._pose(0.1)
		var hold := GunLook.hold(id)
		var rest: Vector3 = StandInHuman.BONES[StandInHuman.BONES.size() - 1][2]
		var rb := Basis.from_euler(Vector3(h._cur.gun_x, h._cur.gun_y, 0))
		var grip: Vector3 = rest + rb * (hold.grip as Vector3)
		var fore: Vector3 = rest + rb * (hold.fore as Vector3)
		assert_true(h.palm("r").distance_to(grip) < 0.03, "%s: right palm on the grip (%.3f m off)" % [id, h.palm("r").distance_to(grip)])
		assert_true(h.palm("l").distance_to(fore) < 0.03, "%s: left palm on the fore-end (%.3f m off)" % [id, h.palm("l").distance_to(fore)])
		h.queue_free()


func test_a_bladed_stance_still_points_the_gun_at_the_aim() -> void:
	var h := StandInHuman.new()
	h.armed = true
	h.gun_id = "longshot"
	add_child(h)
	for i in 60:
		h._pose(0.1)
	var sk: Skeleton3D = h.find_children("*", "Skeleton3D", true, false)[0]
	sk.force_update_all_bone_transforms()
	var fwd := -sk.get_bone_global_pose(sk.find_bone("gun")).basis.z
	var tor := -sk.get_bone_global_pose(sk.find_bone("torso")).basis.z
	assert_true(tor.x > 0.3, "the upper body turns side-on, left shoulder forward")
	assert_true(fwd.dot(Vector3.FORWARD) > 0.97, "the gun still points straight ahead (%s)" % fwd)
	h.queue_free()


func test_attachments_show_as_real_parts_where_they_fit() -> void:
	var all := {"optic": "optic_4x", "muzzle": "muzzle_comp", "grip": "grip_vertical", "mag": "mag_ext"}
	var g := GunLook.build("kestrel_ar")
	add_child(g)
	var bare := _tris(g)
	g.set_attachments(all)
	assert_eq(g.attachments_shown().size(), 4, "a rifle shows all four")
	assert_true(_tris(g) > bare + 1500, "each attachment is a detailed model, not a box")
	g.set_attachments({"optic": "optic_reddot"})
	assert_eq(g.attachments_shown().keys(), ["optic"], "taking one off removes it")
	g.queue_free()
	var s := GunLook.build("longshot")
	add_child(s)
	s.set_attachments(all)
	assert_false(s.attachments_shown().has("optic"), "the sniper keeps its own scope")
	s.queue_free()
	var p := GunLook.build("vesper9")
	add_child(p)
	p.set_attachments({"optic": "optic_reddot", "muzzle": "muzzle_comp", "mag": "mag_ext"})
	assert_eq(p.attachments_shown().size(), 3, "a pistol takes a slide dot, a comp and a longer mag")
	p.queue_free()
	var h := StandInHuman.new()
	h.gun_id = "breaker"
	h.set_gun_attachments({"mag": "mag_ext"})
	add_child(h)
	assert_true(h.held_gun().attachments_shown().has("mag"), "the hands' gun shows what the weapon carries")
	h.queue_free()


func test_the_rear_sight_folds_away_under_an_optic() -> void:
	var g := GunLook.build("kestrel_ar")
	add_child(g)
	var irons := g.get_node("Irons") as Node3D
	assert_true(irons.visible, "iron sights up with no optic")
	g.set_attachments({"optic": "optic_reddot"})
	assert_false(irons.visible, "folded so it doesn't block the red dot")
	g.set_attachments({})
	assert_true(irons.visible)
	g.queue_free()


## Does anything solid stand between `a` and `b` (gun frame)?
func _blocked(g: Node3D, a: Vector3, b: Vector3) -> bool:
	for c in g.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if not mi.is_visible_in_tree():
			continue
		var to := (g.global_transform.affine_inverse() * mi.global_transform).affine_inverse()
		var m := mi.mesh as ArrayMesh
		for i in m.get_surface_count():
			if m.surface_get_name(i) == "glass":
				continue
			var arr := m.surface_get_arrays(i)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				if Geometry3D.segment_intersects_triangle(to * a, to * b, v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]) != null:
					return true
	return false


func test_you_can_see_the_target_through_the_sights() -> void:
	# C-04: a hair above and beside the eye line (the front post and the bead stand under it) nothing may be in the way.
	for q: Array in [["kestrel_ar", ""], ["mamba", ""], ["vesper9", ""], ["breaker", ""], ["volt_t2", ""], ["kestrel_ar", "optic_reddot"], ["breaker", "optic_reddot"], ["vesper9", "optic_reddot"]]:
		var g := GunLook.build(q[0], true)
		add_child(g)
		g.set_attachments({"optic": q[1]} if q[1] != "" else {})
		var own: Array = ViewModel.SIGHTS[q[0]]
		var sight := GunLook.P(own[0], own[1])
		if q[1] != "":
			var at: Array = GunLook.MOUNTS[q[0]].optic
			sight = GunLook.P(at[0], at[1]) + GunLook.optic_eye(q[1])
		var eye := sight + Vector3(0, 0, ViewModel.RELIEF)
		for off: Vector2 in [Vector2(0, 0.012), Vector2(-0.006, 0.01), Vector2(0.006, 0.01)]:
			assert_false(_blocked(g, eye, eye + Vector3(off.x, off.y, -1.0) * 3.0), "%s %s: clear at %s" % [q[0], q[1], off])
		g.queue_free()


func test_guns_are_marked_and_worn() -> void:
	for id: String in IDS:
		var g := GunLook.build(id)
		add_child(g)
		var body := g.get_node("Body") as MeshInstance3D
		assert_true(body.mesh.surface_get_material(0) is ShaderMaterial or body.mesh.get_surface_count() > 1)
		var own := false
		for i in body.mesh.get_surface_count():
			own = own or body.mesh.surface_get_material(i) == GunLook.finish()
		assert_true(own, "%s has the guns' own surface" % id)
		var box := body.mesh.get_aabb()
		assert_true(box.size.x < 0.13 and box.size.y < 0.36 and box.size.z < 1.3, "%s keeps a gun's size (%s)" % [id, box.size])
		assert_eq(g.find_children("*", "CollisionObject3D", true, false).size(), 0, "%s has no collision of its own" % id)
		g.queue_free()
