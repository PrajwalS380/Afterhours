extends "res://tests/test_case.gd"
## C-12: our own twelve props in place of the downloaded models: same size, on the ground, three kinds each, cheap, and
## streamed by CellLoader like the models were.

## The downloaded models' sizes (x, y, z), measured before they were replaced. The lamp post was drawn 2.3 times
## its size there; the bins and the leaning tyre are looser groups, so only their height counts.
const OLD := {"barrel_03": Vector3(0.63, 0.93, 0.64), "wooden_crate_02": Vector3(0.53, 0.46, 1.17), "plastic_crate_01": Vector3(0.3, 0.26, 0.41),
	"concrete_road_barrier": Vector3(1.55, 0.83, 0.64), "plastic_monobloc_chair_01": Vector3(0.64, 0.88, 0.63), "trashbag": Vector3(0.53, 0.57, 0.46),
	"propane_tank": Vector3(0.34, 0.55, 0.34), "utility_box_01": Vector3(0.52, 1.12, 0.43), "hand_truck": Vector3(0.59, 1.4, 0.69),
	"street_lamp_01": Vector3(1.61, 8.9, 0.9), "metal_trash_can": Vector3(1.85, 0.91, 0.56), "old_tyre": Vector3(0.6, 0.6, 0.6)}


func _box(n: Node) -> AABB:
	var out := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		out = m.get_aabb() if out.size == Vector3.ZERO else out.merge(m.get_aabb())
	return out


func test_same_size_as_what_they_replace_and_on_the_ground() -> void:
	for id: String in DockProps.IDS:
		for v in DockProps.VARIANTS:
			var n := DockProps.build(id, v)
			var b := _box(n)
			var was: Vector3 = OLD[id]
			assert_true(absf(b.position.y) < 0.03, "%s %d stands on the ground (%.3f)" % [id, v, b.position.y])
			assert_true(b.size.y < was.y + 0.1, "%s %d is not taller than before (%.2f)" % [id, v, b.size.y])
			assert_true(b.size.x < was.x + 0.12 and b.position.z > -0.62, "%s %d is no wider and doesn't go into the wall behind it" % [id, v])
			if id != "old_tyre":
				assert_true(b.size.y > was.y * 0.8, "%s %d is as tall as before (%.2f)" % [id, v, b.size.y])
			assert_eq(n.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing collides")
			n.free()


func test_cheap_to_draw() -> void:
	for id: String in DockProps.IDS:
		for v in DockProps.VARIANTS:
			var n := DockProps.build(id, v)
			var far := 0
			var tris := 0
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if str(m.name).ends_with("Fine"):
					assert_true(m.visibility_range_end <= PartKit.FINE_RANGE, "small parts only up close")
					continue
				far += m.mesh.get_surface_count()
				for s in m.mesh.get_surface_count():
					tris += (m.mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			assert_true(far <= (2 if id == "street_lamp_01" else 1), "%s %d: one draw from afar (%d)" % [id, v, far])
			assert_true(tris > 300 and tris < 18000, "%s %d: %d triangles" % [id, v, tris])
			n.free()


func test_the_lamp_glows_where_its_light_is() -> void:
	var n := DockProps.build("street_lamp_01", 0)
	var m: MeshInstance3D = n.find_child("Body", true, false)
	for s in m.mesh.get_surface_count():
		if (m.mesh as ArrayMesh).surface_get_name(s) == "lens":
			var pts: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			assert_true(pts[0].distance_to(DockProps.LAMP_HEAD) < 0.3, "lens at the light")
			n.free()
			return
	n.free()
	assert_true(false, "the lamp has a glowing lens")


func test_every_place_gets_ours_and_always_the_same_one() -> void:
	var root := Node3D.new()
	var d := DocksDressing.new()
	var seen := {}
	for i in 40:
		var p := Vector3(i * 3.7, 0, i * 1.3)
		var n := d._model(root, "barrel_03", p)
		seen[n.get_meta("dock_prop")] = true
		assert_eq(DockProps.variant_at(p), DockProps.variant_at(p + Vector3(0.001, 0, 0)), "the same drum every time")
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			assert_true(m.visibility_range_end <= (PartKit.FINE_RANGE if str(m.name).ends_with("Fine") else DocksDressing.PROP_DETAIL_M), "drawn no further than before")
	assert_eq(seen.size(), 3, "all three kinds turn up")
	assert_true(d._model(root, "no_such_prop", Vector3.ZERO) == null, "an unknown name is skipped")
	root.free()


func test_they_stream() -> void:
	var root := Node3D.new()
	var d := DocksDressing.new()
	d._model(root, "barrel_03", Vector3(50, 0, 50), 0.4)
	d._model(root, "concrete_road_barrier", Vector3(250, 0, 50))
	d._model(root, "street_lamp_01", Vector3(20, 0, 20), 0.0, 1.0, false)      # a landmark: stays
	var focus := Node3D.new()
	add_child(focus)
	focus.position = Vector3(50, 0, 50)
	var l := CellLoader.new()
	l.tier = 1
	l.focus = focus
	add_child(l)
	l.set_process(false)
	assert_eq(l.adopt(root), 2, "both taken, the landmark left")
	assert_eq(root.get_child_count(), 1)
	l.step(0.03)
	var c: CellLoader.Cell = l.cells["0_0"]
	assert_eq(c.level, CellGrid.FULL)
	var drum := c.node.get_child(0) as Node3D
	assert_near(drum.rotation.y, 0.4, 0.001, "where it stood")
	for m: MeshInstance3D in drum.find_children("*", "MeshInstance3D", true, false):
		assert_true(m.visibility_range_end <= (PartKit.FINE_RANGE if str(m.name).ends_with("Fine") else DocksDressing.PROP_DETAIL_M), "small parts keep their short distance")
	assert_eq((l.cells["2_0"] as CellLoader.Cell).level, CellGrid.REDUCED, "the barrier is big enough for the reduced ring")
	assert_eq(l.shown_props(), 2)
	root.free()
	l.queue_free()
	focus.queue_free()
