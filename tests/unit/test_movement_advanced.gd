extends "res://tests/test_case.gd"
## Step 1.8 movement (CBT-001): prone, slide, vault and mantle. Real physics ticks, like test_movement.

const PlayerScene := preload("res://game/actors/player.tscn")
const Tuning := preload("res://game/sim/movement_tuning.gd")
const DT := 1.0 / 30.0
const J := InputCommand.Flag.JUMP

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


func _cmd(move: Vector2, buttons: int = 0, action: int = 0) -> InputCommand:
	var c := InputCommand.new()
	c.move = move
	c.buttons = buttons
	c.action = action
	return c


func _run(body: PlayerBody, cmd: InputCommand, ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame
		body.apply_command(cmd, DT)


func _settle(body: PlayerBody) -> void:
	await _run(body, _cmd(Vector2.ZERO), 5)


func _prone(body: PlayerBody) -> void:
	await _run(body, _cmd(Vector2.ZERO, 0, InputCommand.Action.PRONE), 1)
	await _run(body, _cmd(Vector2.ZERO), 1)


func test_prone_lies_flat_crawls_slowly_and_aims_steadier() -> void:
	var body := _make_world()
	await _settle(body)
	await _prone(body)
	assert_eq(body.stance, PlayerBody.Stance.PRONE)
	assert_near(body.eye_height(), Tuning.PRONE_EYE, 0.001)
	assert_true(body.stance_spread() < 1.0, "prone spread is tighter")
	var start := body.global_position
	await _run(body, _cmd(Vector2(0, 1), InputCommand.Flag.SPRINT), 30)
	assert_false(body.is_sprinting, "no sprinting while prone")
	assert_between(start.distance_to(body.global_position), Tuning.PRONE_SPEED * 0.7, Tuning.PRONE_SPEED * 1.05, "1 s crawl")
	await _prone(body)
	assert_eq(body.stance, PlayerBody.Stance.STAND, "PRONE again stands up")


func test_jump_while_prone_gets_up_to_crouch() -> void:
	var body := _make_world()
	await _settle(body)
	await _prone(body)
	await _run(body, _cmd(Vector2.ZERO, J), 1)
	assert_eq(body.stance, PlayerBody.Stance.CROUCH)


func test_cannot_stand_up_under_a_low_roof() -> void:
	var body := _make_world()
	await _settle(body)
	await _prone(body)
	_add_box(Vector3(0, 1.0, 0), Vector3(4, 0.2, 4))   # 0.9 m gap: room to lie, not to stand or crouch
	await _prone(body)
	assert_eq(body.stance, PlayerBody.Stance.PRONE, "stays prone, no room")
	await _run(body, _cmd(Vector2.ZERO, J), 1)
	assert_eq(body.stance, PlayerBody.Stance.PRONE, "no room to crouch either")


func test_slide_from_sprint_is_fast_then_crouched() -> void:
	var body := _make_world()
	await _settle(body)
	await _run(body, _cmd(Vector2(0, 1), InputCommand.Flag.SPRINT), 20)
	assert_true(body.is_sprinting)
	await _run(body, _cmd(Vector2(0, 1), InputCommand.Flag.SPRINT | InputCommand.Flag.CROUCH), 3)
	assert_true(body.is_sliding(), "CROUCH while sprinting starts a slide")
	assert_true(body.horizontal_speed() > Tuning.SPRINT_SPEED, "slide is faster than sprint (%.2f)" % body.horizontal_speed())
	assert_eq(body.stance, PlayerBody.Stance.CROUCH)
	await _run(body, _cmd(Vector2(0, 1)), int(Tuning.SLIDE_TIME * 30) + 5)
	assert_false(body.is_sliding())
	assert_eq(body.stance, PlayerBody.Stance.CROUCH, "ends crouched")
	assert_true(body.horizontal_speed() <= Tuning.CROUCH_SPEED + 0.05)


func test_crouch_while_walking_does_not_slide() -> void:
	var body := _make_world()
	await _settle(body)
	await _run(body, _cmd(Vector2(0, 1)), 20)
	await _run(body, _cmd(Vector2(0, 1), InputCommand.Flag.CROUCH), 1)
	assert_false(body.is_sliding())
	assert_eq(body.stance, PlayerBody.Stance.CROUCH)


## Walks up to an obstacle in front (-Z), then presses JUMP once and waits for the climb to finish.
func _climb(body: PlayerBody) -> bool:
	await _settle(body)
	await _run(body, _cmd(Vector2(0, 1)), 12)
	await _run(body, _cmd(Vector2(0, 1), J), 1)
	var started := body.is_mantling()
	await _run(body, _cmd(Vector2.ZERO), 30)
	return started


func test_mantle_onto_a_crate() -> void:
	var body := _make_world()
	_add_box(Vector3(0, 0.5, -2.5), Vector3(2, 1.0, 2))   # 1 m crate, near face at z = -1.5
	assert_true(await _climb(body), "JUMP at a crate starts a mantle")
	assert_false(body.is_mantling(), "climb finished")
	assert_near(body.global_position.y, 1.0, 0.1, "standing on top")
	assert_true(body.global_position.z < -1.6, "on the crate, past its edge")


func test_vault_over_a_thin_wall() -> void:
	var body := _make_world()
	_add_box(Vector3(0, 0.45, -1.6), Vector3(3, 0.9, 0.2))   # 0.9 m wall, 0.2 m thick
	assert_true(await _climb(body), "JUMP at a low wall starts a vault")
	assert_near(body.global_position.y, 0.0, 0.1, "landed on the ground")
	assert_true(body.global_position.z < -2.0, "on the far side (z %.2f)" % body.global_position.z)


func test_tall_wall_is_a_normal_jump() -> void:
	var body := _make_world()
	_add_box(Vector3(0, 1.5, -1.6), Vector3(3, 3.0, 0.4))   # 3 m wall
	assert_false(await _climb(body), "too high to climb")
	assert_near(body.global_position.y, 0.0, 0.05)


func test_low_step_is_not_a_mantle() -> void:
	var body := _make_world()
	_add_box(Vector3(0, 0.1, -2.5), Vector3(2, 0.2, 2))   # 0.2 m kerb
	assert_false(await _climb(body), "kerbs are just jumped")


func test_climb_is_deterministic() -> void:
	var ends: Array[Vector3] = []
	for i in 2:
		var body := _make_world()
		_add_box(Vector3(0, 0.6, -2.5), Vector3(2, 1.2, 2))
		await _climb(body)
		ends.append(body.global_position)
	assert_near(ends[0].distance_to(ends[1]), 0.0, 0.0001, "same commands, same result")


func test_move_state_round_trip_replays_identically() -> void:
	var body := _make_world()
	_add_box(Vector3(0, 0.5, -2.5), Vector3(2, 1.0, 2))
	await _settle(body)
	await _run(body, _cmd(Vector2(0, 1)), 12)
	await _run(body, _cmd(Vector2(0, 1), J), 1)
	var saved := body.get_move_state()
	var pos := body.global_position
	await _run(body, _cmd(Vector2.ZERO), 6)
	var after_a := body.global_position
	body.set_move_state(saved)
	body.global_position = pos
	await _run(body, _cmd(Vector2.ZERO), 6)
	assert_near(after_a.distance_to(body.global_position), 0.0, 0.0001, "mid-climb rewind + replay")
