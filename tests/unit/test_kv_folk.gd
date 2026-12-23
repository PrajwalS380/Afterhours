extends "res://tests/test_case.gd"
## The lane's people with bodies.


func _folk() -> KvFolk:
	var tree: SceneTree = Engine.get_main_loop()
	await tree.process_frame
	var f := KvFolk.new()
	f.people = KvLanePeople.all()
	f.ground = func(p: Vector3) -> Dictionary: return {"y": 2.4 + 0.025 * p.x, "n": Vector3.UP}
	tree.root.add_child(f)
	return f


func test_only_the_near_ones_have_bodies() -> void:
	var f: KvFolk = await _folk()
	f.max_near = 4
	for i in 60:
		f.update(1.0 / 30, Vector3(16, 4, 0), Vector3(16, 2.8, 0))
	assert_eq(f.bodies.size(), 4, "no more than allowed")
	assert_true(f.bodies.has("farid"), "Farid at his stall")
	assert_true(not f.bodies.has("javed"), "Javed is 90 m away")
	for i in 60:
		f.update(1.0 / 30, Vector3(100, 6, 0), Vector3(100, 5, 0))
	assert_true(f.bodies.has("javed") and not f.bodies.has("farid"), "and the other way round")
	f.free()


func test_a_body_follows_its_timetable_without_racing() -> void:
	var f: KvFolk = await _folk()
	f.minute = 6.9
	var worst := 0.0
	var was := Vector3.INF
	for i in 30 * 30:                              # Rukmini goes over to the flowers at 7:00
		f.minute += 1.0 / 30 / 60
		f.update(1.0 / 30, Vector3(28, 4, 0), Vector3(60, 3, 0))
		if f.bodies.has("rukmini"):
			var p: Vector3 = f._at.rukmini
			if was.is_finite():
				worst = maxf(worst, p.distance_to(was) * 30.0)
			was = p
	assert_true(worst < 1.7, "a walk, not a race: %.2f m/s" % worst)
	assert_true(was.distance_to(KvFolk.world(Vector2(24.1, -1.9), 3.0)) < 0.3, "she's there: %s" % was)
	f.free()


func test_everybody_stands_at_3_17() -> void:
	var f: KvFolk = await _folk()
	f.minute = 7.05
	for i in 30:
		f.update(1.0 / 30, Vector3(28, 4, 0), Vector3(28, 3, 0))
	f.still = true
	var before: Vector3 = f._at.rukmini
	for i in 30:
		f.minute += 1.0 / 30 / 60
		f.update(1.0 / 30, Vector3(28, 4, 0), Vector3(28, 3, 0))
	assert_true(before.distance_to(f._at.rukmini) < 0.01, "nobody moves")
	f.free()


func test_met_once_and_can_be_talked_to() -> void:
	var f: KvFolk = await _folk()
	var met := []
	f.met.connect(func(id: String) -> void: met.append(id))
	for i in 60:
		f.update(1.0 / 30, Vector3(19.6, 4, 0), Vector3(19.6, 2.8, -1.5))
	assert_eq(met.count("farid"), 1, "met once")
	var o: Array = f.options().filter(func(x: Dictionary) -> bool: return x.id == "farid")
	assert_eq(o[0].verb, "talk", "one button")
	f.free()
