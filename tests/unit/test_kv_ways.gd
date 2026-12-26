extends "res://tests/test_case.gd"
## Over the roofs of the first lane (piece 21): every move of the plan is really made by the body, and nobody falls off.

var _lane: KvLane
var _b: PlayerBody
var _tick := 0


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _start() -> void:
	await _tree().process_frame
	_lane = KvLane.new()
	_lane.lamps = false
	_tree().root.add_child(_lane)
	_b = preload("res://game/actors/player.tscn").instantiate()
	_b.pace = KvPace.new()
	_b.ways = KvWays.of(_lane.plan)
	_tree().root.add_child(_b)
	for i in 3:
		await _tree().physics_frame


func _stop() -> void:
	_b.free()
	_lane.free()


func _step(way: Vector3, stick := 1.0, jump := false, sprint := false, look := Vector3.ZERO) -> void:
	var c := InputCommand.new()
	_tick += 1
	c.tick = _tick
	var l := look if look != Vector3.ZERO else way
	c.yaw = atan2(-l.x, -l.z)
	var local := Basis(Vector3.UP, c.yaw).inverse() * way
	c.move = Vector2(local.x, -local.z) * stick
	if jump:
		c.buttons |= InputCommand.Flag.JUMP
	if sprint:
		c.buttons |= InputCommand.Flag.SPRINT
	_b.apply_command(c, 1.0 / 30.0)


## Goes toward a point until close, or `s` seconds are over.
func _to(p: Vector3, s := 12.0, stick := 0.6) -> bool:
	for i in int(s * 30.0):
		var d := (p - _b.global_position) * Vector3(1, 0, 1)
		if d.length() < 0.25 and not _b.is_climbing() and not _b.is_mantling():
			return true
		_step(d.normalized(), minf(stick, d.length() + 0.3))
	return false


func test_the_whole_way_over_the_roofs() -> void:
	await _start()
	var first: Dictionary = _lane.plan.route[0]
	_b.global_position = first.from
	for i in 10:
		_step(Vector3.FORWARD, 0.0)
	for m: Dictionary in _lane.plan.route:
		var d: Vector3 = (m.to - m.from) * Vector3(1, 0, 1)
		var way := d.normalized()
		assert_true(await _to(m.from) or _b.is_climbing(), "%s: gets to its beginning, is at %s, wants %s" % [m.name, _b.global_position, m.from])
		match m.how:
			"climb over", "jump":
				_step(way if m.how == "jump" else Vector3(0, 0, -1), 0.0, true, false, way if m.how == "jump" else Vector3(0, 0, -1))
				assert_true(_b.is_mantling(), m.name + ": the body goes")
				for i in 90:
					if _b.is_mantling():
						_step(way, 0.0)
			"pipe", "ladder":
				if m.to.y < m.from.y:
					_step(way, 0.0, true)
					assert_true(_b.is_mantling(), m.name + ": over the edge")
					for i in 600:
						if _b.is_mantling() or _b.is_climbing():
							_step(-way, -1.0 if _b.is_climbing() else 0.0, false, false, -way)
				else:
					for i in 600:
						_step(way)
						if i > 30 and not _b.is_climbing() and not _b.is_mantling():
							break
		var end: Vector3 = m.to - way * 0.7 if m.how == "walk" else m.to      # nearer, the thumb already takes the pipe
		await _to(end, 25.0)
		assert_true(_b.global_position.distance_to(end) < 0.75, "%s: ends at %s, wanted %s" % [m.name, _b.global_position, m.to])
		_b.global_position = Vector3(end.x, _b.global_position.y, end.z)
	_stop()


func test_nobody_falls_from_a_roof_by_accident() -> void:
	await _start()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var r: Dictionary = _lane.plan.data.heights
	for at: Vector3 in [Vector3(30, r.N4, -5), Vector3(36, r.N5, -5), Vector3(32, r.S4, 5), Vector3(42, r.S5, 5), Vector3(54, r.S6, 5), Vector3(85, r.godown, 5)]:
		_b.global_position = at
		_b.velocity = Vector3.ZERO
		var way := Vector3.FORWARD
		for i in 900:
			if i % 25 == 0:
				way = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
			_step(way, 1.0)
		assert_true(_b.global_position.y > at.y - 1.2, "from %s to %s" % [at, _b.global_position])
	_stop()


