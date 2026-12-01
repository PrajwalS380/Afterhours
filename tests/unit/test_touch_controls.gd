extends "res://tests/test_case.gd"
## On-screen controls (CBT-010): joystick, sprint lock, look and buttons with several fingers.


func _touch(tc: TouchControls, finger: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = finger
	e.position = pos
	e.pressed = pressed
	tc._input(e)


func _drag(tc: TouchControls, finger: int, pos: Vector2, relative: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = finger
	e.position = pos
	e.relative = relative
	tc._input(e)


func _make() -> TouchControls:
	var tc := TouchControls.new()
	add_child(tc)
	return tc


func test_joystick_moves_and_releases() -> void:
	var tc := _make()
	var screen := tc.get_viewport_rect().size
	var start := Vector2(screen.x * 0.2, screen.y * 0.7)
	_touch(tc, 0, start, true)
	_drag(tc, 0, start + Vector2(0, -screen.y * 0.06), Vector2.ZERO)
	assert_true(tc.move.y > 0.3, "dragging up = forward (%s)" % tc.move)
	assert_false(tc.sprint_locked)
	_touch(tc, 0, start, false)
	assert_eq(tc.move, Vector2.ZERO)
	tc.free()


func test_far_forward_pull_locks_sprint() -> void:
	var tc := _make()
	var screen := tc.get_viewport_rect().size
	var start := Vector2(screen.x * 0.2, screen.y * 0.8)
	_touch(tc, 0, start, true)
	_drag(tc, 0, start + Vector2(0, -screen.y * 0.2), Vector2.ZERO)
	assert_true(tc.sprint_locked)
	assert_near(tc.move.length(), 1.0, 0.001)
	tc.free()


func test_look_and_buttons_with_two_fingers() -> void:
	var tc := _make()
	var screen := tc.get_viewport_rect().size
	var jump_pos: Vector2 = tc.layout["jump"][0] * screen
	_touch(tc, 0, Vector2(screen.x * 0.6, screen.y * 0.5), true)     # look finger
	_drag(tc, 0, Vector2(screen.x * 0.62, screen.y * 0.5), Vector2(25, -5))
	_touch(tc, 1, jump_pos, true)                                     # jump with another finger
	assert_true(tc.is_held("jump"))
	assert_eq(tc.consume_look(), Vector2(25, -5))
	assert_eq(tc.consume_look(), Vector2.ZERO, "look delta is consumed once")
	_touch(tc, 1, jump_pos, false)
	assert_false(tc.is_held("jump"))
	tc.free()


func test_view_button_emits_signal() -> void:
	var tc := _make()
	var pressed := [false]
	tc.view_pressed.connect(func() -> void: pressed[0] = true)
	_touch(tc, 3, tc.layout["view"][0] * tc.get_viewport_rect().size, true)
	assert_true(pressed[0])
	tc.free()
