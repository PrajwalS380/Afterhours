extends "res://tests/test_case.gd"


func test_bytes_round_trip() -> void:
	var cmd := InputCommand.new()
	cmd.tick = 123456
	cmd.move = Vector2(0.5, -1.0)
	cmd.yaw = 1.25
	cmd.pitch = -0.4
	cmd.buttons = InputCommand.Flag.JUMP | InputCommand.Flag.SPRINT
	cmd.action = InputCommand.Action.USE_MEDKIT
	cmd.quantize()
	var bytes := cmd.to_bytes()
	assert_eq(bytes.size(), 16, "command must stay tiny (sent 30×/s)")
	var back := InputCommand.from_bytes(bytes)
	assert_eq(back.tick, 123456)
	assert_eq(back.move, cmd.move, "quantized move survives the trip exactly")
	assert_near(back.yaw, 1.25, 0.0001)
	assert_near(back.pitch, -0.4, 0.0001)
	assert_true(back.is_held(InputCommand.Flag.JUMP))
	assert_true(back.is_held(InputCommand.Flag.SPRINT))
	assert_false(back.is_held(InputCommand.Flag.CROUCH))
	assert_eq(back.action, InputCommand.Action.USE_MEDKIT)


func test_move_is_clamped() -> void:
	var cmd := InputCommand.new()
	cmd.move = Vector2(3.0, -7.0)
	cmd.quantize()
	assert_eq(cmd.move, Vector2(1.0, -1.0))
