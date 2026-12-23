extends "res://tests/test_case.gd"
## C-06 (D-3008): the Night Market's stalls, shops and stone carry their own light, without real light slots.


func _market() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	HubDistrict.build(root)
	return root


func test_every_stall_is_lit_from_inside() -> void:
	var root := _market()
	var stalls := 0
	for g in root.find_children("BuildingParts_hub_*", "MultiMeshInstance3D", true, false):
		if not (String(g.name).contains("_bz_") or String(g.name).contains("_stall_")):
			continue
		stalls += 1
		var mesh := (g as MultiMeshInstance3D).multimesh.mesh as ArrayMesh
		var lit := false
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i) as ShaderMaterial
			lit = lit or (m != null and m.shader == MarketGlow.STALL)
		assert_true(lit, "%s has its bulbs' light" % g.name)
		var id := String(g.name).trim_prefix("BuildingParts_hub_")
		var shared := BuildingParts.unit_mesh(id)
		assert_true(shared != mesh, "%s: LAST CALL's own copy is left alone" % id)
		assert_eq(shared.get_surface_count(), mesh.get_surface_count(), "%s: no more draws than before" % id)
	assert_true(stalls >= 6, "all kinds of stall (%d)" % stalls)
	root.queue_free()


func test_the_market_keeps_within_the_phones_lights() -> void:
	var root := _market()
	var lamps: Array[Vector3] = []
	for l in root.find_children("*", "OmniLight3D", true, false):
		lamps.append((l as Node3D).position)
	assert_true(lamps.size() <= 7, "7 real lights at most (%d)" % lamps.size())
	# wherever people walk, a warm lamp is near enough to see a face by
	for z in range(-22, 23, 4):
		for x: float in [-9.0, 0.0, 9.0]:
			var best := INF
			for p in lamps:
				if p.y > 2.0:
					best = minf(best, Vector2(p.x - x, p.z - z).length())
			assert_true(best < 11.0, "a lamp near %s,%s (%.1f m)" % [x, z, best])
	root.queue_free()


func test_the_glow_never_collides() -> void:
	var root := Node3D.new()
	add_child(root)
	MarketGlow.open_shops(root, [[Transform3D(), 5], [Transform3D(Basis(), Vector3(4, 0, 0)), 2]], 2.2, 2.3)
	var stalls: Array[Color] = []
	stalls.resize(18)
	var shops: Array[Color] = []
	shops.resize(24)
	MarketGlow.ground(root, stalls, shops, Vector2(14, 28))
	MarketGlow.steam(root, [[Vector3.ZERO, 1.2]])
	assert_eq(root.find_children("*", "CollisionObject3D", true, false).size(), 0)
	var doors := root.get_node("OpenShops") as MeshInstance3D
	assert_eq(doors.mesh.get_surface_count(), 1, "all open shops are one draw")
	assert_near(doors.mesh.get_aabb().size.y, 2.3, 0.001)
	root.queue_free()
