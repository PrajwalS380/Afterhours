extends "res://tests/test_case.gd"
## The ground of a night (S-14): the lane stays as it was, and in the port quarter every way really is one.

static var _plan: KvLanePlan


func _quarter() -> KvLanePlan:
	if _plan == null:
		var t := Time.get_ticks_msec()
		_plan = KvLanePlan.make(true)
		print("QUARTER: %d blocks in %d ms" % [_plan.blocks.size(), Time.get_ticks_msec() - t])
	return _plan


func test_the_lane_is_what_it_was() -> void:
	var g := KvGround.at_level(5)
	assert_false(g.quarter)
	assert_eq(g.places, KvShelters.PLACES)
	var from := Vector2(4, 0.8)
	assert_eq(g.way(from, Vector2(80, 0.8)), KvResident.path(from, Vector2(80, 0.8), KvGround.GATES), "along the street")


## Computers walked straight through shelves and stood there (S-15).
func test_ways_go_round_things() -> void:
	for quarter: bool in [false, true]:
		var g := KvGround.of(quarter)
		var from := Vector2(4, 0.8)
		var far := Vector2(20, -60) if quarter else Vector2(98, 0.8)
		for p: Array in KvShelters.PLACES:
			for w: PackedVector2Array in [g.way(from, p[5]), g.way(p[5], from), g.way(p[5], far)]:
				for i in range(1, w.size()):
					if maxf(absf(w[i].y), absf(w[i - 1].y)) < 1.3 or minf(w[i].y, w[i - 1].y) < -12.5:
						continue
					var a := w[i - 1] if i > 1 else Vector2(KvRooms.beside(w[0])) * KvRooms.STEP + KvRooms.FROM
					assert_true(KvRooms.straight(a, w[i]) or i == w.size() - 1 and w[i].distance_to(a) < 1.2, "%s: %s to %s is free" % [p[0], a, w[i]])


## rooms.json is what the lane really is. After a change of the lane: res://tests/tools/kv_rooms_bake.tscn
func test_rooms_are_measured_anew() -> void:
	var now: PackedByteArray = await preload("res://tests/tools/kv_rooms_bake.gd").measure(self)
	var kept := Marshalls.base64_to_raw(str(JSON.parse_string(FileAccess.get_file_as_string(KvRooms.FILE)).free))
	var off := 0
	for i in kept.size():
		for k in 8:
			off += ((now[i] ^ kept[i]) >> k) & 1
	assert_true(off < 60, "%d places of 52576 are others now: bake again" % off)


func test_the_quarter_has_room_for_fifty() -> void:
	for level: int in [6, 7]:                                    # the ship isn't there yet, or comes in this night: no shelter (chapter 63, K-39)
		var before := KvGround.at_level(level)
		assert_false(before.places.any(func(p: Array) -> bool: return p[0] == "ship"), "no shelter in a ship that isn't there, level %d" % level)
		assert_eq(before.places.size(), 41 - (1 if before.last != "boat" else 0), "shelters, level %d" % level)
	var g := KvGround.of(true, "boat", "lies")
	assert_true(g.quarter)
	assert_eq(g.places.size(), 42, "shelters")
	var ids := {}
	for p: Array in g.places:
		ids[p[0]] = true
		assert_eq(KvShelters.of(p[0]), p)
		assert_eq(KvShelters.at(KvShelters.world(p[5], _quarter()) + Vector3(0, 0.1, 0)), p[0])
	assert_eq(ids.size(), 42, "no name twice")
	assert_true(g.wakes.size() >= 50)
	for i in g.wakes.size():
		for j in i:
			assert_true(g.wakes[i].distance_to(g.wakes[j]) > 3.5, "%s and %s wake apart" % [g.wakes[i], g.wakes[j]])
	assert_true(KvClothes.HANGS.size() + g.coats.size() >= ceili(50 * KvClothes.FOR_EACH), "coats")


## What stands in the way at `p`: higher than a step, lower than a head.
func _in_the_way(plan: KvLanePlan, p: Vector2, near: Array) -> String:
	var x := p.x
	var z := -p.y
	var y := plan.level(x, z)
	for b: KvLanePlan.Block in near:
		if x > b.lo.x - 0.22 and x < b.hi.x + 0.22 and z > b.lo.z - 0.22 and z < b.hi.z + 0.22 and not b.name.ends_with("step") and b.name != "floor" and b.name not in ["hall floor", "mud", "quay"] \
				and b.top(x, z) > y + 0.32 and b.bottom(x, z) < y + 1.8:
			return b.name
	return ""


