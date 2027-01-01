extends "res://tests/test_case.gd"
## The island's edge (O-3): no walls and no end, on every side steps into the sea, and the sea brings everybody back.


## The lane and the port alone; the big island's coast has its own tests (test_kv_wide_ground).
func _plan(quarter: bool) -> KvLanePlan:
	KvGroundPlan.wanted = false
	var p := KvLanePlan.make(quarter, "boat", "none")
	KvGroundPlan.wanted = true
	return p


## The highest ground under a point, as the plan has it.
func _ground(p: KvLanePlan, x: float, z: float) -> float:
	var best := -INF
	for b in p.blocks:
		if x >= b.lo.x and x <= b.hi.x and z >= b.lo.z and z <= b.hi.z and b.name not in ["sea wall"]:
			best = maxf(best, b.top(x, z))
	return best


func test_no_walls_at_the_edge() -> void:
	for quarter: bool in [false, true]:
		for b in _plan(quarter).blocks:
			assert_true(b.name not in ["quarter wall", "harbour wall", "harbour edge", "tram street end"], "a wall at the end of the world: %s" % b.name)


func test_every_way_out_ends_in_the_sea() -> void:
	for quarter: bool in [false, true]:
		var p := _plan(quarter)
		p.blocks = p.blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.group != "cover")      # the ground: one walks round a boat that stands on it
		var land := KvShorePlan.land(p)
		var lines := [[Vector2(125, 0), Vector2(1, 0)], [Vector2(125, -14), Vector2(0, -1)]]
		if quarter:
			lines += [[Vector2(105, 60), Vector2(1, 0)], [Vector2(105, 150), Vector2(1, 0)], [Vector2(105, 220), Vector2(1, 0)], [Vector2(5, 226), Vector2(0, 1)], [Vector2(60, 226), Vector2(0, 1)], [Vector2(104, 226), Vector2(0, 1)], [Vector2(-10, 226), Vector2(0, 1)]]
		else:
			lines += [[Vector2(125, 14), Vector2(0, 1)]]
		for l: Array in lines:
			var last := _ground(p, l[0].x, l[0].y)
			var d := 0.0
			while float(KvShorePlan.out(land, l[0].x + l[1].x * d, l[0].y + l[1].y * d)[0]) < KvShorePlan.FULL + 1.0:
				d += 0.1
				var at: Vector2 = l[0] + l[1] * d
				var y := _ground(p, at.x, at.y)
				if y > last + 0.45 and y > last + 3.0:                    # a house of the last row: one goes round it
					break
				assert_true(y > -1.0, "a hole at %s" % at)
				assert_true(last - y < 0.45, "%s: from %.2f down to %.2f at %s, no step is so high" % [quarter, last, y, at])
				last = y
			assert_true(last < 0.0 or last > 5.0, "%s: the line from %s ends in the sea: %.2f" % [quarter, l[0], last])


func test_the_swell_grows_and_leads_home() -> void:
	var land := KvShorePlan.land(_plan(true))
	assert_eq(KvShorePlan.carries(land, Vector3(60, 0, 100)), Vector3.ZERO, "nothing on land")
	var last := 0.0
	var edge: Rect2 = land[1]
	for d in range(0, 20):
		var v := KvShorePlan.carries(land, Vector3(edge.end.x + d, -0.35, 150))
		assert_true(-v.x >= last - 0.001 and absf(v.z) < 0.001, "%d m out: %s" % [d, v])
		last = -v.x
	assert_true(last > 6.5 * KvShorePlan.wades(1.35), "out there it's faster than anybody runs in water: %.1f" % last)
	assert_eq(KvShorePlan.carries(land, Vector3(edge.end.x + 18, 0.9, 150)), Vector3.ZERO, "only who stands in it")


## Somebody who runs out to sea and never turns round: they are brought back again and again, and get up again anywhere.
func test_nobody_gets_away_and_everybody_gets_back() -> void:
	await get_tree().process_frame
	var lane := KvLane.new()
	lane.quarter = true
	lane.ship = "none"
	KvGroundPlan.wanted = false
	get_tree().root.add_child(lane)
	KvGroundPlan.wanted = true
	var land := KvShorePlan.land(lane.plan)
	for c: Array in [[Vector3(112, 0, 150), Vector2(1, 0)], [Vector3(60, 0, 232), Vector2(0, 1)], [Vector3(150, 0, 0), Vector2(1, 0)], [Vector3(125, 0, -40), Vector2(0, -1)], [Vector3(-23, 0, 60), Vector2(-1, 0)], [Vector3(-12, 0, 0), Vector2(-1, 0)]]:
		var w := KvWalker.new()
		lane.add_child(w)
		w.ways = KvWays.of(lane.plan)
		w.body.ways = w.ways
		var at: Vector3 = c[0]
		at.y = _ground(lane.plan, at.x, at.z) + 0.05
		var yaw := atan2(-c[1].x, -c[1].y)
		w.place(at, yaw)
		w.set_physics_process(false)
		w.set_process(false)
		var most := 0.0
		for i in 30 * 25:
			var cmd := InputCommand.new()
			cmd.yaw = yaw
			cmd.move = Vector2(0, 1)
			cmd.buttons = InputCommand.Flag.SPRINT
			w.body.apply_command(cmd, 1.0 / 30.0)
			most = maxf(most, float(KvShorePlan.out(land, w.body.global_position.x, w.body.global_position.z)[0]))
		assert_true(most < KvShorePlan.FULL, "from %s one gets %.1f m out" % [c[0], most])
		assert_true(w.body.global_position.y > -0.6, "stands on the sea bed: %s" % w.body.global_position)
		for i in 30 * 14:                              # and lets go: the swell brings them to where they can stand up
			w.body.apply_command(InputCommand.new(), 1.0 / 30.0)
		var rest: float = KvShorePlan.out(land, w.body.global_position.x, w.body.global_position.z)[0]
		assert_true(rest < KvShorePlan.FREE + 3.0, "carried back to %.1f m" % rest)
		var sit := InputCommand.new()
		sit.buttons = InputCommand.Flag.CROUCH
		var deep := w.body.global_position.y < KvShorePlan.SEA - 0.75
		w.body.apply_command(sit, 1.0 / 30.0)
		w.body.apply_command(InputCommand.new(), 1.0 / 30.0)
		if deep:
			assert_eq(w.body.stance, PlayerBody.Stance.STAND, "nobody sits below the water")
		w.queue_free()
	lane.queue_free()


