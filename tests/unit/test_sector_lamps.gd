extends "res://tests/test_case.gd"
## LC-002 sector lamps (SectorLamps): light stays on each sector's free side, no shadows, nothing collides, and the
## lamps join their sector's power cut.


func test_lamps_stay_on_the_free_side_and_join_power_cuts() -> void:
	var map := Node3D.new()
	add_child(map)
	var lights := {}
	for id in SectorLamps.LAMPS:
		lights[id] = []
	var root := SectorLamps.add_all(map, lights)
	assert_eq(root.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing collides")
	for id: String in SectorLamps.LAMPS:
		var c := HarbourMap.sector_center(id)
		assert_eq((lights[id] as Array).size(), (SectorLamps.LAMPS[id] as Array).size(), "%s lamps in its power cut" % id)
		for l: OmniLight3D in lights[id]:
			var side: Vector3 = SectorLamps.LAMP_SIDE[id]
			assert_true((l.position - c).dot(side) - l.omni_range >= 0.0, "%s: light stays on the free side" % id)
			assert_false(l.shadow_enabled, "%s: no shadows" % id)
			assert_eq(HarbourMap.sector_at(l.position), id, "%s: lamp inside its sector" % id)
	assert_false(SectorLamps.LAMPS.has("market"), "Market Square's ground pieces are full")
	map.free()