func test_nothing_stands_in_any_way() -> void:
	var plan := _quarter()
	var g := KvGround.of(true, "boat", "lies")                   # with the ship: every shelter there is
	var near := {}                                                # block by block it would take minutes
	for b in plan.blocks:
		for i in range(floori((b.lo.x - 0.3) / 8.0), floori((b.hi.x + 0.3) / 8.0) + 1):
			for j in range(floori((b.lo.z - 0.3) / 8.0), floori((b.hi.z + 0.3) / 8.0) + 1):
				var sq := Vector2i(i, j)
				if not near.has(sq):
					near[sq] = []
				near[sq].append(b)
	var goals: Array = g.places.map(func(p: Array) -> Vector2: return p[5])
	goals.append_array(g.wakes)
	goals.append(Vector2(87, -5.6))
	var seen := {}
	var longest := 0.0
	var took := 0
	for i in goals.size():
		for j in goals.size():
			if i == j or (i * 7 + j) % 11:
				continue
			var t := Time.get_ticks_usec()
			var w := g.way(goals[i], goals[j])
			took = maxi(took, Time.get_ticks_usec() - t)
			assert_true(w[0].distance_to(goals[i]) < 0.1)
			assert_true(w[-1].distance_to(goals[j]) < 0.1)
			var long := 0.0
			for k in range(1, w.size()):
				long += w[k - 1].distance_to(w[k])
				var key := [w[k - 1].snapped(Vector2.ONE * 0.1), w[k].snapped(Vector2.ONE * 0.1)]
				if seen.has(key):
					continue
				seen[key] = true
				var n := ceili(w[k - 1].distance_to(w[k]) / 0.4)
				for q in n + 1:
					var p := w[k - 1].lerp(w[k], float(q) / maxi(n, 1))
					if absf(p.y) < KvLanePlan.SOUTH_END + 4.0 and p.x < 129.0:
						continue                                 # the lane has its own tests
					var what := _in_the_way(plan, p, near.get(Vector2i(floori(p.x / 8.0), floori(-p.y / 8.0)), []))
					if what != "":
						assert_true(false, "%s at %s on the way %s to %s" % [what, p.snapped(Vector2.ONE * 0.1), goals[i], goals[j]])
						break
			longest = maxf(longest, long)
			assert_true(long < goals[i].distance_to(goals[j]) * 1.5 + 220.0, "%s to %s: %.0f m" % [goals[i], goals[j], long])
	print("QUARTER: %d pieces of way, the longest way %.0f m, one takes at most %.1f ms" % [seen.size(), longest, took / 1000.0])


func test_doors_are_doors() -> void:
	var plan := _quarter()
	for h: Dictionary in KvQuarterPlan.insides():
		if h.kind in ["ship", "open_hall"]:
			continue
		for d: Array in h.doors:
			for out: float in [0.5, 0.2, 0.0, -0.2, -0.5]:
				var a := KvQuarterPlan.door(h, d, out)
				assert_eq(_in_the_way(plan, Vector2(a.x, -a.y), plan.blocks), "", "%s %s" % [h.id, d])


func test_a_body_walks_through_every_door() -> void:
	var lane := KvLane.new()
	lane.quarter = true
	lane.lamps = false
	add_child(lane)
	var w := KvWalker.new()
	add_child(w)
	w.set_physics_process(false)
	w.set_process(false)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	for h: Dictionary in KvQuarterPlan.insides():
		for d: Array in h.doors:
			for way: int in [1, -1]:
				var a := KvQuarterPlan.door(h, d, 2.2 * way)
				var b := KvQuarterPlan.door(h, d, -0.9 * way)
				w.place(Vector3(a.x, lane.plan.level(a.x, a.y) + 0.1, a.y), 0.0)
				var there := false
				for i in 110:
					var to := Vector2(b.x - w.body.global_position.x, b.y - w.body.global_position.z)
					there = to.length() < 0.35
					if there:
						break
					var c := InputCommand.new()
					c.move = Vector2(0, 1)
					c.yaw = atan2(-to.x, -to.y)
					w.body.apply_command(c, 1.0 / 30.0)
					await (Engine.get_main_loop() as SceneTree).physics_frame
				assert_true(there, "%s %s %s: stands at %s" % [h.id, d, "in" if way == 1 else "out", w.body.global_position])
	w.queue_free()
	lane.queue_free()


## Somebody who stands in a doorway goes straight out, not through the house: the hall's side doors are shut before the storm.
func test_from_a_doorway_the_way_leads_out() -> void:
	var g := KvGround.at_level(18)
	var way := g.way(Vector2(95.8, -6.5), Vector2(104.0, -40.0))
	assert_true(way[1].x > 96.4, "goes out first: %s" % way.slice(0, 3))
	way = g.way(Vector2(95.8, -6.5), Vector2(60.0, 0.0))
	assert_true(way[1].x > 96.4 and way[-1].is_equal_approx(Vector2(60, 0)), "along the lane too: %s" % way)
	way = g.way(Vector2(78.3, -7.0), Vector2(60.0, 0.0))
	assert_true(way[1].x < 77.6, "on the other side: %s" % way)
	way = g.way(Vector2(95.8, -6.5), Vector2(88.0, -8.0))
	assert_true(way[1].x < 95.6, "but in to the fire: %s" % way)


## Leaves lean with the wind, and none moves while time stands.
func test_growth_goes_with_the_night() -> void:
	assert_true(KvGrowth.sways(2.0) < 0.25 and KvGrowth.sways(20.0) > 0.9, "soft wind, storm")
	KvGroundPlan.wanted = true
	var g := KvGrowth.new()
	add_child(g)
	g.weather(0.6, 0.8)
	assert_near(g.leaves.get_shader_parameter("wind"), 0.8, 0.001, "wind")
	assert_near(g.stone.get_shader_parameter("wet"), 0.6, 0.001, "wet")
	g._process(0.5)
	var was: float = g.leaves.get_shader_parameter("now")
	g.stands = 1.0
	g._process(0.5)
	assert_near(g.leaves.get_shader_parameter("now"), was, 0.0001, "time stands")
	g.queue_free()
	KvGroundPlan.wanted = true
