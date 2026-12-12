extends "res://tests/test_case.gd"
## Kerbs, road markings, patches, manholes and drain grates on the Harbour's roads (D-1220).


func test_the_roads_are_dressed() -> void:
	var root := Node3D.new()
	add_child(root)
	var added := StreetSurface.add(root, 270.0)
	var chunks := added.filter(func(n: Node) -> bool: return n is MeshInstance3D)
	assert_eq(chunks.size(), 4 * 6, "one merged mesh per 100 m of road")
	var verts := 0
	for mi: MeshInstance3D in chunks:
		verts += mi.mesh.surface_get_array_len(0)
		assert_eq(mi.mesh.get_surface_count(), 1, "one draw call per stretch")
		assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no shadow cost")
		var box := mi.mesh.get_aabb()
		assert_true(box.end.y <= StreetSurface.KERB_H + 0.001, "nothing taller than a kerb (cars and people unaffected)")
	assert_true(verts < 150000, "light on memory, about 5 MB with the litter (%d vertices)" % verts)
	var man := root.get_node("Manholes") as MultiMeshInstance3D
	var gr := root.get_node("DrainGrates") as MultiMeshInstance3D
	assert_true(int(man.get_meta("count")) > 20, "manholes along the lanes")
	assert_true(int(gr.get_meta("count")) > 40, "drain grates at the kerbs")
	root.queue_free()


func test_junctions_stay_clear_of_kerbs() -> void:
	assert_true(StreetSurface._near_junction(100.0, 1.5), "the crossing itself")
	assert_true(StreetSurface._near_junction(-108.0, 1.5), "its corner")
	assert_false(StreetSurface._near_junction(0.0, 1.5), "between junctions")
	var runs := StreetSurface._open_runs(0.0, 200.0, 1.0)
	assert_eq(runs.size(), 2, "lines stop at the crossing and start again")
	assert_true((runs[0] as Vector2).y <= 92.0 and (runs[1] as Vector2).x >= 108.0, "with a gap the size of the junction")
