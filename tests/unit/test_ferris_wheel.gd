extends "res://tests/test_case.gd"
## D-1276: the Ferris wheel part by part — a laced, lit wheel on lattice towers, and fifteen more gondolas that hang
## level from their pivots as it turns.


func _build() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	DateSpots.build(root, "ferris_wheel")
	return root


func test_wheel_is_built_from_parts_and_lit() -> void:
	var root := _build()
	var wheel := root.find_child("WheelParts", true, false) as MeshInstance3D
	assert_true(wheel != null, "the wheel is one part-built mesh")
	var names := []
	for i in wheel.mesh.get_surface_count():
		names.append((wheel.mesh as ArrayMesh).surface_get_name(i))
	assert_true("bulb" in names and "neon" in names, "bulbs, LED strips and neon rings glow")
	assert_true(wheel.mesh.get_faces().size() / 3 > 10000, "double rims, lacing, crossed spokes, hub")
	var box := wheel.mesh.get_aabb()
	assert_between(box.size.y, 48.0, 49.5, "a 24 m wheel")
	var stand := root.find_child("WheelStand", true, false) as MeshInstance3D
	assert_true(stand != null and stand.mesh.get_aabb().position.y > -3.3 and stand.mesh.get_aabb().position.y < -2.85, "towers stand on their footings, on the fair ground")
	assert_eq(root.find_children("Segment*", "MeshInstance3D", true, false).size(), 0)
	root.queue_free()


func test_gondolas_hang_level_as_the_wheel_turns() -> void:
	var root := _build()
	var ride := root.get_node("Outside")
	var g := root.find_child("Gondolas", true, false) as MultiMeshInstance3D
	assert_eq(g.multimesh.instance_count, FerrisParts.SLOTS - 1, "fifteen more cabins; ours is the sixteenth")
	var wheel: Node3D = ride.get("wheel")
	for t in [0.0, 47.0, 200.0]:
		var a: float = ride.angle_at(t)
		for slot in range(1, FerrisParts.SLOTS):
			var xf := FerrisParts.hang(slot, wheel.position, a, 24.0)
			assert_true(xf.basis.is_equal_approx(Basis()), "level, whatever the wheel's angle")
			assert_between(xf.origin.distance_to(wheel.position), 23.99, 24.01, "hanging from a pivot on the rim")
	# Our own cabin sits at slot 0, the bottom of the turned wheel, which the ride keeps at the cabin.
	ride.ride_to(47.0)
	var ours: Vector3 = ride.position + FerrisParts.hang(0, wheel.position, ride.angle_at(47.0), 24.0).origin
	assert_true(ours.distance_to(Vector3(0, 3.4, 6.0)) < 0.01, "the cabin's arm meets its own pivot")
	root.queue_free()