func test_the_sea_is_cold_and_the_ebb_is_not() -> void:
	assert_true(KvShorePlan.deep(Vector3(170, -0.35, 0), 0.0) > 1.2, "up to the chest")
	assert_true(KvShorePlan.deep(Vector3(170, -0.35, 0), 0.0, true) < 0.4, "it has run out")
	assert_true(KvShorePlan.deep(Vector3(10, 2.6, 0), 0.0) < 0.0, "the street is dry")
	assert_true(KvShorePlan.deep(Vector3(10, 2.6, 0), 3.0) > 0.3, "but not on a flood night")


## Its sound walks along the coast with you, and is never where two pieces of land meet.
func test_the_surf_is_where_the_sea_is_nearest() -> void:
	var land := KvShorePlan.land(_plan(true))
	var look := KvShoreLook.new()
	look._lands = land
	for eye: Vector3 in [Vector3(98, 6, 150), Vector3(50, 4, 215), Vector3(-10, 4, 90), Vector3(40, 4, 0), Vector3(20, 4, 24)]:
		look.hear(eye)
		var at := Vector2(look.surf.position.x, look.surf.position.z)
		assert_near(KvShoreLook._off(land, at), 0.0, 0.02, "at the water: %s" % at)
	look.hear(Vector3(98, 6, 150))
	assert_true(look.surf.position.x > 107.0 and absf(look.surf.position.z - 150.0) < 0.1, "beside you: %s" % look.surf.position)
	look.free()


func test_the_surf_never_ends() -> void:
	await get_tree().process_frame
	var lane := KvLane.new()
	get_tree().root.add_child(lane)
	var far := KvFar.new()
	get_tree().root.add_child(far)
	var look := KvShoreLook.new()
	look.setup(lane, far)
	var w: AudioStreamWAV = look.surf.stream
	assert_eq(w.loop_mode, AudioStreamWAV.LOOP_FORWARD)
	assert_near(w.loop_end / float(w.mix_rate), 6.5, 0.02)
	look.weather(20.0)
	assert_true(look.water.mesh.get_faces().size() / 3 < 12000, "a light sheet: %d" % (look.water.mesh.get_faces().size() / 3))
	look.free()
	far.free()
	lane.free()


## Out of the sea on foot, without a jump and straight on (no cover stands before these places), over every kind of steps: round the lane's hill, and up to the quay (K-63).
func test_one_walks_out_of_the_sea() -> void:
	for wide: bool in [false, true]:
		await get_tree().process_frame
		KvGroundPlan.wanted = wide
		var lane := KvLane.new()
		lane.quarter = wide
		lane.ship = "none"
		get_tree().root.add_child(lane)
		KvGroundPlan.wanted = true
		await get_tree().physics_frame
		for c: Array in ([[Vector3(-24, 0, 24), Vector3.RIGHT], [Vector3(-24, 0, 82.5), Vector3.RIGHT], [Vector3(-24, 0, 108), Vector3.RIGHT], [Vector3(-24, 0, 221), Vector3.RIGHT]] if wide
				else [[Vector3(85.9, 0, -66), Vector3.BACK], [Vector3(50.1, 0, 66), Vector3.FORWARD], [Vector3(97, 0, -74), Vector3.BACK], [Vector3(174, 0, 0), Vector3.LEFT]]):
			var w := KvWalker.new()
			lane.add_child(w)
			w.ways = KvWays.of(lane.plan)
			w.body.ways = w.ways
			var at: Vector3 = c[0]
			at.y = _ground(lane.plan, at.x, at.z) + 0.05
			var yaw := atan2(-c[1].x, -c[1].z)
			w.place(at, yaw)
			w.set_physics_process(false)
			w.set_process(false)
			var i := 0
			while i < 30 * 40 and w.body.global_position.y < KvShorePlan.WET:
				var cmd := InputCommand.new()
				cmd.yaw = yaw
				cmd.move = Vector2(0, 1)
				w.body.apply_command(cmd, 1.0 / 30.0)
				i += 1
			assert_true(w.body.global_position.y >= KvShorePlan.WET, "wide %s: from %s one comes to %s in %.0f s" % [wide, at, w.body.global_position, i / 30.0])
			w.queue_free()
		lane.queue_free()
		await get_tree().process_frame
