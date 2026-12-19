extends "res://tests/test_case.gd"
## D-1291: the car park's paint: bays round every car, flat on the ground, one mesh, and the P sign.


func test_bays_are_painted_round_every_car_and_lie_flat() -> void:
	var root := Node3D.new()
	add_child(root)
	var cars := [Vector3(0, 0, 0), Vector3(7, 0, 0), Vector3(0, 0, 10)]
	var added := ParkingPaint.add(root, cars, PI * 0.5, Vector3(3.5, 0, 5), Vector3(-6, 0, 4))
	assert_eq(added.size(), 2, "the paint and the sign")
	var mi := root.get_node("ParkingPaint") as MeshInstance3D
	assert_eq(mi.mesh.get_surface_count(), 1, "one draw for all the paint")
	assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow cost")
	var vx: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var high := 0.0
	for v in vx:
		high = maxf(high, v.y)
	assert_true(high < 0.01, "flat paint: nothing to trip on (%.4f m)" % high)
	for c: Vector3 in cars:
		# Paint on all four sides of the bay: past each end along the car (x here) and on each side of it (z).
		var near := {"+x": false, "-x": false, "+z": false, "-z": false}
		for v in vx:
			var d := v - c
			if absf(d.z) < 1.0 and absf(absf(d.x) - ParkingPaint.BAY_LONG * 0.5) < 0.1:
				near["+x" if d.x > 0.0 else "-x"] = true
			if absf(d.x) < 2.0 and absf(absf(d.z) - ParkingPaint.BAY_WIDE * 0.5) < 0.1:
				near["+z" if d.z > 0.0 else "-z"] = true
		assert_true(near.values().all(func(b: bool) -> bool: return b), "a bay outlined round the car at %s" % c)
	var sign := root.get_node("ParkingSign") as Node3D
	assert_true(sign.get_child_count() > 0, "the sign is built")
	root.queue_free()
