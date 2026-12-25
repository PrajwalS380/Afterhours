extends "res://tests/test_case.gd"
## The stranded ship (K-39): how it comes, that one can walk and climb on it, and that server and phones agree.

var _b: PlayerBody
var _tick := 0


func _root() -> Window:
	return (Engine.get_main_loop() as SceneTree).root


func _step(way: Vector3, stick := 1.0, jump := false) -> void:
	var c := InputCommand.new()
	_tick += 1
	c.tick = _tick
	c.yaw = atan2(-way.x, -way.z)
	c.move = Vector2(0, stick)
	if jump:
		c.buttons |= InputCommand.Flag.JUMP
	_b.apply_command(c, 1.0 / 30.0)


func _a_body(lane: KvLane, tall := 1.75) -> void:
	_b = preload("res://game/actors/player.tscn").instantiate()
	_b.pace = KvPace.new()
	_b.ways = KvWays.of(lane.plan)
	_root().add_child(_b)
	if tall != 1.75 and _b.has_method("set_tall"):
		_b.call("set_tall", tall)


## Straight to a point. Says whether it got there.
func _walk(to: Vector3, most := 500) -> bool:
	for i in most:
		var d := to - _b.global_position
		d.y = 0.0
		if d.length() < 0.35:
			return true
		_step(d.normalized())
	return false


func _lane(last := "boat", ship := "lies") -> KvLane:
	var lane := KvLane.new()
	lane.quarter = true
	lane.lamps = false
	lane.last = last
	lane.ship = ship
	_root().add_child(lane)
	return lane


func test_it_isnt_there_on_level_6_and_comes_on_level_7() -> void:
	assert_eq([KvShipPlan.tonight(6), KvShipPlan.tonight(7), KvShipPlan.tonight(8), KvShipPlan.tonight(25)], ["none", "comes", "lies", "lies"])
	var none := KvLanePlan.make(true, "boat", "none")
	assert_false(none.blocks.any(func(b: KvLanePlan.Block) -> bool: return b.group in ["ship", "ship rubble"]), "no block of it on level 6")
	assert_near(none.level(-25, 160), none.data.foot, 0.01, "and no floor")
	for n: int in [6, 7]:
		assert_false(KvGround.at_level(n).places.any(func(p: Array) -> bool: return p[0] == "ship"), "no shelter on level %d" % n)
		assert_false(KvGround.at_level(n).coats.any(func(c: Array) -> bool: return c[1] < -18.3), "no coat in it on level %d" % n)
	assert_true(KvGround.at_level(9).places.any(func(p: Array) -> bool: return p[0] == "ship"), "a shelter on level 9")
	assert_true(KvGround.at_level(9).coats.any(func(c: Array) -> bool: return c[1] < -18.3), "with coats")


func test_it_comes_without_a_jump_and_spares_the_crane() -> void:
	var plan := KvLanePlan.make(true, "ferry", "comes")
	var legs := plan.blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.name == "crane leg" and b.lo.x < -10.0 and b.lo.z > 100.0)
	assert_true(legs.size() > 4, "the crane near it")
	var was := KvShipPlan.pose(plan, 0.0)
	var t := 0.0
	var bites := -INF
	while t < KvShipPlan.LIES_S + 1.0:
		var at := KvShipPlan.pose(plan, t)
		for z: float in [0.0, 46.0, 92.0]:
			var v: float = (at * Vector3(-6.7, 0, z)).distance_to(was * Vector3(-6.7, 0, z)) / 0.05
			assert_true(v < 7.0, "%.1f m/s at %.2f s, %.0f m from the bow" % [v, t, z])
		if t > KvShipPlan.STRIKES_S - 5.0 and int(t * 20.0) % 4 == 0:
			for i in range(0, 80):
				for h: float in [0.1, 2.4, 5.8]:
					var p := at * KvShipPlan.side(i * 0.75, h, 1.0)
					if p.y < 4.6 and p.x > -18.0:                # below 2.2 m over the quay: what a person could touch
						bites = maxf(bites, p.x)
						assert_true(KvShipPlan.BITE.grow(5.0).has_point(Vector2(p.x, p.z)), "it breaks the quay only where stones lie afterwards: %s at %.1f" % [p, t])
					for b: KvLanePlan.Block in legs:
						assert_false(p.x > b.lo.x and p.x < b.hi.x + 2.0 and p.z > b.lo.z and p.z < b.hi.z and p.y > b.lo.y and p.y < b.hi.y, "through the crane's leg at %.1f s: %s" % [t, p])
		was = at
		t += 0.05
	assert_true(bites > -16.6 and bites < -13.9, "how far into the quay: %.1f" % bites)
	assert_true(KvShipPlan.pose(plan, KvShipPlan.LIES_S - 0.001).is_equal_approx(KvShipPlan.lies(plan)) or KvShipPlan.pose(plan, KvShipPlan.LIES_S - 0.001).origin.distance_to(KvShipPlan.lies(plan).origin) < 0.02, "it ends where it lies")


