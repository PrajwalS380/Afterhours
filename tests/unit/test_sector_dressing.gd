extends "res://tests/test_case.gd"
## LC-002 realism pass for Container Yard and Fish Market (SectorDressing): looks only, nothing that collides, new
## lamps only in ground pieces with spare lamp slots, and every prop fades out with distance.


func _check(root: Node3D, c: Vector3, label: String, sector := "") -> void:
	assert_eq(root.find_children("*", "CollisionObject3D", true, false).size(), 0, "%s: nothing collides" % label)
	var props := root.get_child_count()
	assert_true(props > 10, "%s: props placed (%d)" % [label, props])
	for g in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := g as GeometryInstance3D
		if gi.material_override is StandardMaterial3D and (gi.material_override as StandardMaterial3D).emission_enabled:
			continue   # glowing fixtures stay visible far away, like the street lamp heads
		if gi.get_parent() != root:
			assert_true(gi.visibility_range_end > 0.0, "%s: %s fades out" % [label, gi.name])
	var lights := root.find_children("*", "OmniLight3D", true, false)
	if (sector if sector != "" else label) == "market":
		assert_eq(lights.size(), 0, "market: no new lamps (every ground piece there already has 8)")
		return
	assert_true(lights.size() >= 2, "%s: real lamps" % label)
	for l: OmniLight3D in lights:
		# The ground pieces on the far side of the centre already carry 8 lamps (the roads): stay on the free side.
		var side: Vector3 = SectorDressing.LAMP_SIDE[sector if sector != "" else label]
		assert_true((l.position - c).dot(side) - l.omni_range >= 0.0, "%s: lamp light stays in the free ground pieces" % label)
		assert_false(l.shadow_enabled, "%s: no lamp shadows (phone budget)" % label)


func test_container_yard_dressing() -> void:
	var map := Node3D.new()
	add_child(map)
	var c := HarbourMap.sector_center("containers")
	var stacks := []
	for i in 30:
		stacks.append({"pos": c + Vector3(-75 + 15 * (i % 10), 1.3, -70 + 20 * (i / 10)), "size": Vector3(6.0, 2.6, 2.4),
			"turned": i % 4 == 0})
	var root := SectorDressing.dress_containers(map, c, stacks)
	_check(root, c, "containers")
	map.free()


func test_fish_market_dressing() -> void:
	var map := Node3D.new()
	add_child(map)
	var c := HarbourMap.sector_center("fish_market")
	_check(SectorDressing.dress_fish_market(map, c), c, "fish market", "fish_market")
	map.free()


func test_town_sectors_dressing() -> void:
	for id in ["warehouses", "apartments", "metro", "rooftops", "market", "nightclub"]:
		var map := Node3D.new()
		add_child(map)
		var c := HarbourMap.sector_center(id)
		var root: Node3D = Callable(SectorDressing, "dress_" + id).call(map, c)
		_check(root, c, id)
		map.free()


func test_lamps_join_the_power_cut() -> void:
	var map := HarbourMap.new()
	map.sector_lights = {"containers": [], "fish_market": []}
	add_child(map)
	SectorDressing.dress_containers(map, HarbourMap.sector_center("containers"), [])
	SectorDressing.dress_fish_market(map, HarbourMap.sector_center("fish_market"))
	assert_eq(map.sector_lights.containers.size(), SectorDressing.YARD_LAMPS.size())
	assert_eq(map.sector_lights.fish_market.size(), SectorDressing.MARKET_LAMPS.size())
	map.free()


func test_materials_replace_only_looks() -> void:
	var holder := Node3D.new()
	add_child(holder)
	var batch := GreyboxBatch.new(holder, Greybox.new(holder))
	SectorDressing.container_materials(batch)
	SectorDressing.fish_market_materials(batch)
	for key in ["containers/container_red", "containers/crane", "fish_market/market_hall", "fish_market/stall"]:
		assert_true(batch._material_overrides.has(key), "%s has a photoscanned material" % key)
	holder.free()
