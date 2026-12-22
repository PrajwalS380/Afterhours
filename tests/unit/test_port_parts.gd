extends "res://tests/test_case.gd"
## L-518: lorries, container trucks, forklifts and floodlight masts in the working yards.


func test_every_prop_fits_its_collision() -> void:
	for id in PortParts.IDS:
		var look := BuildingParts.unit_mesh(id).get_aabb()
		var solid := AABB()
		for b: Array in PortParts.BODIES[id]:
			var ab := AABB((b[0] as Vector3) - (b[1] as Vector3) * 0.5, b[1])
			solid = ab if solid.size == Vector3.ZERO else solid.merge(ab)
		assert_true(look.position.y > -0.02, id + " stands on the ground")
		assert_true(solid.grow(1.1).encloses(look), "%s: nothing sticks far out of what stops you (%s / %s)" % [id, look, solid])


func test_the_yards_are_full_and_nothing_stands_in_anything() -> void:
	var m := HarbourMap.new()
	add_child(m)
	m.build(2026)
	var n := {}
	for p: Dictionary in m.port:
		n[p.sector] = int(n.get(p.sector, 0)) + 1
		var here := Vector2(p.pos.x, p.pos.z)
		for lp: Dictionary in m.loot_points:
			assert_true(here.distance_to(Vector2(lp.pos.x, lp.pos.z)) > 0.9, "loot stays reachable")
		for at: Vector3 in HarbourMap.INSERTIONS + m.extraction_points.values():
			assert_true(here.distance_to(Vector2(at.x, at.z)) > 3.0, "clear of where people land and leave")
	for s in ["containers", "warehouses", "docks"]:
		assert_true(int(n.get(s, 0)) >= 7, "%s has %d" % [s, int(n.get(s, 0))])
	print("PORT ", n, " of ", HarbourMap.PORT.size())
	m.free()


func test_container_blocks_fill_the_yards_the_same_for_everyone() -> void:
	var a := HarbourMap.new()
	add_child(a)
	a.build(2026)
	var b := HarbourMap.new()
	add_child(b)
	b.build(2026)
	assert_eq(a.cargo, b.cargo, "same seed, same containers: the server and phones agree")
	var n := {}
	for c: Dictionary in a.cargo:
		n[c.sector] = int(n.get(c.sector, 0)) + 1
		var here := Rect2(c.pos.x - (1.2 if c.turned else 3.0), c.pos.z - (3.0 if c.turned else 1.2), 2.4 if c.turned else 6.0, 6.0 if c.turned else 2.4)
		for lp: Dictionary in a.loot_points:
			assert_true(not here.has_point(Vector2(lp.pos.x, lp.pos.z)), "no loot inside a container")
		for l in a.ladders:
			assert_true(not here.has_point(Vector2(l.position.x, l.position.z)), "no ladder inside a container")
	print("CARGO ", n)
	assert_true(int(n.get("containers", 0)) >= 40, "the container yard is stacked (%d)" % int(n.get("containers", 0)))
	assert_true(int(n.get("docks", 0)) >= 6 and int(n.get("warehouses", 0)) >= 6, "so are the other two")
	a.free()
	b.free()
