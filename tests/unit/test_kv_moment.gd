extends "res://tests/test_case.gd"
## 3:17.


func _night(x: float) -> KvNight:
	await get_tree().process_frame
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_night.json"
	get_tree().root.add_child(n)
	n.walker.place(Vector3(x, n.lane.plan.street(x) + 0.05, 0.0), -PI / 2)
	n.minute = 26.7
	for i in 40:
		await get_tree().physics_frame
	n.minute = 26.9995
	return n


func test_everything_stops_and_goes_on() -> void:
	var n: KvNight = await _night(22.0)
	var log_ := []
	n.moment.began.connect(func() -> void: log_.append("began"))
	n.moment.seen.connect(func() -> void: log_.append("seen"))
	n.moment.ended.connect(func() -> void: log_.append("ended"))
	for i in 45:
		await get_tree().physics_frame
	assert_eq(log_, ["began"], "at minute 27")
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(KvSound.WORLD)), "no sound")
	var clock := n.minute
	var hand := {}
	for id: String in n.folk.bodies:
		hand[id] = n.folk.bodies[id].bone_at("wrist_R")
	for i in 30:
		await get_tree().physics_frame
	for id: String in hand:
		if id != "farid" and n.folk.bodies.has(id):
			assert_true(n.folk.bodies[id].bone_at("wrist_R").is_equal_approx(hand[id]), id + " doesn't even breathe")
	assert_eq(n.minute, clock, "nobody's clock moves")
	assert_true(n.folk.options().all(func(o: Dictionary) -> bool: return o.id == "farid"), "only Farid answers")
	for i in 90:
		await get_tree().physics_frame
		if n.moment.man:
			break
	assert_true(n.moment.man != null, "he's there")
	assert_true("seen" not in log_, "and you didn't see him come")
	var to: Vector3 = n.moment._at - n.walker.body.global_position
	n.walker.eye.yaw = atan2(-to.x, -to.z)
	for i in 75:
		await get_tree().physics_frame
	assert_true("seen" in log_ and n.moment.man.hush > 0.9, "a finger on his lips")
	var man := n.moment.man
	assert_true(man.bone_at("finger2-3_R").distance_to(man.bone_at("head")) < 0.22, "really at the mouth")
	n.walker.eye.yaw += PI
	for i in 120:
		await get_tree().physics_frame
	assert_eq(log_.back(), "ended", "you looked away: over")
	assert_true(not AudioServer.is_bus_mute(AudioServer.get_bus_index(KvSound.WORLD)), "the rain is back")
	assert_true(not n.folk.stopped and n.minute > clock, "the city goes on")
	n.free()


func test_it_always_ends() -> void:
	for x: float in [2.0, 47.0, 110.0]:
		var n: KvNight = await _night(x)
		var ends := [0]
		n.moment.ended.connect(func() -> void: ends[0] += 1)
		for i in 2000:
			await get_tree().physics_frame
			if ends[0]:
				break
		assert_eq(ends[0], 1, "at %.0f m, without doing anything" % x)
		n.free()


func test_leaving_in_the_middle_gives_the_sound_back() -> void:
	var n: KvNight = await _night(22.0)
	for i in 40:
		await get_tree().physics_frame
	assert_true(n.moment.on, "in the middle")
	n.free()
	assert_true(not AudioServer.is_bus_mute(AudioServer.get_bus_index(KvSound.WORLD)), "not silent for ever")


func test_with_others_the_world_stands_the_whole_minute() -> void:
	var n: KvNight = await _night(22.0)
	n.moment.shared = true
	for i in 200:
		await get_tree().physics_frame
		if n.moment.man:
			break
	assert_true(n.moment.man != null)
	var to: Vector3 = n.moment._at - n.walker.body.global_position
	n.walker.eye.yaw = atan2(-to.x, -to.z)
	for i in 75:
		await get_tree().physics_frame
	n.walker.eye.yaw += PI
	for i in 120:
		await get_tree().physics_frame
	assert_true(n.moment.man == null, "he is gone")
	assert_true(n.moment.on and n.folk.stopped, "but for everybody it's still 3:17")
	n.moment._t = KvMoment.LONG - 0.2
	for i in 20:
		await get_tree().physics_frame
	assert_true(not n.moment.on, "after the minute it ends, for all at once")
	n.free()


func test_the_hanging_rain_lands_loudest() -> void:
	var w := KvSound.land_sound()
	var loud := func(from: float, to: float) -> float:
		var sum := 0.0
		for i in range(int(from * w.mix_rate), int(to * w.mix_rate)):
			sum += absf(w.data.decode_s16(i * 2) / 32768.0)
		return sum / ((to - from) * w.mix_rate)
	assert_true(loud.call(0.0, 0.1) < 0.01, "first they only fall")
	assert_true(loud.call(0.7, 0.9) > 2.0 * loud.call(1.6, 1.8), "then all at once")


func test_water_on_faces_hangs_too() -> void:
	await get_tree().process_frame
	KvBody.still = true
	var b := KvBody.new()
	b.who = "arjun"
	get_tree().root.add_child(b)
	var was := KvBody._clock
	for i in 3:
		await get_tree().process_frame
		b.move(0.1, Vector3.ZERO, 0.0, Vector3.ZERO)
	assert_eq(KvBody._clock, was)
	KvBody.still = false
	await get_tree().process_frame
	b.move(0.1, Vector3.ZERO, 0.0, Vector3.ZERO)
	assert_true(KvBody._clock > was)
	b.free()
