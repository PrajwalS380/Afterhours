extends "res://tests/test_case.gd"
## The Fort map (DR-021 part 2, D-1106): the walls, the walkway, the tower's stairs and top are where FortLayout says,
## bodies can stand on them, the gates block until breached, and the navigation mesh links the outside to the tower.

const PlayerScene := preload("res://game/actors/player.tscn")


func _make(items := {}) -> Array:
	var r := SiegeRules.new()
	r.set_physics_process(false)
	add_child(r)
	var none: Array[PlayerBody] = []
	r.start(none, [[] as Array[PlayerBody]], ["A"] as Array[String], items)
	var m := FortMap.new()
	add_child(m)
	m.build(r.props, true, false)
	r.prop_changed.connect(func(id: String) -> void: m.show_prop(id, r.props[id]))
	return [r, m]


func _ray_down(from: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -40, 0))
	var hit := get_viewport().world_3d.direct_space_state.intersect_ray(q)
	return (hit.position as Vector3).y if hit else -INF


func _ray(from: Vector3, to: Vector3) -> bool:
	var hit := get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))
	return not hit.is_empty()


func test_walkway_tower_top_and_gates() -> void:
	var rm := _make({"attack": [{"ladder": 2}]})
	var r: SiegeRules = rm[0]
	var m: FortMap = rm[1]
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_near(_ray_down(Vector3(-10, 20, -FortLayout.HALF + 1.0)), FortLayout.WALK_Y, 0.05, "the walkway on the north wall")
	assert_true(FortLayout.on_battlements(Vector3(-10, FortLayout.WALK_Y, -FortLayout.HALF + 1.0)))
	var top := _ray_down(FortLayout.TOWER + Vector3(-2, 30, 0))
	assert_near(top, FortLayout.TOWER_TOP_Y, 0.05, "the tower's top")
	assert_true(FortLayout.on_tower_top(FortLayout.TOWER + Vector3(-2, top, 0)))
	var gate: Vector3 = FortLayout.GATES.north_gate
	assert_true(_ray(gate + Vector3(0, 1.5, -6), gate + Vector3(0, 1.5, 6)), "the gate blocks")
	assert_eq(get_tree().get_nodes_in_group(Ladder.GROUP).size(), 2, "the bought ladders lean on the walls")
	r.damage_prop("north_gate", INF)
	await get_tree().process_frame
	await get_tree().physics_frame
	assert_false(_ray(gate + Vector3(0, 1.5, -6), gate + Vector3(0, 1.5, 6)), "breached: open")
	var w: Vector3 = FortLayout.BREACHES.west_wall
	assert_true(_ray(w + Vector3(-6, 1.5, 0), w + Vector3(6, 1.5, 0)), "a weak section is still a wall")
	for c in get_tree().get_nodes_in_group(Ladder.GROUP):
		var d: Array = (c as Ladder).data()
		assert_near((d[1] as Vector3).y, FortLayout.WALK_Y, 0.01, "a ladder reaches the walkway")
		assert_false(FortLayout.inside_walls(d[0]), "and stands outside")
	m.queue_free()
	r.free()


func test_bots_can_walk_from_outside_to_the_tower_top() -> void:
	var rm := _make()
	var m: FortMap = rm[1]
	await get_tree().physics_frame
	var map := m.get_world_3d().navigation_map
	var start := Vector3(0, 0, -70)
	var goal := FortLayout.TOWER + Vector3(-2, FortLayout.TOWER_TOP_Y, -1)
	var path := PackedVector3Array()
	var give_up := Time.get_ticks_msec() + 5000   # the navigation map is built on a side thread: wait by the clock
	while Time.get_ticks_msec() < give_up:
		path = NavigationServer3D.map_get_path(map, start, goal, true)
		if not path.is_empty():
			break
		await get_tree().physics_frame
	assert_true(path.size() > 2, "a path exists")
	assert_near(path[path.size() - 1].y, FortLayout.TOWER_TOP_Y, 0.6, "up the stairs to the top")
	var wall := NavigationServer3D.map_get_path(map, Vector3(0, 0, 0), Vector3(-10, FortLayout.WALK_Y, -FortLayout.HALF + 1.0), true)
	assert_near(wall[wall.size() - 1].y, FortLayout.WALK_Y, 0.6, "up the ramps to the walkway")
	m.queue_free()
	(rm[0] as Node).free()


## D-1588: the Fort's finery is looks only (no collision), leaves gates and weak walls open, and each flood lights
## only its own wall, so no wall goes over the phone's 8 lamps a mesh.
func test_the_royal_dressing_is_looks_only() -> void:
	for side in 4:
		for i in 9:
			var x := -24.0 + i * 6.0
			var at := Basis(Vector3.UP, side * PI * 0.5) * Vector3(x, 0, FortLayout.HALF)
			var near := 99.0
			for p: Vector3 in FortLayout.GATES.values() + FortLayout.BREACHES.values():
				near = minf(near, at.distance_to(p))
			if near < 4.8:   # half an opening (3 m) and half an arch (1.8 m)
				assert_true(FortDressing._open_at(side, x, 4.6), "no arch across an opening (side %d, %.0f)" % [side, x])
	for build: Callable in [FortDressing.arch, FortDressing.chhatri, FortDressing.gate_front, FortDressing.tuft, FortDressing.bush, FortDressing.flood]:
		var k := PartKit.new(false)
		build.call(k)
		assert_true(k.mesh().get_surface_count() in [1, 2, 3, 4], "few draw calls each")
	var k2 := PartKit.new(false)
	FortDressing.gate_front(k2)
	var used := 0
	for s in k2.mesh().get_surface_count():
		for v: Vector3 in k2.mesh().surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			if absf(v.x) < 2.9 and v.y < 3.9:
				used += 1
	assert_eq(used, 0, "nothing drawn across the gateway")
