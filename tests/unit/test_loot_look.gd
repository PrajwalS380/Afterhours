extends "res://tests/test_case.gd"
## Ground loot is a real object resting on the ground (D-1215).


func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var t := n.global_transform.affine_inverse() * mi.global_transform
		var b := t * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func test_every_item_has_a_real_model_resting_on_the_ground() -> void:
	for id: String in ItemTable.ITEMS:
		var kind := str(ItemTable.item(id).get("kind", ""))
		var kinds := ["document", "phone", "key", "footage", "witness"] if kind == "clue" else [""]
		for ck: String in kinds:
			var m := LootLook.build(id, kind, ck)
			add_child(m)
			var tris := 0
			for c in m.find_children("*", "MeshInstance3D", true, false):
				var mesh := (c as MeshInstance3D).mesh
				for i in mesh.get_surface_count():
					tris += (mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			assert_true(tris > 40 and tris < 40000, "%s%s: a detailed but cheap model (%d triangles)" % [id, ck, tris])
			var b := _bounds(m)
			assert_true(b.position.y > -0.012 and b.position.y < 0.03, "%s%s rests on the ground (bottom %.3f)" % [id, ck, b.position.y])
			assert_true(b.size.length() < 1.3, "%s%s is real-sized" % [id, ck])
			m.queue_free()


func test_the_same_item_shares_its_mesh() -> void:
	var a := LootLook.build("medkit", "med")
	var b := LootLook.build("medkit", "med")
	assert_true((a.get_node("Body") as MeshInstance3D).mesh == (b.get_node("Body") as MeshInstance3D).mesh, "built once, shared")
	a.free()
	b.free()


func test_a_server_keeps_no_model() -> void:
	var l := LootItem.new()
	l.item_id = "frag"
	add_child(l)
	assert_true(l.get_node_or_null("Mesh") != null, "the node is still there for code that looks for it")
	assert_eq(l.get_node("Mesh").get_child_count(), 0, "no mesh is built without a screen")
	l.queue_free()
