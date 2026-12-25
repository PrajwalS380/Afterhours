extends "res://tests/test_case.gd"
## K-31: the great storm. It's only looked at and heard: it must never decide anything.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func _world() -> Dictionary:
	var lane := KvLane.new()
	lane.set_process(false)
	_tree().root.add_child(lane)
	var wet := KvWet.new()
	wet.setup(lane.plan, [])
	_tree().root.add_child(wet)
	var rain := KvRain.new()
	rain.setup(lane.plan)
	_tree().root.add_child(rain)
	var flood := KvFlood.new()
	flood.setup(lane.plan, wet)
	wet.add_child(flood)
	var s := KvStorm.new()
	s.setup(lane, rain, wet, null, flood)
	_tree().root.add_child(s)
	for n: Node in [wet, rain, flood, s]:
		n.set_process(false)
	return {"lane": lane, "wet": wet, "rain": rain, "flood": flood, "storm": s}


func _gone(w: Dictionary) -> void:
	for n: String in ["storm", "rain", "wet", "lane"]:
		w[n].free()


func test_it_comes_with_the_wind_and_goes_with_it() -> void:
	await _tree().process_frame              # alone, this file would begin before the tree takes children
	var w := _world()
	var s: KvStorm = w.storm
	s.weather({"wind": 5.0, "quiet_minute": false})
	s.step(0.1)
	assert_eq(s.strong, 0.0, "a night with steady rain is not a storm")
	assert_eq(w.rain.hard, 0.0)
	assert_eq(w.wet.torrent, 0.0)
	assert_false((s.get_child(0) as Node3D).visible, "no sheets of rain, so they cost nothing")
	assert_false(s.tin_at(0).flies, "no tin flies")
	s.weather({"wind": KvSurviveNight.SKY.storm[1], "quiet_minute": false})
	s.step(0.1)
	assert_eq(s.strong, 1.0, "the storm of the night is the whole storm")
	assert_eq(w.wet.torrent, 1.0)
	assert_true(s.tin_at(0).flies or s.tin_at(1).flies or s.tin_at(2).flies)
	assert_near(KvSurviveNight.SKY.storm[3], 25.0, 0.01, "you see 25 m")
	_gone(w)


func test_everything_hangs_still_at_three_seventeen() -> void:
	var w := _world()
	var s: KvStorm = w.storm
	s.weather({"wind": 15.0, "quiet_minute": false})
	s.step(1.0)
	s.weather({"wind": 0.0, "quiet_minute": true})
	s.step(0.2)
	var clock := s.clock
	var at: Vector3 = s.tin_at(0).at
	for i in 30:
		s.step(0.1)
	assert_eq(s.clock, clock, "its clock stands")
	assert_true(at.is_equal_approx(s.tin_at(0).at), "tin hangs in the air")
	assert_eq(s.strong, 1.0, "what flew is still there")
	_gone(w)


func test_nothing_of_it_has_a_body() -> void:
	var w := _world()
	assert_true(w.storm.find_children("*", "CollisionObject3D", true, false).is_empty())
	assert_eq(w.storm.find_children("*", "MeshInstance3D", true, false).size(), 2, "two draws, no more")
	_gone(w)


func test_the_big_wave_is_only_for_the_eye() -> void:
	var w := _world()
	var f: KvFlood = w.flood
	f.stand_at(3.2)
	var before := f.wave(4.0, 0.0, 0.7)
	f.surge = Vector2(4.0, 0.6)
	assert_eq(f.wave(4.0, 0.0, 0.7), before, "what swims and who wades never feel it")
	_gone(w)


func test_tin_stays_in_the_lane() -> void:
	var w := _world()
	var s: KvStorm = w.storm
	for i in 5:
		for k in 200:
			s.clock = k * 1.7
			var t := s.tin_at(i)
			assert_true(absf(t.at.z) <= 0.76)
			var over: float = t.at.y - w.lane.plan.data.foot - w.lane.plan.data.slope * t.at.x
			assert_between(over, 0.05, 2.2)
	_gone(w)


