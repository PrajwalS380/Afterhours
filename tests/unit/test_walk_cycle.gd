extends "res://tests/test_case.gd"
## The knee through a step (D-1267): it gives a little as the heel lands, stays nearly straight while it carries the
## body, bends most early in the swing and straightens to reach for the next heel strike.


func test_the_knee_bends_in_the_swing_not_under_the_weight() -> void:
	var h := StandInHuman.new()
	var move := 0.5
	assert_true(h.knee_bend(0.25, true, move) > -0.1, "the leg reaches out nearly straight for the heel strike")
	assert_true(h.knee_bend(0.4, true, move) < -0.1, "the knee gives as the weight comes on")
	var p := 0.3
	while p < 0.68:
		assert_true(h.knee_bend(p, true, move) > -0.3, "carrying the body, the knee stays nearly straight (%.2f)" % p)
		p += 0.02
	assert_true(h.knee_bend(0.95, true, move) < -0.8, "most bent early in the swing")
	assert_true(h.knee_bend(0.95, true, 1.0) < h.knee_bend(0.95, true, 0.2), "more the faster the step")
	for q: float in [0.1, 0.3, 0.6, 0.9]:
		assert_true(absf(h.knee_bend(q, false, move) - h.knee_bend(fposmod(q + 0.5, 1.0), true, move)) < 0.001,
			"the right leg is the left half a step later")
	h.free()