func test_a_runner_leaps_and_a_walker_stops() -> void:
	await _start()
	var r: Dictionary = _lane.plan.data.heights
	_b.global_position = Vector3(43, r.S5, 4.6)
	for i in 90:
		_step(Vector3.RIGHT, 0.6)
	assert_true(_b.global_position.y > r.S5 - 0.2 and _b.global_position.x < 47.1, "a walker stops at the edge: %s" % _b.global_position)
	_b.global_position = Vector3(43, r.S5, 4.6)
	for i in 48:
		_step(Vector3.RIGHT, 1.0, false, true)
	for i in 40:
		_step(Vector3.RIGHT, 0.0)
	assert_true(absf(_b.global_position.y - r.S6) < 0.2 and _b.global_position.x > 48.6, "a runner lands on S6: %s" % _b.global_position)
	_stop()


func test_both_sides_of_a_connection_see_the_same() -> void:
	await _start()
	var r: Dictionary = _lane.plan.data.heights
	_b.global_position = Vector3(46.4, r.S5, 4.6)
	_step(Vector3.RIGHT, 0.0, true)
	for i in 8:
		_step(Vector3.RIGHT, 0.0)
	var state := _b.get_move_state()
	var p := _b.global_position
	for i in 10:
		_step(Vector3.RIGHT, 0.0)
	var once := _b.global_position
	_b.global_position = p
	_b.set_move_state(state)
	for i in 10:
		_step(Vector3.RIGHT, 0.0)
	assert_true(_b.global_position.distance_to(once) < 0.001, "in the middle of a jump, played again")
	_stop()


# ---------------------------------------------------------------- on a mountain (chapter 64, S-17)

var _rocks: Array[Node] = []


