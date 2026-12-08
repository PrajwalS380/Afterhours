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


func test_each_scope_has_its_own_sensitivity() -> void:
	assert_eq(LocalInput.gyro_key(false, "4x"), "gyro_sensitivity", "hip fire ignores the scope")
	assert_eq(LocalInput.gyro_key(true, ""), "gyro_ads_sensitivity", "iron sights use the ADS value")
	for s in ["reddot", "2x", "4x"]:
		assert_true(Settings.get_value("controls", LocalInput.gyro_key(true, s)) != null, "gyro value for " + s)
		assert_true(Settings.get_value("controls", LocalInput.look_key(true, s)) != null, "touch value for " + s)
	assert_true(float(Settings.get_value("controls", "gyro_4x")) < float(Settings.get_value("controls", "gyro_reddot")),
		"higher zoom starts slower")
	var w := WeaponState.new(load("res://game/data/weapons/kestrel_ar.tres"))
	var fake := _FakeBody.new()
	fake.w = w
	assert_eq(LocalInput.scope_of(fake), "")
	w.attach("optic_4x")
	assert_eq(LocalInput.scope_of(fake), "4x")
	fake.w = WeaponState.new(load("res://game/data/weapons/longshot.tres"))
	assert_eq(LocalInput.scope_of(fake), "2x", "built-in scope counts as 2×")
	fake.free()


func test_gyro_inverts_each_axis() -> void:
	var l := LocalInput.gyro_to_look(Vector3(1.0, 1.0, 0.0), 0.1, 1.0, false, true)
	assert_near(l.x, -0.1, 0.0001, "left/right inverted")
	assert_near(l.y, 0.1, 0.0001, "up/down untouched")


class _FakeBody extends Node:
	var w: WeaponState
	func current_weapon() -> WeaponState:
		return w
