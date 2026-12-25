extends "res://tests/test_case.gd"
## Realism pass (D-1210): the Tez 160 is built part by part with PartKit and stays cheap to draw.


func _bike() -> BikeLook:
	var d: VehicleData = load("res://game/data/vehicles/tez.tres")
	var l := VehicleLook.build(d)
	add_child(l)
	return l as BikeLook


func _surfaces(n: Node) -> int:
	var total := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := (c as MeshInstance3D).mesh
		if m:
			total += m.get_surface_count()
	return total


func test_bike_is_built_from_parts() -> void:
	var b := _bike()
	assert_true(b != null, "bikes get the part-by-part look")
	assert_true(b.find_child("Steer", true, false) != null, "a steering head that turns on the raked axis")
	assert_true(b.find_child("FrontWheel", true, false) != null and b.find_child("RearWheel", true, false) != null)
	var tris := 0
	for c in b.find_children("*", "MeshInstance3D", true, false):
		var m := (c as MeshInstance3D).mesh
		for i in m.get_surface_count():
			tris += (m.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	assert_true(tris > 20000, "real detail: %d triangles" % tris)
	assert_true(tris < 160000, "still phone-sized: %d triangles" % tris)
	assert_true(_surfaces(b) <= 24, "few draw calls: %d surfaces in all" % _surfaces(b))
	b.queue_free()


func test_fine_parts_fade_with_distance() -> void:
	var b := _bike()
	var fine := 0
	for c in b.find_children("*Fine", "MeshInstance3D", true, false):
		fine += 1
		assert_true((c as MeshInstance3D).visibility_range_end <= PartKit.FINE_RANGE + 0.01)
	assert_true(fine >= 3, "bolts, chain links and tread sit in close-up layers")
	b.queue_free()


func test_steering_and_wheels_move() -> void:
	var b := _bike()
	var v := Vehicle.create(b.data, false)
	add_child(v)
	v.speed = 10.0
	v.steer = 0.3
	b.animate(v, 0.1)
	var steer: Node3D = b.find_child("Steer", true, false)
	assert_true(absf(steer.rotation.y - 0.3) < 0.001, "the bars turn the way the bike goes (D-1606)")
	var wheel: Node3D = (b.find_child("RearWheel", true, false) as Node3D).get_child(0)
	assert_true(absf(wheel.rotation.x) > 0.1, "the wheels roll")
	v.queue_free()
	b.queue_free()


func test_the_rider_sees_their_own_bike() -> void:
	# D-3003, D-3004: from the rider's eyes, looking down at the controls, the meter faces them and is inside the picture.
	var b := _bike()
	var s := b.seating(0, null)
	var eye: Vector3 = (s.hips as Vector3) + Basis(Vector3.RIGHT, float(s.recline)) * Vector3(0, 0.62, 0) + Vector3(0, 0.13, -0.15)   # as PlayerBody.seated_eye()
	var look := Vector3(0, -0.85, -0.75).normalized()
	var meter := b.global_transform.affine_inverse() * b._dials.global_transform
	assert_true(look.angle_to(meter.origin - eye) < deg_to_rad(20.0), "the meter is near the middle when you look down")
	assert_true(meter.basis.z.normalized().dot((eye - meter.origin).normalized()) > 0.93, "it faces the rider")
	for h: Vector3 in s.hands:
		assert_true(absf(asin((h - eye).normalized().dot(look.cross(Vector3.RIGHT).normalized()))) < deg_to_rad(33.0), "both hands are in the picture")
	b.queue_free()


func test_the_hands_are_on_the_grips() -> void:
	var b := _bike()
	var s := b.seating(0, null)
	for i in 2:
		var g := BikeDash.grip(b._bar_centre(), -1.0 if i == 0 else 1.0)
		assert_true(Geometry3D.get_closest_point_to_segment(s.hands[i], g[0], g[1]).distance_to(s.hands[i]) < 0.01, "hand %d is on its grip" % i)
	b.queue_free()


func test_the_meter_follows_the_ride() -> void:
	var b := _bike()
	var v := Vehicle.create(b.data, false)
	add_child(v)
	v.ambient = true
	b.animate(v, 0.1)
	assert_near(b._dials.get_instance_shader_parameter("gear"), 0.0, 0.001, "neutral when standing")
	v.speed = 20.0
	v.steer = -0.4
	b.animate(v, 0.1)
	assert_near(b._dials.get_instance_shader_parameter("kmh"), 72.0, 0.01, "20 m/s reads 72 km/h")
	assert_near(b._dials.get_instance_shader_parameter("gear"), 4.0, 0.001, "fourth gear")
	assert_near(b._dials.get_instance_shader_parameter("lit"), 1.0, 0.001, "lit while it runs")
	assert_near(b._dials.get_instance_shader_parameter("turn"), -1.0, 0.001, "the right arrow blinks")
	v.queue_free()
	b.queue_free()
