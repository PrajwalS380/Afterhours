extends "res://tests/test_case.gd"
## Gyro aim maths (CBT-011) and fire-while-aiming touch behaviour (CBT-010).


func test_gyro_turns_view_with_phone() -> void:
	var look := LocalInput.gyro_to_look(Vector3(0.0, 1.0, 0.0), 0.1, 1.0, false)
	assert_near(look.x, 0.1, 0.0001, "turning phone left (positive Y) turns view left")
	assert_near(look.y, 0.0, 0.0001)
	var tilt := LocalInput.gyro_to_look(Vector3(2.0, 0.0, 0.0), 0.1, 0.5, false)
	assert_near(tilt.y, 0.1, 0.0001, "tilt top towards you looks up, scaled by sensitivity")
	var inverted := LocalInput.gyro_to_look(Vector3(2.0, 0.0, 0.0), 0.1, 0.5, true)
	assert_near(inverted.y, -0.1, 0.0001)


func test_dragging_on_fire_button_also_aims() -> void:
	var tc := TouchControls.new()
	add_child(tc)
	var pos: Vector2 = tc.layout["fire"][0] * tc.get_viewport_rect().size
	var t := InputEventScreenTouch.new()
	t.index = 2
	t.position = pos
	t.pressed = true
	tc._input(t)
	assert_true(tc.is_held("fire"))
	var d := InputEventScreenDrag.new()
	d.index = 2
	d.position = pos + Vector2(10, 0)
	d.relative = Vector2(10, -4)
	tc._input(d)
	assert_eq(tc.consume_look(), Vector2(10, -4))
	tc.free()


func test_disabled_controls_ignore_touches() -> void:
	var tc := TouchControls.new()
	add_child(tc)
	tc.enabled = false
	var t := InputEventScreenTouch.new()
	t.position = tc.layout["fire"][0] * tc.get_viewport_rect().size
	t.pressed = true
	tc._input(t)
	assert_false(tc.is_held("fire"))
	tc.free()
