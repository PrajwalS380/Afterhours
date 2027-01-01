extends "res://tests/test_case.gd"
## Leaps as recorded (chapter 72, M-5).


func test_the_leap_goes_on_without_a_jump() -> void:
	for speed: float in [0.0, 2.0, 5.0]:
		for left: bool in [false, true]:
			var was := {}
			for i in 80:
				var l := KvLeap.at(i / 40.0, -1.0, speed, left) if i <= 40 else KvLeap.at(1.0, (i - 40) / 40.0 * KvLeap.after_s, speed, left)
				if was:
					for n: String in ["armL", "armR", "foreL", "foreR", "footL", "footR"]:
						assert_true((l[n] as Vector3).distance_to(was[n]) < 0.22, "%s at %d, %.0f m/s: %.2f" % [n, i, speed, (l[n] as Vector3).distance_to(was[n])])
				was = l


func test_one_leg_pushes_and_the_other_goes_ahead() -> void:
	var r := KvLeap.at(0.05, -1.0, 5.0, false)
	assert_true(r.footR.z < r.footL.z and r.footR.y < r.footL.y, "the right one pushes")
	var l := KvLeap.at(0.05, -1.0, 5.0, true)
	assert_near(l.footL.z, r.footR.z, 0.001, "the same the other way round")
	assert_near(l.footL.x, -r.footR.x, 0.001, "on its own side")
	var top := KvLeap.at(0.5, -1.0, 5.0, false)
	assert_true(minf(top.footL.y, top.footR.y) > -0.8, "knees up over what is leapt over")
	var up := KvLeap.at(0.5, -1.0, 0.0, false)
	assert_near(up.footL.y, up.footR.y, 0.001, "from standing both feet leave together")
