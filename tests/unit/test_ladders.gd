extends "res://tests/test_case.gd"
## Ladders (CBT-001 AC1): walk into one to grab it, climb up and step onto the roof, climb down, jump off; no
## shooting while climbing; prone or facing away doesn't grab; online replay gives the same result (AC3).

const PlayerScene := preload("res://game/actors/player.tscn")
const Tuning := preload("res://game/sim/movement_tuning.gd")
const DT := 1.0 / 30.0
const J := InputCommand.Flag.JUMP

var _world: Node3D


## A 4 m block (z −4…−2) with a ladder on its front face; the body stands 2 m in front, facing it (yaw 0 = −Z).
func _make_world() -> PlayerBody:
	if _world:
		_world.free()
	_world = Node3D.new()
	add_child(_world)
	_add_box(Vector3(0, -0.5, 0), Vector3(200, 1, 200))
	_add_box(Vector3(0, 2, -3), Vector3(6, 4, 2))
	var l := Ladder.new()
	l.height = 4.0
	_world.add_child(l)
	l.position = Vector3(0, 0, -2)   # +Z already points away from the block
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


func _cmd(move: Vector2, buttons: int = 0, yaw := 0.0) -> InputCommand:
	var c := InputCommand.new()
	c.move = move
	c.buttons = buttons
	c.yaw = yaw
	return c


func _run(body: PlayerBody, cmd: InputCommand, ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame
		body.apply_command(cmd, DT)


func _grab(body: PlayerBody) -> void:
	await _run(body, _cmd(Vector2.ZERO), 5)
	for i in 40:
		await _run(body, _cmd(Vector2(0, 1)), 1)
		if body.is_climbing():
			return


func test_walk_in_climb_up_and_step_onto_the_roof() -> void:
	var body := _make_world()
	await _grab(body)
	assert_true(body.is_climbing(), "walking into the ladder grabs it")
	assert_near(body.global_position.z, -2.0 + Tuning.RADIUS + Tuning.LADDER_GAP, 0.01, "held at the ladder")
	await _run(body, _cmd(Vector2(0, 1)), 15)
	assert_true(body.global_position.y > 0.8, "forward climbs up (%.2f)" % body.global_position.y)
	assert_near(body.velocity.y, 0.0, 0.001, "no gravity on a ladder")
	for i in 120:   # keep climbing until off the ladder and done stepping onto the roof
		await _run(body, _cmd(Vector2(0, 1)), 1)
		if not body.is_climbing() and not body.is_mantling():
			break
	await _run(body, _cmd(Vector2.ZERO), 10)
	assert_false(body.is_climbing())
	assert_near(body.global_position.y, 4.0, 0.1, "standing on the roof")
	assert_true(body.global_position.z < -2.2, "stepped onto it, not hanging at the edge")
	_world.free()


func test_climb_down_lets_go_at_the_bottom() -> void:
	var body := _make_world()
	await _grab(body)
	await _run(body, _cmd(Vector2(0, 1)), 30)
	var high := body.global_position.y
	await _run(body, _cmd(Vector2(0, -1)), 15)
	assert_true(body.global_position.y < high - 0.8, "back goes down")
	await _run(body, _cmd(Vector2(0, -1)), 60)
	assert_false(body.is_climbing(), "off the ladder on the ground")
	assert_near(body.global_position.y, 0.0, 0.05)
	_world.free()


func test_jump_pushes_off_and_no_shooting_while_climbing() -> void:
	var body := _make_world()
	body.give_weapon(preload("res://game/data/weapons/vesper9.tres"))
	await _grab(body)
	await _run(body, _cmd(Vector2(0, 1)), 30)
	var shots: int = body.current_weapon().shots_fired
	await _run(body, _cmd(Vector2.ZERO, InputCommand.Flag.FIRE), 10)
	assert_eq(body.current_weapon().shots_fired, shots, "hands on the ladder: no shots")
	await _run(body, _cmd(Vector2.ZERO, J), 1)
	assert_false(body.is_climbing(), "jump lets go")
	await _run(body, _cmd(Vector2.ZERO), 40)
	assert_near(body.global_position.y, 0.0, 0.05, "falls back to the ground")
	assert_true(body.global_position.z > -1.4, "pushed away from the ladder")
	_world.free()


func test_no_grab_when_prone_facing_away_or_sideways() -> void:
	var body := _make_world()
	await _run(body, _cmd(Vector2.ZERO), 5)
	await _run(body, _cmd(Vector2(0, -1), 0, PI), 50)   # backing into it, facing away
	assert_false(body.is_climbing(), "facing away doesn't grab")
	body.global_position = Vector3(2.5, 0, -1.2)          # beside the ladder, against the wall
	await _run(body, _cmd(Vector2(0, 1)), 20)
	assert_false(body.is_climbing(), "beside it doesn't grab")
	body.global_position = Vector3(0, 0, -1.0)
	await _run(body, _cmd(Vector2.ZERO), 3)
	var prone := InputCommand.new()
	prone.action = InputCommand.Action.PRONE
	await _run(body, prone, 1)
	await _run(body, _cmd(Vector2(0, 1)), 20)
	assert_false(body.is_climbing(), "prone doesn't grab")
	_world.free()


func test_replay_from_saved_move_state_matches() -> void:
	var body := _make_world()
	await _grab(body)
	await _run(body, _cmd(Vector2(0, 1)), 10)
	var state := body.get_move_state()
	var pos := body.global_position
	await _run(body, _cmd(Vector2(0, 1)), 20)
	var first := body.global_position
	body.set_move_state([0, 0.0, Vector3.ZERO, PackedVector3Array(), 0.0, Vector3.ZERO, 0, false, []])
	body.set_move_state(state)                            # like a server correction, then re-simulate
	body.global_position = pos
	body.velocity = Vector3.ZERO
	assert_true(body.is_climbing(), "climbing is part of the saved move state")
	await _run(body, _cmd(Vector2(0, 1)), 20)
	assert_near(body.global_position.distance_to(first), 0.0, 0.0001, "same inputs, same result")
	_world.free()