func test_nothing_of_it_stops_anybody_before_it_lies() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := _lane("ferry", "comes")
	var r := KvSurvive.new()
	r.begin(7, 3, KvShelters.houses(KvGround.at_level(7)))
	var s := KvShip.new()
	s.setup(lane, r)
	_root().add_child(s)
	s.set_physics_process(false)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var ask := func(from: Vector3, to: Vector3) -> bool:
		return not lane.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()
	var side := [Vector3(-15, 3.4, 150), Vector3(-25, 3.4, 150)]
	var stairs := [Vector3(-17.0, 5.0, 161.5), Vector3(-17.0, 2.55, 161.5)]
	var top: float = lane.plan.climbs[-1][1].y
	assert_false(ask.call(side[0], side[1]), "open water at first")
	assert_false(ask.call(stairs[0], stairs[1]), "no steps, no ramp")
	assert_true(top < -20.0, "and no ladder")
	var told := []
	s.struck.connect(func(_at: Vector3) -> void: told.append("struck"))
	s.lies.connect(func() -> void: told.append("lies"))
	r.t = KvShipPlan.STRIKES_S + 0.1
	s._physics_process(0.03)
	assert_false(ask.call(side[0], side[1]), "still only a picture while it grinds along")
	r.t = KvShipPlan.LIES_S + 0.1
	s._physics_process(0.03)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	assert_true(ask.call(side[0], side[1]), "its side stops you now")
	assert_true(ask.call(stairs[0], stairs[1]), "the steps are there")
	assert_near(lane.plan.climbs[-1][1].y, top + s._sunk, 0.01, "the ladder too")
	assert_eq(told, ["struck", "lies"], "each once")
	s.free()
	lane.free()


func test_over_the_ladder_across_the_deck_and_down_into_the_hold() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := _lane()
	_a_body(lane)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var foot: float = lane.plan.data.foot
	_b.global_position = Vector3(-15.0, foot + 0.05, KvShipPlan.LADDER)
	for i in 400:
		_step(Vector3(-1, 0, 0), 0.7)
		if _b.global_position.y > foot + 4.6 and not _b.is_climbing() and not _b.is_mantling():
			break
	for i in 25:
		_step(Vector3(-1, 0, 0), 0.6)
	var p := _b.global_position
	assert_near(p.y, KvShipPlan.deck(lane.plan, p.x), 0.15, "it stands on the leaning deck at %s" % p)
	assert_eq(KvShelters.at(p), "", "up there one is not in a shelter")
	assert_true(_walk(Vector3(-20.0, 0, 179.8)), "along the hatch: %s" % _b.global_position)
	assert_true(_walk(Vector3(-25.2, 0, 180.0)), "between the hatches: %s" % _b.global_position)
	assert_true(_walk(Vector3(-29.0, 0, 180.0)), "round the winch: %s" % _b.global_position)
	assert_true(_walk(Vector3(-28.7, 0, KvShipPlan.WAY_DOWN.y)), "to the way down: %s" % _b.global_position)
	_step(Vector3(1, 0, 0), 0.0, true)
	var floor_ := foot + KvQuarterPlan.SHIP_UP
	for i in 500:
		_step(Vector3(-1, 0, 0) if _b.is_climbing() else Vector3(1, 0, 0), -1.0 if _b.is_climbing() else 0.0)
		if _b.global_position.y < floor_ + 0.2 and not _b.is_climbing() and not _b.is_mantling():
			break
	assert_near(_b.global_position.y, floor_, 0.15, "down in the hold: %s" % _b.global_position)
	assert_eq(KvShelters.at(_b.global_position), "ship", "in a shelter now")
	assert_true(_walk(Vector3(-20.5, 0, 168.0)) and _walk(Vector3(-19.6, 0, 161.5)) and _walk(Vector3(-15.0, 0, 161.5)), "out through its torn side: %s" % _b.global_position)
	assert_near(_b.global_position.y, foot, 0.1, "on the quay again")
	_b.free()
	lane.free()


