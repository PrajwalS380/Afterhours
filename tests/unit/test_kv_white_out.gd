extends "res://tests/test_case.gd"
## Level 20: snow so thick that one sees 6 m, and ropes along the streets (S-16).


func _snow() -> KvWhiteOut:
	var r := KvSurvive.new()
	r.begin(20, 5, KvShelters.houses(KvGround.at_level(20)))
	var w := KvWhiteOut.new()
	w.setup(KvLanePlan.make(true), r, 5)
	add_child(w)
	return w


func test_it_comes_and_goes_and_never_at_317() -> void:
	var w := _snow()
	var r := w.rules
	assert_true(w.all.size() >= 5, "%d times" % w.all.size())
	var still := r.long * KvSurvive.STILL
	for q in w.all:
		assert_true(q.t + q.long <= still or q.t >= still + KvSurvive.STILL_S, "not while time stands")
	var first := w.all[0]
	r.t = first.t - 1.0
	assert_eq(w.now(), 0.0)
	assert_eq(w.sees(50.0), 50.0)
	r.t = first.t + first.long * 0.5
	assert_true(w.now() > 0.98)
	assert_true(absf(w.sees(50.0) - 6.0) < 0.2, "%.1f m" % w.sees(50.0))
	assert_true(w.sees(4.0) <= 4.0, "never better than the weather")
	assert_true(KvWhiteOut.times(r.long, 5) == w.all, "the server's snow is the same")
	w.free()


func test_ropes_run_through_free_streets_only() -> void:
	var w := _snow()
	assert_true(w.spans.size() >= 8, "%d ropes" % w.spans.size())
	var m := 0.0
	for line in w.spans:
		for i in line.size() - 1:
			m += line[i].distance_to(line[i + 1])
			var a := line[i] + Vector3(0, 0.95, 0)
			var b := line[i + 1] + Vector3(0, 0.95, 0)
			for k in 9:
				var p := a.lerp(b, k / 8.0)
				assert_true(KvQuarterPlan.inside(p.x, p.z).is_empty(), "a rope through a house at %s" % p)
	assert_true(m > 400.0, "%.0f m of rope" % m)
	var at := w.spans[0][0]
	assert_true(w.hold(at + Vector3(0.3, 0.9, 0.3)).is_finite())
	assert_false(w.hold(at + Vector3(0, 40, 0)).is_finite())
	w.free()
