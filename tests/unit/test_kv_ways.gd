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
