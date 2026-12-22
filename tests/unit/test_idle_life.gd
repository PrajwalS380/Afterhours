extends "res://tests/test_case.gd"
## Standing still is never frozen (D-1263): breathing and weight shifts, each person on their own timing.


func test_standing_people_breathe_and_shift_their_weight() -> void:
	var a := StandInHuman.new()
	var b := StandInHuman.new()
	add_child(a)
	add_child(b)
	await get_tree().process_frame
	var ta := {"torso_x": 0.0, "knee_l": 0.0, "knee_r": 0.0, "hip_l": 0.0, "hip_r": 0.0, "hips_y": 0.95, "hips_roll": 0.0,
		"torso_roll": 0.0, "shoulder_l": 0.0, "shoulder_r": 0.0, "elbow_l": 0.2, "elbow_r": 0.2, "arm_out_l": 0.0, "arm_out_r": 0.0}
	var seen_l := false
	var seen_r := false
	var torso := []
	for i in 40:
		a._idle = i * 0.5
		a._moves.update(0.5, 0.0, 0, false, "", 0.0)   # breathing runs on its own clock (L-517)
		var t := ta.duplicate()
		a._idle_life(t, false)
		torso.append(t.torso_x)
		seen_l = seen_l or float(t.knee_l) < -0.15
		seen_r = seen_r or float(t.knee_r) < -0.15
		assert_true(float(t.knee_l) + float(t.knee_r) > -0.18, "only one knee bends at a time")
	assert_true(seen_l and seen_r, "the weight goes from one leg to the other")
	assert_true(torso.max() - torso.min() > 0.02, "the chest rises and falls")
	var t1 := ta.duplicate()
	var t2 := ta.duplicate()
	a._idle = 3.0
	b._idle = 3.0
	a._idle_life(t1, false)
	b._idle_life(t2, false)
	assert_true(not is_equal_approx(float(t1.torso_x), float(t2.torso_x)) or not is_equal_approx(float(t1.knee_l), float(t2.knee_l)),
		"two people aren't in step")
	var armed := ta.duplicate()
	a._idle_life(armed, true)
	assert_eq(float(armed.torso_x), 0.0, "holding a gun the upper body stays steady")
	assert_eq(float(armed.hips_roll), 0.0)
	a.queue_free()
	b.queue_free()
