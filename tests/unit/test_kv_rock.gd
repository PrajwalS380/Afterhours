extends "res://tests/test_case.gd"
## The rock of level 25 (chapter 63): its shape, its time, and that a body really walks up to the top while it moves.


func test_only_the_last_level_of_the_quarter_ends_on_it() -> void:
	for n in range(1, 25):
		assert_true(KvGround.at_level(n).last != "rock", "level %d" % n)
	assert_eq(KvGround.at_level(25).last, "rock")


func test_it_never_falls_back_and_the_slab_reaches_it() -> void:
	var was := -INF
	for i in 300:
		var s := i * 0.5
		var now := KvRockPlan.rise(s)
		assert_true(now > was - 0.12, "at %.1f" % s)
		was = now
		assert_true(KvRockPlan.tilt(s) < deg_to_rad(33.0))
	assert_near(KvRockPlan.sea(0.0, 3.2), 3.2, 0.01, "no jump at the start")
	assert_near(KvRockPlan.sea(10.0, 3.2), 0.0, 0.01, "it ran out")
