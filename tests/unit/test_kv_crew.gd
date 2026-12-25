extends "res://tests/test_case.gd"
## The wreck's crew on the rock of level 25 (S-19).

var _root: Node3D


func _make(since: float) -> KvRock:
	_root = Node3D.new()
	add_child(_root)
	var lane := KvLane.new()
	lane.quarter = true
	lane.last = "rock"
	lane.lamps = false
	_root.add_child(lane)
	var r := KvSurvive.new()
	r.begin(25, 3, [])
	r.phase = "storm"
	r.t = r.long * KvSurvive.STILL + KvSurvive.STILL_S + since
	var rock := KvRock.new()
	rock.setup(lane.plan, r, 4)
	_root.add_child(rock)
	return rock


func _crew(rock: KvRock) -> KvStoppedMind:
	var mind := KvStoppedMind.new()
	mind.begin([] as Array[KvStopped.One], rock.plan)
	mind.board(rock, KvCrew.who(5))
	return mind


func _man(rock: KvRock, on: Vector3, speed: float, low := false) -> Dictionary:
	return {"id": "a", "at": rock.body.position + on, "speed": speed, "low": low, "warmth": 60.0, "out": false, "aboard": true}


func test_they_sleep_until_somebody_is_too_near() -> void:
	var rock := _make(70.0)
	var mind := _crew(rock)
	assert_eq(mind.all.size(), 6)
	var one := mind.all[0]
	for i in 90:
		mind.step(1.0 / 30.0, 70.0, [_man(rock, one.on + Vector3(0, 0, 1.6), 0.0, true)])
	assert_false(one.awake, "somebody low and still passes")
	for i in 90:
		mind.step(1.0 / 30.0, 70.0, [_man(rock, one.on + Vector3(0, 0, 2.2), 1.5)])
	assert_true(one.awake, "a walker wakes it")
	assert_true(mind.all.any(func(m: KvStoppedMind.Mind) -> bool: return not m.awake), "not all of them")
	_root.queue_free()
	await get_tree().physics_frame


func test_they_climb_after_you_and_hold_you() -> void:
	var rock := _make(70.0)
	var mind := _crew(rock)
	mind.noise(rock.body.position + mind.all[0].on, 45.0)
	var up: Vector3 = KvRockWay.all().masts.filter(func(p: Dictionary) -> bool: return p.kind == "inside" and p.at.y > 11.0)[2].at
	var held := 0
	var high := 0.0
	for i in 30 * 40:
		var hands := mind.step(1.0 / 30.0, 70.0, [_man(rock, up, 0.0)])
		held = maxi(held, int(hands.get("a", 0)))
		for m in mind.all:
			high = maxf(high, m.on.y)
	assert_true(held >= 1 and held <= KvStoppedMind.HANDS, "hands on them: %d" % held)
	assert_true(high > 11.0, "up the ladder to the next deck: %.1f" % high)
	_root.queue_free()
	await get_tree().physics_frame


func test_the_slide_wakes_all_and_the_fall_takes_all() -> void:
	var rock := _make(99.0)
	var mind := _crew(rock)
	for i in 30 * 6:
		rock.rules.t += 1.0 / 30.0
		mind.step(1.0 / 30.0, 99.0, [])
	assert_true(mind.all.all(func(m: KvStoppedMind.Mind) -> bool: return m.awake))
	rock.rules.t += 20.0
	mind.step(1.0 / 30.0, 99.0, [])
	assert_false(mind.all.any(func(m: KvStoppedMind.Mind) -> bool: return m.awake), "gone with the ship")
	_root.queue_free()
	await get_tree().physics_frame


func test_every_phone_sees_them_where_the_server_has_them() -> void:
	var rock := _make(70.0)
	var mind := _crew(rock)
	mind.noise(rock.body.position + mind.all[1].on, 45.0)
	for i in 30 * 5:
		mind.step(1.0 / 30.0, 70.0, [_man(rock, mind.all[1].on + Vector3(0, 0, 4), 4.0)])
	var s := KvSurviveWire.pale_in(KvSurviveWire.pale(7, mind))
	assert_eq(s.all.size(), 6)
	for i in 6:
		assert_eq(s.all[i].awake, mind.all[i].awake)
		assert_true((s.all[i].on as Vector3).distance_to(mind.all[i].on) < 0.02)
	_root.queue_free()
	await get_tree().physics_frame
