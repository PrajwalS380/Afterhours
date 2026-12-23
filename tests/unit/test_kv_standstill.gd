extends "res://tests/test_case.gd"
## K-22: 3:17 lasts exactly one minute, for everyone at the same tick, and everything that moves by itself stands.

const DT := 1.0 / 30.0


func _alone() -> KvStandstill:
	var s := KvStandstill.new()
	s.set_physics_process(false)
	return s


func test_alone_it_is_exactly_one_minute() -> void:
	var s := _alone()
	for i in 77:
		s._physics_process(DT)
	assert_false(s.on)
	s.begin()
	var ticks := 0
	while s.on and ticks < 5000:
		s._physics_process(DT)
		ticks += 1
	assert_eq(ticks, 60 * Engine.physics_ticks_per_second, "one minute")
	for i in 4000:
		s._physics_process(DT)
		assert_false(s.on, "once a night")
	s.free()


## The real server's clock, and phones that hear it late, with holes, or not from the beginning.
func test_for_everyone_at_the_same_tick() -> void:
	var island := KvIsland.new()
	island.minute = 26.7
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	var phones := []
	for i in 12:
		phones.append({"s": _alone(), "lag": dice.randi_range(1, 9), "loses": dice.randf_range(0.0, 0.6), "post": [], "began": [], "ended": []})
	var server := {"began": -1, "ended": -1}
	var tick := 4000
	for i in 3000:
		tick += 1
		island._clock(DT)
		if island._stands > 0.0 and server.began < 0:
			server.began = tick
		if server.began > 0 and server.ended < 0 and island._stands <= 0.0:
			server.ended = tick
		for p: Dictionary in phones:
			if tick % KvWire.EVERY == 0 and dice.randf() > p.loses:
				p.post.append([tick + p.lag, tick, PackedFloat32Array([island.minute])[0]])      # it travels as a small number
			while not p.post.is_empty() and p.post[0][0] <= tick:
				var q: Array = p.post.pop_front()
				p.s.hear(q[1], q[2])
			var was: bool = p.s.on
			p.s._physics_process(DT)
			if p.s.on != was:
				p["began" if p.s.on else "ended"].append(p.s.tick)
	assert_true(server.ended - server.began >= 1799 and server.ended - server.began <= 1801, "the server's clock stands %d ticks" % (server.ended - server.began))
	for p: Dictionary in phones:
		assert_eq(p.began, phones[0].began, "all begin at the same tick")
		assert_eq(p.began.size(), 1)
		assert_true(absi(p.began[0] - server.began) <= 1, "the server's clock stops at %d, the world at %d" % [server.began, p.began[0]])
		assert_eq(p.ended, [p.began[0] + KvStandstill.TICKS], "and ends exactly a minute later")
		p.s.free()
	island.free()


func test_who_comes_in_the_middle_stands_until_the_clock_goes_on() -> void:
	var s := _alone()
	s.hear(9000, 27.0004)
	s._physics_process(DT)
	assert_false(s.on, "one word isn't enough to know")
	s.hear(9003, 27.0004)
	s._physics_process(DT)
	assert_true(s.on)
	s.hear(9600, 27.0009)
	s._physics_process(DT)
	assert_false(s.on)
	s.hear(9603, 27.0026)
	s._physics_process(DT)
	assert_false(s.on)
	s.hear(9606, 0.1)                                        # the next night has its own
	assert_eq(s.first, KvStandstill.first_tick(9606, 0.1))
	s.hear(12, 20.0)                                         # another server
	assert_eq(s.tick, 12)
	s.free()


func test_everything_stands_and_colours_come_back() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var root := Node3D.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(root)
	var lane := KvLane.new()
	lane.lamps = false
	root.add_child(lane)
	var steam := KvSteam.new()
	root.add_child(steam)
	var pace := steam.speed_scale
	var rain := KvRain.new()
	rain.level = KvRain.Level.LOW
	rain.setup(lane.plan)
	root.add_child(rain)
	rain.set_process(false)
	rain.weather({"rain": 0.8, "quiet_minute": false})
	var wet := KvWet.new()
	wet.setup(lane.plan, rain.lamps)
	root.add_child(wet)
	wet.set_process(false)
	var far := KvFar.new()
	root.add_child(far)
	var air := Environment.new()
	air.adjustment_saturation = 0.9
	var s := KvStandstill.new()
	s.setup(lane, rain, wet, far, air)
	s.set_physics_process(false)
	root.add_child(s)
	var go := func(seconds: float) -> void:
		for i in int(seconds * 30.0):
			s._physics_process(DT)
			rain._process(DT)
			wet.step(DT)
	go.call(1.0)
	assert_false(air.adjustment_enabled)
	s.begin()
	go.call(1.0)
	var at := [rain.clock, rain._moved, wet.clock]
	go.call(50.0)
	assert_eq([rain.clock, rain._moved, wet.clock], at, "no drop moves")
	assert_eq(rain.clap, 0.0)
	assert_false(far.is_processing(), "nor the sea")
	assert_eq(steam.speed_scale, 0.0)
	assert_true(air.adjustment_enabled)
	assert_near(air.adjustment_saturation, 0.6, 0.01, "a third of the colours is gone")
	go.call(9.0 + 0.1)
	assert_false(s.on)
	assert_eq(steam.speed_scale, pace)
	assert_true(far.is_processing())
	assert_true(rain.speed < 0.3, "they fall from rest: %.2f" % rain.speed)
	var most := 0.0
	for i in 60:
		go.call(DT + 0.001)
		most = maxf(most, rain.clap)
	assert_eq(rain.speed, 1.0)
	assert_true(most > 0.9, "and arrive together")
	go.call(2.0)
	assert_eq(rain.clap, 0.0)
	assert_near(air.adjustment_saturation, 0.9, 0.001)
	assert_false(air.adjustment_enabled)
	root.free()


func test_the_old_night_keeps_its_own_colours() -> void:
	var air := Environment.new()
	var s := _alone()
	s.setup(null, null, null, null, air)
	s.begin()
	for i in 40:
		s._physics_process(DT)
	air.adjustment_saturation = 0.45                         # KvPast took over
	for i in 1800:
		s._physics_process(DT)
	assert_near(air.adjustment_saturation, 0.45, 0.0001)
	air.adjustment_saturation = KvStandstill.COLOUR           # it gives back what it found: our own pale colours
	for i in 3:
		s._physics_process(DT)
	assert_near(air.adjustment_saturation, 1.0, 0.0001)
	s.free()
