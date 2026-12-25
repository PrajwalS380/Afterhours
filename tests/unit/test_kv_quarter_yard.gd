extends "res://tests/test_case.gd"
## K-38: every steel box of the yard can be climbed, and one gets down again.

var _lane: KvLane
var _b: PlayerBody
var _tick := 0


func _step(way: Vector3, stick := 1.0, jump := false) -> void:
	var c := InputCommand.new()
	_tick += 1
	c.tick = _tick
	c.yaw = atan2(-way.x, -way.z)
	c.move = Vector2(0, stick)
	if jump:
		c.buttons |= InputCommand.Flag.JUMP
	_b.apply_command(c, 1.0 / 30.0)


func test_every_stack_can_be_climbed_up_and_down() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	_lane = KvLane.new()
	_lane.quarter = true
	_lane.lamps = false
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)
	_b = preload("res://game/actors/player.tscn").instantiate()
	_b.pace = KvPace.new()
	_b.ways = KvWays.of(_lane.plan)
	(Engine.get_main_loop() as SceneTree).root.add_child(_b)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var stacks := {}
	for b: Array in KvQuarterPlan.data().boxes:
		stacks[Vector2(b[0], b[1])] = maxi(stacks.get(Vector2(b[0], b[1]), 0), int(b[2]) + 1)
	assert_eq(_lane.plan.climbs.size(), stacks.size(), "a ladder at every stack")
	for l: Array in _lane.plan.climbs:
		var foot: Vector3 = l[0]
		var out: Vector3 = l[2]
		var top: float = l[1].y
		_b.stop_climbing()
		_b.velocity = Vector3.ZERO
		_b.global_position = foot + out * 1.5 + Vector3(0, 0.1, 0)
		var up := false
		for i in 400:
			_step(-out, 0.6)
			if _b.global_position.y > top - 0.1 and not _b.is_mantling() and not _b.is_climbing():
				up = true
				break
		assert_true(up, "up the ladder at %s: stands at %s, top %.2f" % [foot, _b.global_position, top])
		for i in 20:
			_step(-out, 0.6)
		assert_near(_b.global_position.y, top, 0.12, "stands on the steel at %s" % foot)
		for i in 90:                                              # back to the edge
			if ((_b.global_position - foot) * out.abs()).length() < 0.6:
				break
			_step(out, 0.5)
		_step(out, 0.0, true)
		var down := false
		for i in 400:
			_step(-out if _b.is_climbing() else out, -1.0 if _b.is_climbing() else 0.0)
			if _b.global_position.y < foot.y + 0.25 and not _b.is_climbing() and not _b.is_mantling():
				down = true
				break
		assert_true(down, "down again at %s: %s" % [foot, _b.global_position])
	_b.free()
	_lane.free()
