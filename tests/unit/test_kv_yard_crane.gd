extends "res://tests/test_case.gd"
## The crane over the box yard (S-16).


func _crane(level := 10) -> KvYardCrane:
	var r := KvSurvive.new()
	r.begin(level, 3, KvShelters.houses(KvGround.at_level(level)))
	var c := KvYardCrane.new()
	c.setup(KvLanePlan.make(true), r, 3)
	add_child(c)                             # so that all its parts go with it
	c.set_physics_process(false)
	return c


func test_only_in_a_gale_on_the_quarter() -> void:
	for n in range(1, 10):
		assert_false(KvYardCrane.tonight(n), "level %d" % n)
	assert_true(KvYardCrane.tonight(10), "level 10")
	assert_false(KvYardCrane.tonight(12), "no wind")


func test_one_a_minute_on_free_stacks_and_none_when_time_stops() -> void:
	var c := _crane()
	assert_true(c.sites.size() >= 6, "%d" % c.sites.size())
	var seen := {}
	for i in c.sites.size():
		var s := c.sites[i]
		assert_false(seen.has(s.at), "twice on the same")
		seen[s.at] = true
		assert_true(s.t < c.rules.long * KvSurvive.STILL, "before 3:17")
		if i:
			assert_true(absf(s.t - c.sites[i - 1].t - KvYardCrane.EVERY_S) < 0.01, "a minute")
	var again := KvYardCrane.drops(c.plan, c.rules.long, 3)
	assert_true(again == c.sites, "the server's crane does the same")
	c.free()


func test_it_never_jumps_and_ends_on_the_stack() -> void:
	var c := _crane()
	var was := {}
	var t: float = c.sites[0].t - 40.0
	while t < c.sites[1].t:
		var p := c.pose(t)
		if was and p.on == was.on:
			var v: float = (p.at as Vector3).distance_to(was.at) / 0.05
			assert_true(v < 16.0, "%.1f m/s at %.1f" % [v, t])
		was = p
		t += 0.05
	var last := c.pose(c.sites[0].t - 0.001)
	assert_true(absf(last.at.y - c.sites[0].y) < 0.05, "it ends where it lies")
	assert_true(last.loose, "falling")
	assert_false(c.pose(c.sites[0].t - 4.0).loose, "it hangs over its place first")
	c.free()