func test_the_last_shelter_has_one_way_in() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := _lane("ship")
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var w := KvShipPlan.WAY_DOWN
	var y := KvShipPlan.deck(lane.plan, w.x)
	var hit := lane.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(w.x + 0.5, y + 2.0, w.y), Vector3(w.x + 0.5, y - 2.0, w.y), 1))
	assert_true(not hit.is_empty() and hit.position.y > y - 0.2, "the lid over the ladder is shut")
	assert_eq(lane.plan.climbs.filter(func(l: Array) -> bool: return l[0].x < -20.0).size(), 0, "and no ladder leads down")
	lane.free()


## Nothing in the hold stands on the straight ways that computer players take.
func test_the_ways_in_the_hold_are_free() -> void:
	var plan := KvLanePlan.make(true)
	var ends := [Vector2(-19.2, 161.5), Vector2(-26, 164)]
	for c: Array in KvQuarterPlan.data().coats:
		if c[1] < -18.3:
			ends.append(Vector2(c[1], c[2]))
	for i in ends.size():
		for j in i:
			for k in 101:
				var p: Vector2 = ends[i].lerp(ends[j], k / 100.0)
				for b in plan.blocks:
					if b.group == "ship" and b.name not in ["hold floor", "deck", "hull", "door step"] and b.lo.y < 4.8:
						assert_false(p.x > b.lo.x - 0.3 and p.x < b.hi.x + 0.3 and p.y > b.lo.z - 0.3 and p.y < b.hi.z + 0.3, "%s stands at %s" % [b.name, p])


func test_its_looks_are_there_and_light_enough() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := KvLane.new()
	lane.quarter = true
	lane.dressed = true
	lane.solid = false
	_root().add_child(lane)
	var ship := lane.quarter_look.ship
	var tris := 0
	for m: MeshInstance3D in ship.near + ship.things:
		var n: int = m.mesh.surface_get_array_index_len(0) / 3
		tris += n
		var a := m.mesh.surface_get_arrays(0)
		var bad := {}
		for i: int in a[Mesh.ARRAY_VERTEX].size():
			var out: Vector3 = a[Mesh.ARRAY_NORMAL][i]
			if not (a[Mesh.ARRAY_VERTEX][i] as Vector3).is_finite() or not (a[Mesh.ARRAY_TEX_UV][i] as Vector2).is_finite() or absf(out.length() - 1.0) > 0.02:
				bad[str(a[Mesh.ARRAY_VERTEX][i].snapped(Vector3.ONE * 0.1)) + str(out)] = true
		assert_true(bad.is_empty(), "%s: a side that looks nowhere, %d: %s" % [m.name, bad.size(), str(bad.keys().slice(0, 3))])
		print("SHIP %s: %d triangles" % [m.name, n])
	assert_true(tris < 110000, "%d triangles in all" % tris)
	for tier in 3:
		ship.look_from(Vector3(-10, 4, 161), tier)
		assert_true(ship.near[0].visible and not ship.plain[0].visible, "near: everything")
		ship.look_from(Vector3(60, 4, 60), tier)
		assert_true(ship.plain[0].visible and not ship.near[0].visible, "far away: one mesh")
	lane.free()
