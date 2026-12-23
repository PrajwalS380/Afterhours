extends "res://tests/test_case.gd"
## The fire behind your house: warm for everybody, and tea from Farid after your escape.


func _night() -> KvNight:
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_fire.json"
	get_tree().root.add_child(n)
	return n


func test_farid_waves_pours_and_the_second_glass_is_yours() -> void:
	await get_tree().process_frame
	KvWake.wanted = false
	var n := _night()
	await get_tree().physics_frame
	var f := n.fire
	f.set_process(false)
	n.minute = 3.0
	assert_true(f.options().is_empty(), "from your room there's nothing to choose")
	n.escape.ended.emit("seen")
	assert_true(f.here)
	n.walker.place(Vector3(23.1, 3.05, -11.9), 0.0)
	for i in 40:                              # his body comes, and he sits
		await get_tree().physics_frame
		await get_tree().process_frame
		f._process(0.02)
	assert_true(f.met, "he sees you")
	var b: KvBody = n.folk.bodies.get("farid")
	assert_true(b != null, "he's really there")
	if b:
		assert_true(b.global_position.distance_to(Vector3(KvFire.FARID.x, 3.0, KvFire.FARID.y)) < 0.4, "beside the fire: %s" % b.global_position)
		assert_true(b.sit > 0.9)
	assert_eq(f.options()[0].id, "fire/sit")
	for i in 60:
		f._process(0.1)
	assert_eq(f.options()[0].id, "fire/tea", "the glass stands there")
	n.walker.needs.warmth = 40.0
	f.drink()
	assert_near(n.walker.needs.warmth, 55.0, 0.1)
	f.drink()
	assert_near(n.walker.needs.warmth, 55.0, 0.1, "one glass")
	f.sit()
	assert_true(n.walker.rest)
	await get_tree().physics_frame
	n.walker.screen.move = Vector2(0, 1)
	for i in 10:
		f._process(0.1)
	assert_true(not f.sitting and not n.walker.rest, "the thumb gets you up")
	n.walker.screen.move = Vector2.ZERO
	n.folk.people.farid.send(n.minute, Vector2(24.75, 12.55), "talk", 0.4)      # you talk to him: he stays
	n.minute += 1.0
	f._process(0.1)
	assert_eq(n.folk.people.farid._away.doing, "tea")
	n.walker.place(Vector3(24.0, 3.0, -0.2), 0.0)
	n.walker.body.global_position = Vector3(50.0, 5.0, 0.0)
	f._process(0.1)
	assert_true(not f.here and n.folk.people.farid._away.is_empty(), "alone again, he goes back to his stall")
	n.free()


func test_the_server_warms_by_the_same_fire() -> void:
	assert_true(KvFire.fires()[0].distance_to(Vector3(KvFire.AT.x, KvLanePlan.COURT, KvFire.AT.y)) < 0.01)
	assert_eq(KvFire.make_crackle().loop_mode, AudioStreamWAV.LOOP_FORWARD)


func test_a_new_night_lets_you_up() -> void:
	await get_tree().process_frame
	var n := _night()
	await get_tree().physics_frame
	n.walker.place(Vector3(23.1, 3.05, -11.9), 0.0)
	n.fire.sit()
	assert_true(n.walker.rest)
	n.fire.new_night()
	assert_true(not n.walker.rest and not n.fire.here)
	n.free()


func test_the_way_from_the_roof_to_the_fire_is_there_on_foot() -> void:
	var plan := KvLanePlan.make()
	var top: float = plan.data.heights.wing
	for tall: float in [1.5, 1.9]:
		var w := KvLaneWalk.body(plan, tall)
		w.walk_from(Vector3(24.0, top - 0.15, -8.0))
		assert_true(w.been(Vector3(23.1, KvLanePlan.COURT, -11.9), 0.5), "%.1f m tall: from the wing's roof to the mat" % tall)
		assert_true(w.been(Vector3(13.6, KvLanePlan.COURT, -12.7), 0.5), "and on to Crab Alley")
