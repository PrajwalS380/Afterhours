extends "res://tests/test_case.gd"
## Worn vest and helmet ride the body's bones (D-1216).


func test_gear_mounts_on_the_bones_and_comes_off() -> void:
	var h := StandInHuman.new()
	add_child(h)
	assert_true(h.get_node_or_null("Skeleton3D/VestMount") == null, "no armour by default")
	h.set_gear(2, 3)
	var vest := h.find_child("VestMount", true, false) as BoneAttachment3D
	var helmet := h.find_child("HelmetMount", true, false) as BoneAttachment3D
	assert_true(vest != null and vest.bone_name == "torso", "the vest rides the torso")
	assert_true(helmet != null and helmet.bone_name == "head", "the helmet rides the head")
	assert_true(vest.find_children("*", "MeshInstance3D", true, false).size() > 0, "the vest is a real mesh")
	h.set_layers(1 << 3)
	for m in helmet.find_children("*", "MeshInstance3D", true, false):
		assert_eq((m as MeshInstance3D).layers, 1 << 3, "gear follows the body's layers (hidden from your own first-person camera)")
	h.set_gear(0, 0)
	await get_tree().process_frame
	assert_true(h.find_child("VestMount", true, false) == null, "taken off")
	h.queue_free()


func test_every_level_builds_and_shares_meshes() -> void:
	var a := StandInHuman.new()
	var b := StandInHuman.new()
	a.set_gear(3, 3)
	b.set_gear(3, 3)
	add_child(a)
	add_child(b)
	var ma := (a.find_child("VestMount", true, false) as Node).get_child(0) as MeshInstance3D
	var mb := (b.find_child("VestMount", true, false) as Node).get_child(0) as MeshInstance3D
	assert_true(ma.mesh == mb.mesh, "one vest mesh for everyone wearing it")
	for lv in [1, 2]:
		a.set_gear(lv, lv)
		assert_true(a.find_child("HelmetMount", true, false) != null, "helmet level %d" % lv)
	a.queue_free()
	b.queue_free()
