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