func test_lines_hang_over_your_head_and_in_nobodys_way() -> void:
	for l: Array in KvStorm.LINES:
		assert_true(l[1] - 1.3 > 2.1, "washing at x %.1f hangs %.2f m high" % [l[0], l[1] - 1.3])
		assert_true(absf(l[0] - 35.0) > 2.0, "not in the way of the plank between the roofs")


## The same sum in code and in the shader: the sounds would come from the wrong place.
func test_code_and_shader_use_the_same_numbers() -> void:
	var inc := FileAccess.get_file_as_string("res://game/kv/water/storm/kv_storm.gdshaderinc")
	assert_true(inc.contains("(x - storm_clock * 15.0) * 0.105") and inc.contains("g * g * 0.75 + 0.25 * (0.5 + 0.5 * sin(a * 0.37 + 1.3)) + 0.12 * sin(a * 3.7)"))
	var things := FileAccess.get_file_as_string("res://game/kv/water/storm/kv_storm_things.gdshader")
	assert_true(things.contains("WAY = %.1f" % KvStorm.WAY) and things.contains("8.5 + own * 2.0") and things.contains("7.0 + 5.0 * own") and things.contains("0.75 * sin(u * 0.19 + own * 17.0)"))


func test_a_moment_of_it_costs_the_processor_almost_nothing() -> void:
	var w := _world()
	var s: KvStorm = w.storm
	s.weather({"wind": 15.0, "quiet_minute": false})
	var from := Time.get_ticks_usec()
	for i in 200:
		s.step(0.016)
	var ms := (Time.get_ticks_usec() - from) / 200000.0
	print("  the storm: %.3f ms a moment" % ms)
	assert_true(ms < 1.0, "%.3f ms" % ms)
	_gone(w)


func test_its_sounds_are_made_here_and_loud_enough() -> void:
	for part: Array in [[KvRuinSounds.howl(), 7.0], [KvRuinSounds.wave(), 3.4], [KvRuinSounds.cloth(), 1.0]]:
		var w: AudioStreamWAV = part[0]
		assert_near(w.get_length(), part[1], 0.05)
		var top := 0
		for i in range(0, w.data.size() - 1, 2):
			top = maxi(top, absi(w.data.decode_s16(i)))
		assert_between(top / 32767.0, 0.25, 1.0, "loudest moment %.2f" % (top / 32767.0))


# ---------------------------------------------------------------- the port quarter (K-41)

func _quarter_storm() -> Dictionary:
	var lane := KvLane.new()
	lane.quarter = true
	lane.plan = KvLanePlan.make(true, "boat", "lies")
	var rain := KvRain.new()
	rain.setup(lane.plan)
	_tree().root.add_child(rain)
	var wet := KvWet.new()
	var s := KvStorm.new()
	s.setup(lane, rain, wet)
	_tree().root.add_child(s)
	for n: Node in [rain, s]:
		n.set_process(false)
	s.weather({"wind": 15.0, "quiet_minute": false})
	s.step(0.1)
	return {"lane": lane, "rain": rain, "wet": wet, "storm": s}


func _over(w: Dictionary) -> void:
	for n: String in ["storm", "rain", "wet", "lane"]:
		w[n].free()


func test_in_every_street_things_fly_near_you() -> void:
	var w := _quarter_storm()
	var s: KvStorm = w.storm
	for street: Dictionary in KvStorm.streets(w.lane.plan):
		var mid: Vector2 = street.from + street.way * street.long * 0.5
		s._find_streets(Vector3(mid.x, 4, mid.y))
		s._eye = Vector3(mid.x, 4, mid.y)
		assert_true(s._here.any(func(h: Dictionary) -> bool: return h.id == street.id), "%s is one of the four" % street.id)
		assert_near(s._here.back().share, 1.0, 0.001)
		var near := 0
		for k in 60:
			s.clock = k * 1.7
			for i in 5:
				var t := s.tin_at(i)
				if t.flies:
					var h: Dictionary = s._here.filter(func(q: Dictionary) -> bool: return q.id == t.street)[0]
					var off: Vector2 = Vector2(t.at.x, t.at.z) - h.from
					assert_true(absf(off.dot(h.way.orthogonal())) <= h.half, "tin stays in %s" % h.id)
					near += 1 if t.at.distance_to(s._eye) < 25.0 else 0
		assert_true(near > 15, "%d times tin near you in %s" % [near, street.id])
	_over(w)


