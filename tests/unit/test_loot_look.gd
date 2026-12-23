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


## C-11: seen from 30 cm. All of them share the guns' surface, so an item is a body and its close-up layer, and glass if it has any.
func test_close_up_items_stay_cheap_to_draw() -> void:
	for id: String in ItemTable.ITEMS:
		var kind := str(ItemTable.item(id).get("kind", ""))
		if kind == "weapon":
			continue
		for ck: String in (["document", "phone", "key", "footage", "witness"] if kind == "clue" else [""]):
			var m := LootLook.build(id, kind, ck)
			var draws := 0
			var tris := 0
			for c: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				for i in c.mesh.get_surface_count():
					draws += 1
					tris += (c.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			assert_true(draws <= 3, "%s%s: at most 3 draws up close (%d)" % [id, ck, draws])
			assert_true(tris < 15000, "%s%s: under 15000 triangles (%d)" % [id, ck, tris])
			m.free()


func test_grenades_have_their_lever_outside_and_a_ring_to_pull() -> void:
	for y in range(10, 66, 5):
		assert_true(LootParts._egg(y * 0.001) < 0.0325, "the frag's body stays inside its radius")
	for id: String in ["frag", "smoke", "flash"]:
		var m := LootLook.build(id, "throwable")
		add_child(m)
		var b := _bounds(m)
		var body: float = {"frag": 0.0318, "smoke": 0.0314, "flash": 0.0275}[id] * 2.0
		assert_true(b.size.y > body + 0.001, "%s: the lever stands off its body (%.1f mm)" % [id, (b.size.y - body) * 1000.0])
		assert_true(b.size.x > {"frag": 0.09, "smoke": 0.12, "flash": 0.115}[id], "%s: the fuze sticks out of its top" % id)
		m.queue_free()


func test_helmets_show_which_is_which() -> void:
	# the stronger one is cut higher over the ears; both keep their crown at the height it is worn
	assert_true(LootParts.dome(0.0, 0.0, 0.056).y > LootParts.dome(0.0, 0.0, 0.03).y + 0.02, "level 3 is cut higher at the side")
	assert_near(LootParts.dome(0.7, 1.0, 0.03).y, 0.151, 0.002, "the crown")
