extends "res://tests/test_case.gd"
## The feet roll heel to toe (D-1264): ankle bones under the shins carry the shoes.


func test_a_step_lands_on_the_heel_rolls_flat_and_pushes_off_the_toes() -> void:
	var h := StandInHuman.new()
	# Left leg: forward at phase 0.25 (heel strike), stance while it moves back, behind at 0.75 (toe-off).
	assert_true(h.foot_pitch(0.26, true) > 0.15, "lands on the heel, toes up")
	assert_true(absf(h.foot_pitch(0.5, true)) < 0.05, "flat while the body passes over it")
	assert_true(h.foot_pitch(0.74, true) < -0.3, "pushes off with the heel up")
	assert_true(h.foot_pitch(0.0, true) > -0.2, "toes lifted clear in the swing")
	assert_true(absf(h.foot_pitch(0.26, true) - h.foot_pitch(0.76, false)) < 0.001, "the right foot does the same half a step later")
	h.free()


func test_feet_stay_flat_whatever_the_knees_do() -> void:
	var h := StandInHuman.new()
	h.pose = StandInHuman.Pose.CROUCH
	var t := {"hips_x": 0.0, "hip_l": 1.05, "hip_r": 1.05, "knee_l": -1.75, "knee_r": -1.75}
	h._feet(t)
	assert_true(absf(float(t.hip_l) + float(t.knee_l) + float(t.ankle_l)) < 0.001, "crouched: the sole stays on the ground")
	h.pose = StandInHuman.Pose.PRONE
	h._feet(t)
	assert_true(float(t.hip_l) + float(t.knee_l) + float(t.ankle_l) < -0.5, "lying face down: toes point back")
	h.free()


func test_the_shoes_ride_on_the_ankles() -> void:
	for r: Array in BodyLoft.shoe(-1.0) + BodyLoft.sole(1.0):
		var bones: Dictionary = r[4]
		assert_true(bones.has("ankle_l") or bones.has("ankle_r"), "shoe and sole follow the ankle")
	assert_true(StandInHuman.BONES[StandInHuman.BONES.size() - 1][0] == "gun", "the gun bone stays last")
