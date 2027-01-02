extends "res://tests/test_case.gd"
## What KvSeen's table leaves out of the picture (K-65): it must fit the plan as it is now, and whoever runs round a corner or turns
## as fast as the thumb allows must miss nothing. Each picture is drawn with what was chosen for the one before.

const RUN := 7.0                         ## m/s: faster than anybody
const FRAME := 1.0 / 30.0
const WAYS := {"out of the lane into its court": [Vector2(30, 0), Vector2(46, 0), Vector2(46, -8)], "round the corner of two streets in the port": [Vector2(50, 37.5), Vector2(28, 37.5), Vector2(28, 60)]}
const POINTS := 60


func test_the_table_was_made_from_this_plan() -> void:
	assert_eq(KvSeen.table().made, KvSeen.fingerprint(KvLanePlan.make(true, "boat", "none")), "houses, things or plants have moved. Run tests/tools/kv_growth_seen.tscn -- DIR and tools/kv/island/seen.py DIR/seen.json")


func test_nothing_in_sight_is_missing_on_the_run() -> void:
	await get_tree().process_frame
	var lane := KvLane.new()
	lane.quarter = true
	lane.dressed = true
	lane.lamps = false
	lane.ship = "none"
	lane.last = "boat"
	get_tree().root.add_child(lane)
	for i in 3:
		await get_tree().physics_frame
	var things := {}                                       # name → [is it drawn?, points all over its outside]
	var rng := RandomNumberGenerator.new()
	rng.seed = 65
	var add := func(n: String, box: AABB, drawn: Callable) -> void:
		var at := PackedVector3Array()
		for k in POINTS:
			var p := Vector3(rng.randf(), rng.randf(), rng.randf())
			p[[0, 0, 2, 2, 1][k % 5]] = [0.0, 1.0, 0.0, 1.0, 1.0][k % 5]
			at.append(box.position + box.size * p)
		things[n] = [drawn, at]
	for id: String in lane.quarter_look.houses:
		var h: KvHouse = lane.quarter_look.houses[id]
		add.call("house " + id, _walls(h), func() -> bool: return h.visible)
	for i in lane.back_rows.rows.size():
		var h: KvHouse = lane.back_rows.rows[i].house
		add.call("back %d" % i, _walls(h), func() -> bool: return h.visible)
	for q: Array in [["hall %d", lane.quarter_look.halls.pieces], ["shed %d", lane.back_rows.pieces]]:
		for i in q[1].size():
			var p: Dictionary = q[1][i]
			if p.plain:
				add.call(q[0] % i, p.box, func() -> bool: return p.plain.visible or p.near[0].visible)
	for i in lane.quarter_look.yard.pieces.size():
		var p: Dictionary = lane.quarter_look.yard.pieces[i]
		add.call("yard %d" % i, p.box, func() -> bool: return p.plain.visible or p.near.visible or lane.quarter_look.yard.far.visible)
	var space := lane.get_world_3d().direct_space_state
	for what: String in WAYS:
		var way: Array = WAYS[what]
		var was := Vector3.INF
		var hidden := 0
		var missing := {}
		for s in way.size() - 1:
			var long: float = way[s].distance_to(way[s + 1])
			for k in int(long / (RUN * FRAME)):
				var p: Vector2 = way[s].move_toward(way[s + 1], k * RUN * FRAME)
				var eye := Vector3(p.x, lane.plan.level(p.x, p.y) + 2.1, p.y)
				if was != Vector3.INF:                       # all round: then it doesn't matter how fast one turns
					for n: String in things:
						if things[n][0].call() or lane.port_far.parts[maxi(KvPortFar.part_of(things[n][1][0]), 0)].far:
							continue
						hidden += 1
						var hit := 0
						for to: Vector3 in things[n][1]:
							var q := PhysicsRayQueryParameters3D.create(eye, eye.lerp(to, 0.995), 1)
							hit += int(space.intersect_ray(q).is_empty())
						if hit > 0:
							missing[n] = maxi(missing.get(n, 0), hit)
				lane.look_from(eye)
				was = eye
		print("  %s: %d times something was left out, in sight all the same: %s" % [what, hidden, missing])
		assert_true(hidden > 100, "the table is used")
		assert_true(missing.is_empty(), "%s: %s" % [what, missing])
	lane.queue_free()
	await get_tree().process_frame


## Its four walls and its roof, without what hangs on them.
func _walls(h: KvHouse) -> AABB:
	var s: Dictionary = h.told.size
	return h.transform * AABB(Vector3(0, 0.3, -s.deep), Vector3(s.wide, s.storeys * s.storey, s.deep)).grow(0.05)


## Behind a river's bank or a hill the port isn't drawn. What counts as hidden there must really be: 300 places, looked at point by point.
func test_what_the_land_hides_is_hidden() -> void:
	KvGroundPlan.wanted = true
	var land := KvGroundPlan.the()
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var hidden := 0
	var all := 0
	var wrong := 0
	var took := 0
	var boxes: Array[AABB] = []
	for i in KvPortFar.PARTS.x * KvPortFar.PARTS.y:
		boxes.append(KvPortFar.box_of(i))
	for n in 300:
		var x := rng.randf_range(180, 560)
		var z := rng.randf_range(-250, 280)
		if n % 2 == 0:                                                        # half of them in the river
			var r: Array = [Vector2(330, -96), Vector2(336, -30), Vector2(358, 30), Vector2(372, 92), Vector2(386, 150)]
			var k := rng.randi() % 4
			var p := (r[k] as Vector2).lerp(r[k + 1], rng.randf())
			x = p.x + rng.randf_range(-8, 8)
			z = p.y
		if not land.is_free(x, z) or land.level(x, z) < 0.4:
			continue
		var eye := Vector3(x, maxf(land.level(x, z), 0.6) + rng.randf_range(1.2, 2.2), z)
		for i in boxes.size():
			all += 1
			var t := Time.get_ticks_usec()
			var gone := KvSeen._hidden(eye, boxes[i])
			took = maxi(took, Time.get_ticks_usec() - t)
			if not gone:
				continue
			hidden += 1
			for m in 12:
				var b: AABB = boxes[i]
				var to := b.position + b.size * Vector3(rng.randf(), rng.randf_range(0.6, 1.0), rng.randf())
				var free := true
				for s in 300:
					var p := eye.lerp(to, s / 300.0)
					if p.distance_to(eye) > 0.5 and p.distance_to(eye) < eye.distance_to(to) - 12.0 and land.level(p.x, p.z) > p.y:
						free = false
						break
				wrong += 1 if free else 0
	print("SEEN by the land %d of %d hidden, %d wrong, one asks at most %d us" % [hidden, all, wrong, took])
	assert_true(hidden > all * 0.1, "%d of %d" % [hidden, all])
	assert_eq(wrong, 0, "in sight all the same")
