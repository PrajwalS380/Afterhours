extends "res://tests/test_case.gd"
## D-1334: the ground inside the sectors: one mesh per quarter, nothing on a building's floor, the Docks left alone.


func _build() -> Array:
	var root := Node3D.new()
	add_child(root)
	var house := Rect2(-20.0, -10.0, 16.0, 12.0)
	var nodes := YardSurface.add(root, {"warehouses": Vector3.ZERO, "docks": Vector3(400, 0, 0)}, [house], [house])
	return [root, nodes, house]


func test_quarters_and_docks_skipped() -> void:
	var built := _build()
	var nodes: Array = built[1]
	assert_eq(nodes.size(), 4, "one mesh per quarter-sector")
	for n: MeshInstance3D in nodes:
		assert_true(n.name.begins_with("Yard_warehouses"), "the Docks keep their own quay: " + n.name)
		assert_true(n.visibility_range_end > 0.0, "drawn only nearby")
		assert_eq(n.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	(built[0] as Node).queue_free()


func test_nothing_on_a_building_floor() -> void:
	var built := _build()
	var house: Rect2 = built[2]
	var inside := house.grow(-0.05)
	var bad := 0
	var total := 0
	for n: MeshInstance3D in built[1]:
		var verts: PackedVector3Array = n.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for v in verts:
			var w := v + n.position
			total += 1
			if inside.has_point(Vector2(w.x, w.z)):
				bad += 1
			assert_true(w.y < 0.25, "flat or a little grass, nothing to collide with")
	assert_true(total > 1000, "there is ground detail")
	assert_eq(bad, 0, "no joints, stains or weeds inside the walls")
	(built[0] as Node).queue_free()
