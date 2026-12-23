extends "res://tests/test_case.gd"
## The auto-rickshaw's cockpit (D-3001).


func _tuk() -> AutoLook:
	var l := VehicleLook.build(load("res://game/data/vehicles/tuk.tres")) as AutoLook
	add_child(l)
	return l


func _tris(mi: MeshInstance3D) -> int:
	var t := 0
	for i in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(i)
		t += ((a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
	return t


func test_the_needle_and_the_lamps_follow_the_drive() -> void:
	var l := _tuk()
	var v := Vehicle.new()                 # not in the tree: only its state is read
	v.data = l.data
	v.health = l.data.health
	v.ambient = true                       # somebody drives it
	v.speed = 10.0
	v.steer = 0.4
	l.animate(v, 0.1)
	assert_near(l._dials.get_instance_shader_parameter("kmh"), 36.0, 0.01, "10 m/s reads 36 km/h")
	assert_near(l._dials.get_instance_shader_parameter("lit"), 1.0, 0.001, "lit while it runs")
	assert_near(l._dials.get_instance_shader_parameter("turn"), 1.0, 0.001, "the indicator lamp blinks in a turn")
	assert_true(float(l._dials.get_instance_shader_parameter("odo")) > AutoDash.ODO_KM, "the odometer counts")
	assert_near(l._dials.get_instance_shader_parameter("hurt"), 0.0, 0.001, "no engine warning when it is fine")
	if l._cabin_light:
		assert_true(not l._cabin_light.visible, "passing traffic never switches a real light on")
	v.ambient = false
	v.speed = 0.0
	v.steer = 0.0
	v.health = l.data.health * 0.2
	l.animate(v, 0.1)
	assert_near(l._dials.get_instance_shader_parameter("lit"), 0.0, 0.001, "dark when parked")
	assert_near(l._dials.get_instance_shader_parameter("turn"), 0.0, 0.001, "indicator off going straight")
	assert_near(l._dials.get_instance_shader_parameter("hurt"), 1.0, 0.001, "engine warning when badly damaged")
	v.free()
	l.queue_free()


func test_the_hands_are_on_the_grips() -> void:
	var l := _tuk()
	var s := l.seating(0, null)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var on := Geometry3D.get_closest_point_to_segment(s.hands[i], AutoDash.V(0.957, 1.02, side * 0.285), AutoDash.V(0.93, 1.02, side * 0.425))
		assert_true(on.distance_to(s.hands[i]) < 0.02, "hand %d is on its grip" % i)
	l.queue_free()


func test_the_cockpit_keeps_the_road_in_view() -> void:
	# From the driver's eyes, straight on and 8 degrees down, nothing solid is in the way: only the glass.
	var l := _tuk()
	var eye := Vector3(0, 1.4, -0.63)
	var tri := (l.get_node("Body") as MeshInstance3D).mesh as ArrayMesh
	for x: float in [-0.35, -0.15, 0.0, 0.15, 0.35]:
		for down: float in [0.0, 0.14]:
			var dir := Vector3(x, -down, -1.0).normalized()
			for i in tri.get_surface_count():
				if tri.surface_get_name(i) == "screen":
					continue
				var a := tri.surface_get_arrays(i)
				var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var hit := false
				for t in range(0, idx.size(), 3):
					if Geometry3D.ray_intersects_triangle(eye, dir, p[idx[t]], p[idx[t + 1]], p[idx[t + 2]]) != null:
						hit = true
						break
				assert_true(not hit, "the road is clear at x %.2f, down %.2f (%s)" % [x, down, tri.surface_get_name(i)])
	l.queue_free()


func test_it_stays_its_size_and_cheap() -> void:
	var l := _tuk()
	var body := l.get_node("Body") as MeshInstance3D
	var fine := l.get_node("BodyFine") as MeshInstance3D
	assert_true(_tris(body) < 45000, "main mesh: %d triangles" % _tris(body))
	assert_true(_tris(fine) < 45000, "close-up mesh: %d triangles" % _tris(fine))
	print("AUTO body %d fine %d dials %d" % [_tris(body), _tris(fine), _tris(l._dials)])
	assert_true(body.mesh.get_surface_count() <= 6, "%d surfaces" % body.mesh.get_surface_count())
	assert_true(l._dials.visibility_range_end > 0.0, "the dials are only drawn from near")
	var box := body.mesh.get_aabb()
	assert_true(box.size.x < 1.65 and box.size.y < 1.9 and box.size.z < 3.0, "no wider than its mirrors: %s" % box.size)
	assert_true(l.find_children("*", "CollisionObject3D", true, false).is_empty(), "looks never collide")
	l.queue_free()
