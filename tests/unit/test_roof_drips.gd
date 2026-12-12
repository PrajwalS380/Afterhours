extends "res://tests/test_case.gd"
## Drips off the roofs in the rain (D-1253).


func test_drips_hang_round_every_roof_edge() -> void:
	var root := Node3D.new()
	add_child(root)
	var bds := [{"sector": "market", "c": Vector3(10, 0, 20), "w": 9.0, "d": 4.5, "height": 6.0},
		{"sector": "docks", "c": Vector3(0, 0, 0), "w": 1.0, "d": 1.0, "height": 1.0}]
	var made := RoofDrips.build(root, bds)
	assert_eq(made.size(), 1, "one draw for the sector; too-low sheds have none")
	var mm := (made[0] as MultiMeshInstance3D).multimesh
	assert_eq(mm.instance_count, 10 + 10 + 5 + 5, "every ~0.9 m round the edge")
	for xf: Transform3D in RoofDrips.transforms(bds)["market"]:
		assert_true(absf(xf.basis.y.length() - 6.0) < 0.001 and absf(xf.origin.y - 3.0) < 0.001, "roof to ground")
		var off := xf.origin - Vector3(10, xf.origin.y, 20)
		assert_true(absf(off.x) > 4.5 + 0.05 or absf(off.z) > 2.25 + 0.05, "just outside the walls")
	var shader := ((mm.mesh as QuadMesh).material as ShaderMaterial).shader
	assert_true(shader.code.contains("rain_amount"), "the drips follow the weather")
	root.queue_free()
