extends "res://tests/test_case.gd"
## Boats built part by part (D-1214).


func _tris(n: Node) -> int:
	var t := 0
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var m := (c as MeshInstance3D).mesh
		if m is ArrayMesh:
			for i in m.get_surface_count():
				t += (m.surface_get_arrays(i)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return t


func test_both_boats_are_part_built_and_phone_sized() -> void:
	for id: String in ["bijli", "doonga"]:
		var l := BoatLook.build(load("res://game/data/vehicles/%s.tres" % id))
		add_child(l)
		var t := _tris(l)
		assert_true(t > 8000 and t < 120000, "%s: detailed but phone-sized (%d triangles)" % [id, t])
		assert_true(l.get_node_or_null("Hull") != null and l.get_node_or_null("HullFine") != null, "%s: hull + close-up layer" % id)
		assert_true(l.get_node_or_null("Motor/Body") != null, "%s: an outboard on its own pivot" % id)
		assert_true(l.get_node_or_null("Motor/Prop/Body") != null, "%s: a propeller that can spin" % id)
		l.queue_free()


func test_flat_faces_point_outward() -> void:
	# boxes and tube end caps wind like every other surface, so the renderer shows their outside
	var k := PartKit.new(true)
	k.box("wood", Color.WHITE, Vector3.ZERO, Vector3(1, 0.1, 0.3))
	var n := Node3D.new()
	var m: ArrayMesh = (k.commit(n, "B")[0] as MeshInstance3D).mesh
	var a := m.surface_get_arrays(0)
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, ix.size(), 3):
		var c := (vs[ix[t + 1]] - vs[ix[t]]).cross(vs[ix[t + 2]] - vs[ix[t]])
		assert_true(c.dot(ns[ix[t]]) < 0.0, "front faces are clockwise seen from outside")
	n.free()


func test_motor_tilts_up_when_parked_and_steers_with_the_boat() -> void:
	var d: VehicleData = load("res://game/data/vehicles/doonga.tres")
	var l := BoatLook.build(d) as BoatLook
	add_child(l)
	assert_true(l._motor.rotation.x < -0.9, "parked: the leg is tilted out of the water")
	var p := l.motor_pose(0.3, 0.0)
	assert_near(p.x, 0.0, 0.001, "running: the leg is down")
	assert_near(p.y, -0.3, 0.001, "a left turn swings the leg to push the stern right")
	l.queue_free()
