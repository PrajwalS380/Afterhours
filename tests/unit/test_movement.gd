extends "res://tests/test_case.gd"
## Movement rules (CBT-001, T-19). These steps run real physics ticks.

const PlayerScene := preload("res://game/actors/player.tscn")
const Tuning := preload("res://game/sim/movement_tuning.gd")
const DT := 1.0 / 30.0

var _world: Node3D


func _make_world() -> PlayerBody:
	if _world:
		_world.free()
	_world = Node3D.new()
	add_child(_world)
	_add_box(Vector3(0, -0.5, 0), Vector3(200, 1, 200))   # floor
	var body: PlayerBody = PlayerScene.instantiate()
	_world.add_child(body)
	return body


func _add_box(pos: Vector3, size: Vector3) -> void:
	var sb := StaticBody3D.new()
	sb.position = pos
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	sb.add_child(cs)
	_world.add_child(sb)


func _cmd(move: Vector2, buttons: int = 0) -> InputCommand:
	var c := InputCommand.new()
	c.move = move
	c.buttons = buttons
	return c


func _run(body: PlayerBody, cmd: InputCommand, ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame
		body.apply_command(cmd, DT)


func _settle(body: PlayerBody) -> void:
	await _run(body, _cmd(Vector2.ZERO), 5)


func test_walk_speed_about_right() -> void:
	var body := _make_world()
	await _settle(body)
	var start := body.global_position
	await _run(body, _cmd(Vector2(0, 1)), 30)   # one second forward
	var dist := start.distance_to(body.global_position)
	assert_between(dist, Tuning.WALK_SPEED * 0.85, Tuning.WALK_SPEED * 1.02, "1 s of walking")
	assert_true(body.global_position.z < start.z, "forward is -Z")


func test_sprint_is_faster_and_forward_only() -> void:
	var body := _make_world()
	await _settle(body)
	var start := body.global_position
	await _run(body, _cmd(Vector2(0, 1), InputCommand.Flag.SPRINT), 30)
	var sprint_dist := start.distance_to(body.global_position)
	assert_true(sprint_dist > Tuning.WALK_SPEED * 1.35, "sprint covers clearly more ground (%.2f m)" % sprint_dist)
	await _run(body, _cmd(Vector2(0, -1), InputCommand.Flag.SPRINT), 3)
	assert_false(body.is_sprinting, "no sprinting backwards")


func test_crouch_toggles_and_slows() -> void:
	var body := _make_world()
	await _settle(body)
	await _run(body, _cmd(Vector2.ZERO, InputCommand.Flag.CROUCH), 1)   # press
	await _run(body, _cmd(Vector2.ZERO), 1)                               # release
	assert_eq(body.stance, PlayerBody.Stance.CROUCH)
	assert_near(body.eye_height(), Tuning.CROUCH_EYE, 0.001)
	var start := body.global_position
	await _run(body, _cmd(Vector2(0, 1), InputCommand.Flag.SPRINT), 30)
	assert_false(body.is_sprinting, "cannot sprint while crouched")
	assert_between(start.distance_to(body.global_position), 0.0, Tuning.CROUCH_SPEED * 1.05)
	await _run(body, _cmd(Vector2.ZERO, InputCommand.Flag.CROUCH), 1)   # press again → stand
	assert_eq(body.stance, PlayerBody.Stance.STAND)


func test_jump_goes_up_and_lands() -> void:
	var body := _make_world()
	await _settle(body)
	var peak := 0.0
	await _run(body, _cmd(Vector2.ZERO, InputCommand.Flag.JUMP), 1)
	for i in 45:
		await _run(body, _cmd(Vector2.ZERO), 1)
		peak = maxf(peak, body.global_position.y)
	assert_between(peak, 0.45, 0.9, "jump height")
	assert_true(body.is_on_floor(), "landed again")
	assert_near(body.global_position.y, 0.0, 0.05)


func test_holding_jump_does_not_bunny_hop() -> void:
	var body := _make_world()
	await _settle(body)
	await _run(body, _cmd(Vector2.ZERO, InputCommand.Flag.JUMP), 50)   # held for 1.7 s
	assert_true(body.is_on_floor(), "only one jump per press")


func test_cannot_stand_under_low_roof() -> void:
	var body := _make_world()
	_add_box(Vector3(0, 1.6, 0), Vector3(4, 0.4, 4))   # roof bottom at 1.4 m
	await _settle(body)
	# Spawned under the roof standing is impossible in play; crouch first, then try to stand.
	await _run(body, _cmd(Vector2.ZERO, InputCommand.Flag.CROUCH), 1)
	await _run(body, _cmd(Vector2.ZERO), 1)
	assert_eq(body.stance, PlayerBody.Stance.CROUCH)
	await _run(body, _cmd(Vector2.ZERO, InputCommand.Flag.CROUCH), 1)
	assert_eq(body.stance, PlayerBody.Stance.CROUCH, "a 1.4 m roof leaves no room to stand")


func test_same_inputs_same_result() -> void:
	var script := [[Vector2(0, 1), 0, 20], [Vector2(1, 1), InputCommand.Flag.SPRINT, 15],
		[Vector2(-0.4, 0.6), InputCommand.Flag.JUMP, 10], [Vector2(0, -1), 0, 12]]
	var ends := []
	for run in 2:
		var body := _make_world()
		await _settle(body)
		for step in script:
			var c := _cmd(step[0], step[1])
			c.yaw = 0.3
			c.quantize()
			await _run(body, c, step[2])
		ends.append(body.global_position)
	assert_true(ends[0].distance_to(ends[1]) < 0.0001, "deterministic: %s vs %s" % [ends[0], ends[1]])
