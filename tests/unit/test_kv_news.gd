extends "res://tests/test_case.gd"
## The news of the levels 9 and 24 (S-16).


func _rules(level: int) -> KvSurvive:
	var r := KvSurvive.new()
	r.begin(level, 3, KvShelters.houses(KvGround.at_level(level)))
	return r


func test_the_bell_rings_in_threes_and_never_while_time_stands() -> void:
	var r := _rules(9)
	var t := KvPierBell.times(r.long, 3)
	assert_true(t == KvPierBell.times(r.long, 3), "the same on server and phones")
	assert_true(t.size() >= 9, "%d" % t.size())
	var still := r.long * KvSurvive.STILL
	var late := 0
	for i in t.size():
		assert_true(t[i] < still or t[i] > still + KvSurvive.STILL_S, "%.1f" % t[i])
		late += int(t[i] > still)
		if i:
			assert_true(t[i] > t[i - 1], "rising")
	assert_true(late >= 3, "it helps in the storm: %d" % late)


func test_the_bell_calls_the_stopped_away() -> void:
	var r := _rules(9)
	var plan := KvLanePlan.make(true)
	var bell := KvPierBell.new()
	bell.setup(plan, r, 3)
	add_child(bell)
	bell.set_physics_process(false)
	var mind := KvStoppedMind.new()
	mind.begin(KvStopped.who(3, 20, plan), plan)
	bell.rang.connect(func(at: Vector3) -> void: mind.noise(at, KvPierBell.FAR))
	for i in 300:                            # they get up and go up the lane
		mind.step(0.1, i * 0.1, [])
	var was := mind.all.map(func(m: KvStoppedMind.Mind) -> float: return m.at.x)
	r.t = bell.strokes[-1] - 0.05
	bell._next = -1
	bell._physics_process(0.1)
	r.t += 0.1
	bell._physics_process(0.1)
	for i in 45:
		mind.step(0.1, 30.0 + i * 0.1, [])
	var back := 0
	for i in mind.all.size():
		back += int(mind.all[i].at.x < was[i] - 0.5)
	assert_true(back >= mind.all.size() / 2, "%d of %d turned round" % [back, mind.all.size()])
	bell.free()


func test_the_ground_shakes_harder_and_the_light_comes_nearer() -> void:
	var r := _rules(24)
	var g := KvTremors.new()
	g.setup(r, 3)
	add_child(g)
	g.set_physics_process(false)
	assert_true(g.all.size() >= 5, "%d" % g.all.size())
	for i in range(1, g.all.size()):
		assert_true(g.all[i].hard > g.all[i - 1].hard)
		assert_true(g.all[i].t - g.all[i - 1].t > KvTremors.LONG_S * 2.0)
	var count := [0, 0]
	g.begins.connect(func(_h: float) -> void: count[0] += 1)
	g.jolts.connect(func(_h: float) -> void: count[1] += 1)
	var was := INF
	r.phase = "storm"
	while r.t < r.long:
		g._physics_process(0.1)
		if g.light.visible:
			assert_true(g.light.position.length() <= was + 0.01, "never back")
			was = g.light.position.length()
		r.t += 0.1
	assert_eq(count[0], g.all.size(), "each once")
	assert_between(count[1], g.all.size() * 8, g.all.size() * 24)
	assert_eq(g.now(), 0.0)
	g.free()


func test_only_on_their_level() -> void:
	for n in range(1, 30):
		assert_eq(KvPierBell.tonight(n), n == 9)
		assert_eq(KvTremors.tonight(n), n == 24)


func test_on_level_21_the_stopped_do_not_wait_for_the_storm() -> void:
	for n in [20, 21, 22]:
		var r := _rules(n)
		r.t = r.long * KvSurvive.SECOND + 60.0
		r.phase = "second"
		assert_eq(r.haunted(), n == 21, "level %d" % n)
		assert_eq(r.walk_s() > 0.0, n == 21)
		r.t = r.long * KvSurvive.STILL + KvSurvive.STILL_S + 5.0
		r.phase = "storm"
		assert_true(r.haunted())
		assert_true(r.walk_s() > 4.9)
