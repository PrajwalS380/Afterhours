extends "res://tests/test_case.gd"
## Cars built part by part (D-1213).

const IDS := ["pikoo", "saranga", "dabba"]


func _tris(n: Node) -> int:
	var t := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := (c as MeshInstance3D).mesh
		for i in m.get_surface_count():
			t += (m.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return t


func test_every_car_is_built_part_by_part_and_cheap() -> void:
	for id: String in IDS:
		var d: VehicleData = load("res://game/data/vehicles/%s.tres" % id)
		var l := VehicleLook.build(d)
		add_child(l)
		assert_true(l is CarLook, "%s uses the part-built car" % id)
		var t := _tris(l)
		assert_true(t > 15000 and t < 160000, "%s: detailed but phone-sized (%d triangles)" % [id, t])
		var body := l.get_node("Body") as MeshInstance3D
		assert_true(body.mesh.get_surface_count() <= 6, "%s: one solid surface + glass + lamps" % id)
		assert_true(l.get_node_or_null("BodyFine") != null, "%s: a close-up layer for small parts" % id)
		l.queue_free()


func test_cars_differ_and_share_meshes() -> void:
	var a := VehicleLook.build(load("res://game/data/vehicles/pikoo.tres"))
	var b := VehicleLook.build(load("res://game/data/vehicles/pikoo.tres"))
	var c := VehicleLook.build(load("res://game/data/vehicles/dabba.tres"))
	for n in [a, b, c]:
		add_child(n)
	assert_true((a.get_node("Body") as MeshInstance3D).mesh == (b.get_node("Body") as MeshInstance3D).mesh, "the same model reuses its meshes")
	assert_true(_tris(a) != _tris(c), "a hatch and a van are different shapes")
	for n in [a, b, c]:
		n.queue_free()


func test_front_wheels_steer_and_all_roll() -> void:
	var d: VehicleData = load("res://game/data/vehicles/saranga.tres")
	var v := Vehicle.new()                 # not in the tree: only its state is read
	v.data = d
	v.health = d.health
	var l := VehicleLook.build(d) as CarLook
	add_child(l)
	v.steer = 0.3
	v.speed = 5.0
	l.animate(v, 0.1)
	var front: Node3D = l._wheels[0]
	var rear: Node3D = l._wheels[2]
	assert_near(front.rotation.y, 0.3, 0.001, "front wheels steer")
	assert_near(rear.rotation.y, 0.0, 0.001, "rear wheels don't")
	assert_true(absf((front.get_child(0) as Node3D).rotation.x) > 0.1, "wheels roll")
	assert_true(front.get_node_or_null("Caliper") != null, "the caliper turns with the wheel but doesn't spin")
	v.free()
	l.queue_free()


func test_auto_is_built_part_by_part_and_its_front_wheel_steers() -> void:
	var d: VehicleData = load("res://game/data/vehicles/tuk.tres")
	var l := VehicleLook.build(d)
	add_child(l)
	assert_true(l is AutoLook, "the three-wheeler uses its own part-built look")
	var t := _tris(l)
	assert_true(t > 8000 and t < 120000, "tuk: detailed but phone-sized (%d triangles)" % t)
	assert_true(l.get_node_or_null("BodyFine") != null, "tuk: a close-up layer for seams and small parts")
	var v := Vehicle.new()
	v.data = d
	v.health = d.health
	v.steer = 0.25
	v.speed = 4.0
	l.animate(v, 0.1)
	var front: Node3D = l._wheels[0]
	assert_true(front.position.z < 0.0, "the first wheel is the front one")
	assert_near(front.rotation.y, 0.25, 0.001, "the single front wheel steers")
	assert_true(absf((front.get_child(0) as Node3D).rotation.x) > 0.05, "it rolls")
	v.free()
	l.queue_free()
