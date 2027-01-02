extends "res://tests/test_case.gd"
## The lane's neighbours seen from the island (W-5): one light picture from 120 m on, the real houses nearer.


func test_the_back_rows_change_at_120_metres() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	KvGroundPlan.wanted = true
	var f := KvPortFar.new()
	f.setup([] as Array[Node])
	add_child(f)
	var real := Node3D.new()
	add_child(real)
	f.rows = real
	assert_true(not f._rows.is_empty(), "baked: kv_port_far_bake.tscn -- --rows")
	assert_eq(f.parts.size(), KvPortFar.PARTS.x * KvPortFar.PARTS.y, "the port's own ten parts")
	var many := 0
	for m: MeshInstance3D in f._rows:
		many += m.mesh.get_faces().size() / 3
	assert_true(many > 2000 and many < 12000, "%d triangles" % many)
	var box: AABB = f._rows_box
	var near := Vector3(box.end.x + 40.0, 30.0, box.get_center().z)
	f.see(near)
	assert_true(real.visible and f._rows.all(func(m: MeshInstance3D) -> bool: return not m.visible), "the houses themselves")
	f.see(near + Vector3(140, 20, 0))
	assert_true(not real.visible and f._rows.all(func(m: MeshInstance3D) -> bool: return m.visible), "from afar the light one")
	f.see(near)
	assert_true(real.visible, "and back")
	f.queue_free()
	real.queue_free()
