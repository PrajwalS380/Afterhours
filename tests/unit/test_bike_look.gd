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
