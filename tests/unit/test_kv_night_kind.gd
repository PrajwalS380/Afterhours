extends "res://tests/test_case.gd"
## Every level has a night of its own (D-1838).

const SKY := KvSurviveNight.SKY


func test_the_first_six_each_teach_one_thing_and_the_rest_mix() -> void:
	var seen := {}
	for n in range(1, 26):
		var k := KvNightKind.of(n)
		if n <= 6:
			assert_eq(k.size(), 1)
			seen[k[0]] = true
		else:
			assert_false(KvNightKind.of(n) == KvNightKind.of(n - 1), "never twice the same, %d" % n)
	assert_eq(seen.size(), 6)
	assert_eq(KvNightKind.sky(1, "storm", SKY), SKY.storm, "level 1 is as it was")
	assert_true(KvNightKind.has(25, "dark") and KvNightKind.has(25, "gale"))


func test_another_weather_is_not_a_harder_level() -> void:
	# without a coat, from 100 on: how long does it last in the first wave?
	var base := _lasts(1, "", 60.0)
	for n in range(1, 26):
		var s := _lasts(n, "", 60.0)
		assert_true(s > base * 0.65 and s < base * 1.9, "level %d: %.0f s, level 1: %.0f s" % [n, s, base])
		assert_true(_lasts(n, "wool", 60.0) > s * 1.25 or _lasts(n, "oilskin", 60.0) > s * 1.25, "a coat helps, level %d" % n)
		for phase: String in SKY:
			var sky := KvNightKind.sky(n, phase, SKY)
			assert_true(sky[0] >= 0.0 and sky[0] <= 1.0 and sky[1] <= 23.0 and sky[3] >= 12.0 and sky[5] <= KvFlood.HIGHEST, "%d %s" % [n, phase])
		assert_eq(KvNightKind.sky(n, "still", SKY)[1], 0.0, "no wind at 3:17")


func _lasts(level: int, coat: String, wet: float) -> float:
	var sky := KvNightKind.sky(level, "first", SKY)
	var n := KvNeeds.new()
	n.warmth = 100.0
	n.wet = wet
	n.coat = KvClothes.KEEPS[coat]
	n.harsh = sky[4]
	for i in 3000:
		if n.warmth <= 0.0:
			return i * 0.5
		n.step(0.5, {"rain": sky[0], "wind": sky[1], "temperature": sky[2]})
	return 1500.0


func test_fog_and_dark_hide_people() -> void:
	assert_true(KvNightKind.sight(1, "first", SKY) > 60.0)
	assert_true(KvNightKind.sight(2, "first", SKY) < 30.0)
	assert_true(KvNightKind.sight(3, "search", SKY) > 60.0, "the lamps still burn")
	assert_true(KvNightKind.sight(3, "first", SKY) < 20.0)


func test_a_gale_takes_more_houses_early() -> void:
	var early := {}
	for n in [1, 4]:
		early[n] = 0
		for seed_ in 12:
			var r := KvSurvive.new()
			r.begin(n, seed_, KvShelters.houses())
			for s: KvSurvive.Shelter in r.shelters.values():
				if s.fails_at > 0.0 and s.fails_at < r.long * KvSurvive.STILL:
					early[n] += 1
	assert_true(early[4] > early[1] * 1.1, str(early))


func test_nobody_starts_a_fight_when_too_many_are_gone() -> void:
	var r := KvSurvive.new()
	r.begin(6, 1, KvShelters.houses())
	for i in 50:
		r.add("p%d" % i, "", true)
	r.t = 120.0
	assert_true(r.dares())
	for i in 12:
		r.people["p%d" % i].state = "out"
	assert_false(r.dares(), "a dozen after two minutes is enough")
	r.t = r.long * 0.5
	assert_true(r.dares(), "later it goes on")
	for i in 40:
		r.people["p%d" % i].state = "out"
	assert_false(r.dares())
	r.phase = "storm"
	assert_true(r.dares(), "at the last door everything is allowed")


## D-1870: where a mountain is climbed at the end, enough people are left to fight for it.
func test_where_there_is_a_climb_more_people_come_to_it() -> void:
	for level: int in [24, KvSurvive.CLIMB_FROM]:
		var r := KvSurvive.new()
		r.begin(level, 1, KvShelters.houses())
		for i in 50:
			r.add("p%d" % i, "", true)
		r.t = r.long * 0.999
		for i in 20:
			r.people["p%d" % i].state = "out"
		assert_eq(r.dares(), level < KvSurvive.CLIMB_FROM, "level %d with 30 left" % level)
		r.phase = "storm"
		assert_true(r.dares(), "on the mountain everybody fights")


func test_in_a_frost_night_it_snows() -> void:
	KvSurviveNight.level = 6
	KvSurviveNight.opening_wanted = false
	KvSurvivor.far_m = -1.0
	var n := KvSurviveNight.new()
	add_child(n)
	for i in 40:
		await _tree().process_frame
	assert_true(n.rain.state.snow > 0.9 and n.rain.state.rain == 0.0, "%s" % n.rain.state)
	assert_true(n.rain.get_node("snow").visible)
	assert_true(KvFog.more.rime > 0.3)
	n.queue_free()
	await _tree().process_frame
	await _tree().process_frame
	assert_eq(KvFog.more.rime, 0.0, "the next night is clean")
	KvSurviveNight.level = 0
	KvSurvivor.far_m = 40.0


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
