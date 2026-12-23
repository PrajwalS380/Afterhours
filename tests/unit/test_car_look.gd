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


func test_the_surface_knows_each_cars_measures() -> void:
	for id: String in IDS:
		var l := VehicleLook.build(load("res://game/data/vehicles/%s.tres" % id)) as CarLook
		add_child(l)
		var body := l.get_node("Body") as MeshInstance3D
		var m: ShaderMaterial
		var names := []
		for i in body.mesh.get_surface_count():
			names.append((body.mesh as ArrayMesh).surface_get_name(i))
			if names[-1] == "solid":
				m = body.mesh.surface_get_material(i)
		assert_true("lamp" in names and "carglass" in names, "%s: headlamps with depth, glass that can crack" % id)
		assert_true(m != null and m.shader.resource_path.ends_with("vehicle_finish.gdshader"), "%s: the vehicles' own surface" % id)
		var wheels: Vector3 = m.get_shader_parameter("wheels")
		assert_near(wheels.x, l._wheels[0].position.z, 0.01, "%s: spray starts at the front wheel" % id)
		assert_near(wheels.y, l._wheels[2].position.z, 0.01, "%s: and at the rear one" % id)
		var shut: Vector4 = m.get_shader_parameter("shut")
		assert_true(shut.x < shut.y and shut.w >= 2.0, "%s: the front door shuts ahead of the rear one" % id)
		l.free()


func test_damage_shows_and_heals_with_health_only() -> void:
	var d: VehicleData = load("res://game/data/vehicles/pikoo.tres")
	var v := Vehicle.new()
	v.data = d
	v.health = d.health
	var l := VehicleLook.build(d) as CarLook
	add_child(l)
	var body := l.get_node("Body") as MeshInstance3D
	l.animate(v, 0.1)
	assert_true(body.get_instance_shader_parameter("hurt") == null, "as new: nothing is set")
	v.health = d.health * 0.5
	l.animate(v, 0.1)
	assert_near(body.get_instance_shader_parameter("hurt"), 0.5, 0.03, "half its health gone: dents to match")
	assert_near(v.health, d.health * 0.5, 0.001, "looking at it changes nothing")
	v.health = d.health
	l.animate(v, 0.1)
	assert_near(body.get_instance_shader_parameter("hurt"), 0.0, 0.001, "repaired: smooth again")
	v.free()
	l.free()


func test_the_van_driver_sees_the_dials() -> void:
	for id: String in ["pikoo", "saranga", "garuda", "dabba"]:
		var l := VehicleLook.build(load("res://game/data/vehicles/%s.tres" % id)) as CarLook
		add_child(l)
		var at := l._cockpit()
		var seat: Vector3 = l.data.seats[0]
		var gap: float = seat.z - (at.hub as Vector3).z
		assert_true(gap > 0.15 and gap < 0.75, "%s: the wheel is in front of the driver (%.2f m)" % [id, gap])
		assert_true(seat.y + 0.7 - (at.hub as Vector3).y > 0.25, "%s: and below their eyes" % id)
		l.free()


func test_headlamps_switch_on_with_the_engine() -> void:
	var l := VehicleLook.build(load("res://game/data/vehicles/saranga.tres")) as CarLook
	add_child(l)
	assert_near(l._lamp_mat.get_shader_parameter("on"), 0.0, 0.001, "parked: dark")
	l.set_engine(true)
	assert_near(l._lamp_mat.get_shader_parameter("on"), 1.0, 0.001, "running: lit")
	l.free()
