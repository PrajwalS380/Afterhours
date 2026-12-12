extends "res://tests/test_case.gd"
## Part-built street props: LPG cylinder, AC unit, food cart, shop signs, meter box (D-1217).


func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var b := mi.transform * mi.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func test_every_prop_builds_a_real_mesh() -> void:
	for id in StreetProps.IDS:
		var p := StreetProps.build(id)
		var meshes := p.find_children("*", "MeshInstance3D", true, false)
		assert_true(meshes.size() > 0, "%s has a mesh" % id)
		var tris := 0
		for m in meshes:
			var mesh := (m as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				tris += mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX].size() / 3
		assert_true(tris > 40 and tris < 30000, "%s triangle count is sane (%d)" % [id, tris])
		p.free()


func test_wall_props_sit_against_the_wall() -> void:
	for id in StreetProps.WALL:
		var p := StreetProps.build(id)
		var box := _aabb(p)
		assert_true(absf(box.position.z - StreetProps.BACK) < 0.08, "%s back touches the wall (%.3f)" % [id, box.position.z])
		assert_true(box.position.y > 0.5, "%s hangs up the wall" % id)
		p.free()
	var lpg := StreetProps.build("lpg_cylinder")
	assert_true(absf(_aabb(lpg).position.y) < 0.03, "the cylinder stands on the ground")
	lpg.free()


func test_meshes_are_shared() -> void:
	var a := StreetProps.build("ac_unit")
	var b := StreetProps.build("ac_unit")
	var ma := a.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mb := b.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	assert_true(ma.mesh == mb.mesh, "one AC mesh for every AC on the map")
	a.free()
	b.free()
