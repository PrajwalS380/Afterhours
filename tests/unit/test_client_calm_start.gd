extends "res://tests/test_case.gd"
## The phone's first command waits until loading is over (build 418: a freeze after it pulled the body a metre away).


func test_waits_out_a_freeze() -> void:
	var c := ClientMatch.new()
	var ms := 1000
	for f in 3:
		ms += 33
		assert_false(c._calm_now(f, ms), "not yet at picture %d" % f)
	ms += 900                                  # it freezes, then catches up with eight ticks in one picture
	for k in 8:
		assert_false(c._calm_now(3, ms), "still busy")
	var n := 0
	for f in range(4, 20):
		ms += 33
		n += 1
		if c._calm_now(f, ms):
			break
	assert_eq(n, ClientMatch.CALM_FRAMES, "five quick pictures after the freeze")
	c.free()


func test_a_slow_phone_starts_anyway() -> void:
	var c := ClientMatch.new()
	var n := 0
	while not c._calm_now(n, n * 300) and n < 500:
		n += 1
	assert_eq(n + 1, ClientMatch.CALM_LONGEST)
	c.free()
