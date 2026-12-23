extends "res://tests/test_case.gd"
## K-22: 3:17. Everything that moves by itself stands in the same tick, for exactly one minute, and goes on in the same tick.

const DT := 1.0 / 30.0


func test_the_whole_night_stands_for_exactly_one_minute() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	KvWake.wanted = false
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_standstill.json"
	(Engine.get_main_loop() as SceneTree).root.add_child(n)
	n.set_process(false)
	n.set_physics_process(false)
	for m: Node in [n.moment, n.rain, n.wet, n.fog.stand, n.lane.lights, n.lane.clocks]:
		m.set_process(false)
	n.minute = KvNight.THREE_17 - 20.0 / 1800.0
	var here := n.walker.body.global_position
	n.moment._look_in = 999.0                                # nobody is seen, so nothing ends it early
	var look := func() -> Array: return [n.rain.clock, n.rain._moved, n.wet.clock, n.lane.lights.clock]
	var stood := 0
	var went_after := 0
	var was: Array = look.call()
	for i in 1900:
		n._physics_process(DT)
		n.moment._process(DT)
		n.moment._look_in = 999.0
		n._process(DT)
		n.rain._process(DT)
		n.wet.step(DT)
		n.fog.stand._process(DT)
		n.lane.lights.step(DT, here)
		var now: Array = look.call()
		if n.moment.on:
			stood += 1
			assert_true(n.lane.line.still or stood == 1)
			assert_true(n.fog.stand.on, "in the same tick")
			if stood > 6:                                     # 0.12 s to come to rest
				assert_eq(now, was, "something moves in tick %d" % stood)
		elif stood > 0:
			went_after += 1
			assert_false(n.fog.stand.on)
			assert_true(now[0] > was[0] and now[2] > was[2], "all go on in the same tick")
		was = now
		if went_after > 3:
			break
	assert_true(absi(stood - 60 * Engine.physics_ticks_per_second) <= 1, "one minute: %d ticks" % stood)
	n.free()


func test_everything_stands_and_colours_come_back() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var steam := KvSteam.new()
	root.add_child(steam)
	var breath := KvBreath.new()
	root.add_child(breath)
	var pace := steam.speed_scale
	var plan := KvLanePlan.make()
	var rain := KvRain.new()
	rain.level = KvRain.Level.LOW
	rain.setup(plan)
	root.add_child(rain)
	rain.set_process(false)
	var far := KvFar.new()
	root.add_child(far)
	var air := Environment.new()
	air.adjustment_saturation = 0.9
	var fog := KvFog.new()
	fog.setup(rain.lamps, air, far)
	root.add_child(fog)
	fog.stand.set_process(false)
	var go := func(seconds: float, still: bool) -> void:
		for i in roundi(seconds * 30.0):
			rain.weather({"rain": 0.8, "quiet_minute": still})
			fog.weather({"rain": 0.8, "quiet_minute": still})
			rain._process(DT)
			fog.stand._process(DT)
	go.call(1.0, false)
	assert_false(air.adjustment_enabled)
	go.call(1.0, true)
	var at := [rain.clock, rain._moved]
	go.call(50.0, true)
	assert_eq([rain.clock, rain._moved], at, "no drop moves")
	assert_eq(rain.clap, 0.0)
	assert_false(far.is_processing(), "nor the sea")
	assert_eq(steam.speed_scale, 0.0)
	assert_true(breath._puff.speed_scale > 0.0, "you breathe")
	assert_true(air.adjustment_enabled)
	assert_near(air.adjustment_saturation, 0.6, 0.01, "a third of the colours is gone")
	go.call(DT, false)
	assert_eq(steam.speed_scale, pace)
	assert_true(far.is_processing())
	assert_true(rain.speed < 0.3, "they fall from rest: %.2f" % rain.speed)
	var most := 0.0
	for i in 60:
		go.call(DT, false)
		most = maxf(most, rain.clap)
	assert_eq(rain.speed, 1.0)
	assert_true(most > 0.9, "and arrive together")
	go.call(2.0, false)
	assert_eq(rain.clap, 0.0)
	assert_near(air.adjustment_saturation, 0.9, 0.001)
	assert_false(air.adjustment_enabled)
	root.free()


func test_the_old_night_keeps_its_own_colours() -> void:
	var air := Environment.new()
	var s := KvStandstill.new()
	s.setup(air)
	s.hold(true)
	for i in 40:
		s._process(DT)
	air.adjustment_saturation = 0.45                         # KvPast took over
	s.hold(false)
	for i in 100:
		s._process(DT)
	assert_near(air.adjustment_saturation, 0.45, 0.0001)
	air.adjustment_saturation = KvStandstill.COLOUR           # it gives back what it found: our own pale colours
	for i in 3:
		s._process(DT)
	assert_near(air.adjustment_saturation, 1.0, 0.0001)
	s.free()