func _block(at: Vector3, size: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	b.position = at
	_tree().root.add_child(b)
	_rocks.append(b)


## Two ledges, 20 m over the ground, `gap` m between them.
func _ledges(gap: float, up := 0.0) -> void:
	await _tree().process_frame
	_block(Vector3(500, 10, 0), Vector3(4, 20, 16))
	_block(Vector3(500, 10 + up, -(8 + gap + 5)), Vector3(4, 20, 10))
	_b = preload("res://game/actors/player.tscn").instantiate()
	_b.pace = KvPace.new()
	_b.ways = KvWays.new()
	_tree().root.add_child(_b)
	_b.global_position = Vector3(500, 20.02, 5)
	for i in 3:
		await _tree().physics_frame


func _away() -> void:
	_b.free()
	for r in _rocks:
		r.free()
	_rocks.clear()


func test_a_wide_gap_ends_in_the_hands() -> void:
	for gap: float in [2.9, 3.2]:
		await _ledges(gap)
		var hung := false
		for i in 200:
			_step(Vector3.FORWARD, 1.0, false, true)
			hung = hung or _b.is_climbing() and _b._ladder[3] == "edge"
			if hung and _b.global_position.y > 20.0 and not _b.is_climbing() and not _b.is_mantling():
				break
		assert_true(hung, "%.1f m: hangs" % gap)
		assert_true(_b.global_position.y > 19.9 and _b.global_position.z < -8.0 - gap, "%.1f m: pulls themselves up, is at %s" % [gap, _b.global_position])
		assert_true(_b.pace.breath < 0.75, "and it cost something")
		_away()


func test_too_wide_is_too_wide() -> void:
	await _ledges(4.2)
	for i in 200:
		_step(Vector3.FORWARD, 1.0, false, true)
	assert_true(_b.global_position.y > 19.9 and _b.global_position.z > -8.3, "stops at the edge, is at %s" % _b.global_position)
	_away()


func test_nobody_hangs_for_ever() -> void:
	await _ledges(3.0)
	for i in 170:
		_step(Vector3.FORWARD, 1.0, false, true)
		if _b.is_climbing():
			break
	assert_true(_b.is_climbing())
	var s := 0.0
	while _b.is_climbing() and s < 9.0:
		_step(Vector3.FORWARD, 0.0)
		s += 1.0 / 30.0
	assert_true(s > 2.0 and s < KvWays.HANG_S + 0.2, "lets go after %.1f s" % s)
	for i in 60:
		_step(Vector3.FORWARD, 0.0)
	assert_true(_b.global_position.y < 12.0, "and is too tired to get another edge")
	_away()


func test_pushed_over_the_edge_a_hand_gets_it() -> void:
	await _ledges(6.0)
	for tired: bool in [false, true]:
		_b.stop_climbing()
		_b.global_position = Vector3(500, 20.02, -7.95)
		_b.velocity = Vector3(0, 0.5, -3.0)
		_b.pace.breath = 0.2 if tired else 0.9
		_b.ways = KvWays.new()
		var hung := false
		for i in 45:
			var c := InputCommand.new()
			_tick += 1
			c.tick = _tick
			_b.rotation.y = 0.0
			if i < 4:
				_b.velocity = Vector3(0, _b.velocity.y, -3.0)
				_b.global_position.z = minf(_b.global_position.z, -8.3)
			_b.apply_command(c, 1.0 / 30.0)
			hung = hung or _b.is_climbing()
		assert_eq(hung, not tired, "breath %s" % ("gone" if tired else "there"))
	_away()


func test_pins_take_breath_and_give_it_back() -> void:
	await _ledges(6.0)
	_block(Vector3(500, 30, 6), Vector3(4, 20, 2))
	_b.ways.ladders.append([Vector3(500, 20, 5), Vector3(500, 40, 5), Vector3(0, 0, -1), "pins"])
	_b.global_position = Vector3(500, 20.02, 4.3)
	for i in 3:
		await _tree().physics_frame
	var s := 0.0
	var low := 1.0
	while _b.global_position.y < 39.9 and s < 70.0:
		_step(Vector3.BACK, 0.0 if low < 0.1 and _b.pace.breath < 0.6 else 1.0)
		if _b.pace.breath > 0.6:
			low = 1.0
		low = minf(low, _b.pace.breath)
		s += 1.0 / 30.0
	assert_true(s > 22.0 and s < 60.0, "20 m of pins: %.0f s" % s)
	assert_true(_b.global_position.y > 39.9)
	_away()


## The owner, 26 December: "if I climb on any house, I cannot jump to the ground again". From every house, by the button alone.
func test_from_every_roof_down_to_the_ground() -> void:
	await _start()
	_lane.free()
	_lane = KvLane.new()
	_lane.lamps = false
	_lane.quarter = true
	_tree().root.add_child(_lane)
	_b.ways = KvWays.of(_lane.plan)
	for i in 3:
		await _tree().physics_frame
	var space := _b.get_world_3d().direct_space_state
	var deeps := []
	_b.came_down.connect(func(deep: float) -> void: deeps.append(deep))
	var tried := 0
	var from_high := 0
	for h: Dictionary in _lane.plan.data.plots + KvQuarterPlan.data().plots:
		var side := -1.0 if h.get("side", "") == "N" else 1.0
		var box := Rect2(h.x0, minf(side * KvLanePlan.HALF, side * (KvLanePlan.HALF + float(h.depth))), h.x1 - h.x0, h.depth) if h.has("depth") else Rect2(h.x0, h.z0, h.x1 - h.x0, h.z1 - h.z0)
		var c := box.get_center()
		var down := false
		for way: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
			var reach := (box.size.x if absf(way.x) > 0.5 else box.size.y) * 0.5 - 0.5
			var p := Vector3(c.x, 0, c.y) + way * reach
			var top := _b._ray(space, Vector3(p.x, 40, p.z), Vector3(0, -40, 0))
			if top.is_empty() or (top.position as Vector3).y < KvQuarterPlan.height(_lane.plan, p.x) + 2.0:
				continue
			_b.stop_climbing()
			_b.global_position = (top.position as Vector3) + Vector3(0, 0.05, 0)
			_b.velocity = Vector3.ZERO
			for i in 6:
				_step(way, 0.0)
			var was := _b.global_position.y
			for go in 5:                             # a low roof beside it is a way too
				_step(way, 0.0, true)
				for i in 100:
					_step(way, 0.0)
				for i in 30:
					_step(way, 0.6)
				if _b.global_position.y < KvQuarterPlan.height(_lane.plan, _b.global_position.x) + 1.0:
					break
			if _b.global_position.y < KvQuarterPlan.height(_lane.plan, _b.global_position.x) + 1.0:
				down = true
				from_high = maxi(from_high, int(was))
				break
		tried += 1
		assert_true(down, "nobody comes down from %s" % h.id)
	assert_true(tried >= 30, "%d houses" % tried)
	assert_true(deeps.size() >= 20 and deeps.max() > 8.0, "high ones too: %s" % [deeps])
	_stop()


func test_a_leap_costs_by_its_height() -> void:
	assert_eq(KvWays.hurts(3.0), 0.0, "one storey is free")
	assert_between(KvWays.hurts(6.5), 15.0, 35.0, "two storeys")
	assert_between(KvWays.hurts(12.7), 50.0, 80.0, "the highest roof of the port")
	assert_true(KvWays.hurts(30.0) < 100.0, "nobody whole dies of it")
