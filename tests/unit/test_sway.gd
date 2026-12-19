extends "res://tests/test_case.gd"
## Wires and stall cloth moving in the wind (D-1257).


func test_wires_are_held_at_the_poles_and_free_mid_span() -> void:
	var lamps: Array[Vector3] = [Vector3(0, 0, 0), Vector3(30, 0, 0), Vector3(200, 0, 0)]
	assert_eq(HarbourDetail.wire_spans(lamps).size(), 1, "only neighbours under 40 m are wired")
	var mi := HarbourDetail._wires(lamps)
	var arrays := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	assert_eq(verts.size(), (7 * 12 + 16) * 2, "power lines, the cable bundle and a coil, as line pairs")
	var most := 0.0
	for i in verts.size():
		var v := verts[i]
		if absf(v.x) < 0.01 or absf(v.x - 30.0) < 0.01:
			assert_true(uvs[i].x < 0.001, "held still where it meets a pole")
		most = maxf(most, uvs[i].x)
	assert_true(most > 0.99, "free in the middle of the span")
	assert_true(mi.material_override is ShaderMaterial, "the swaying wire shader")
	mi.free()


func test_stall_roofs_billow_but_their_frames_stay_put() -> void:
	var mesh := BuildingParts.unit_mesh("stall_veg") as ArrayMesh
	var cloth := -1
	for i in mesh.get_surface_count():
		if mesh.surface_get_name(i) == "cloth":
			cloth = i
	assert_true(cloth >= 0, "the tarp and valance are their own surface")
	var m := mesh.surface_get_material(cloth) as ShaderMaterial
	assert_true(m != null and float(m.get_shader_parameter("sway")) > 0.0, "and it sways")
	var solid := PartKit.shared("solid") as ShaderMaterial
	assert_true(float(solid.get_shader_parameter("sway") if solid.get_shader_parameter("sway") != null else 0.0) == 0.0,
		"the shared finish stays still")