func test_the_wind_goes_along_the_street_you_are_in() -> void:
	var w := _quarter_storm()
	var s: KvStorm = w.storm
	s._find_streets(Vector3(60, 4, 78))
	assert_true(s._blows(Vector3(60, 4, 78))[0].x > 0.6, "up the hill in Rope Street")
	s._find_streets(Vector3(22, 4, 170))
	assert_true(s._blows(Vector3(22, 4, 170))[0].z < -0.6, "north on the yard's road")
	_over(w)


## Walking along, no more than a few pieces may jump to another street at once.
func test_the_streets_change_softly() -> void:
	var w := _quarter_storm()
	var s: KvStorm = w.storm
	var was := {}
	var worst := 0
	for k in 400:
		var p := Vector3(22.0 + k * 0.2, 4, 78.0) if k < 200 else Vector3(62, 4, 78.0 + (k - 200) * 0.2)
		s._find_streets(p)
		var jumps := 0
		for i in 100:
			var id: String = s._pick((i + 0.5) / 100.0).id
			jumps += 1 if was.get(i, id) != id else 0
			was[i] = id
		worst = maxi(worst, jumps)
	print("  at most %d of 100 pieces change the street within 20 cm" % worst)
	assert_true(worst <= 8, "%d" % worst)
	_over(w)


func test_waves_break_on_the_quay_and_not_through_the_ship() -> void:
	var w := _quarter_storm()
	var s: KvStorm = w.storm
	for z in range(20, 228, 4):
		for t in 5:
			s._turn = t
			s._place_wave(Vector3(-9, 4, z))
			assert_near(s._wave_at.x, KvStorm.EDGE, 0.5)
			assert_true(s._wave_at.y < 101.0 or s._wave_at.y > 203.0, "z %.0f" % s._wave_at.y)
	s._place_wave(Vector3(20, 4, 0))
	assert_eq(s._wave_at, Vector3(-1.4, 0.0, 3.2), "in the lane: at its steps, as before")
	_over(w)


func test_washing_over_the_alleys_hangs_between_two_walls() -> void:
	var plan := KvLanePlan.make(true, "boat", "lies")
	for l: Array in KvStorm.QUARTER_LINES:
		assert_true(l[4] - 1.3 > 2.1, "over your head")
		var y: float = KvQuarterPlan.height(plan, l[0]) + l[4]
		for side: float in [-1.0, 1.0]:
			var end := Vector3(l[0], y, l[1]) + (Vector3(side, 0, 0) if l[2] == 1 else Vector3(0, 0, side)) * (float(l[3]) + 0.12)
			assert_true(plan.blocks.any(func(b: KvLanePlan.Block) -> bool:
				return end.x >= b.lo.x and end.x <= b.hi.x and end.z >= b.lo.z and end.z <= b.hi.z and end.y > b.lo.y and end.y < b.hi.y), "a wall at %s" % end)


func test_the_quarter_costs_no_more_draws_or_pieces() -> void:
	for tier in 3:
		var here := KvStorm._things(tier, true).surface_get_array_len(0)
		var lane := KvStorm._things(tier, false).surface_get_array_len(0)
		print("  tier %d: %d corners, the lane has %d" % [tier, here, lane])
		assert_true(here <= lane + 1600)
	var w := _quarter_storm()
	assert_eq(w.storm.find_children("*", "MeshInstance3D", true, false).size(), 2)
	var from := Time.get_ticks_usec()
	for i in 200:
		w.storm.step(0.016)
	var ms := (Time.get_ticks_usec() - from) / 200000.0
	print("  the storm in the quarter: %.3f ms a moment" % ms)
	assert_true(ms < 1.0)
	_over(w)
