extends "res://tests/test_case.gd"
## The Stopped in a real night (D-1833): the server decides, blows meet them, nobody stands in them.

func _night() -> KvSurviveHost:
	var h := KvSurviveHost.new()
	h.level = 1
	h.seed_ = 5
	_tree().root.add_child(h)
	for i in 3:
		await _tree().physics_frame
	return h


func test_hands_take_warmth_first_and_life_then() -> void:
	await _tree().process_frame
	var h := await _night()
	h.set_physics_process(false)
	h.rules.phase = "storm"
	h.rules.t = h.rules.long * KvSurvive.STILL + KvSurvive.STILL_S + 60.0
	h._haunt(0.03)
	var m: KvStoppedMind.Mind = h.mind.all[0]
	var o: KvSurvivor = h.others.p0
	o.body.global_position = Vector3(m.at.x + 0.5, h.lane.plan.level(m.at.x + 0.5, 0.0), m.at.y)
	assert_true(m.awake)
	o.needs.warmth = 40.0
	var life: float = h.rules.people.p0.life
	for i in 60:
		m.at = Vector2(o.at().x - 0.5, o.at().z)
		h._haunt(0.033)
	assert_true(o.needs.warmth < 36.0, "warmth %.1f" % o.needs.warmth)
	assert_eq(h.rules.people.p0.life, life, "not yet life")
	o.needs.warmth = 0.0
	for i in 60:
		m.at = Vector2(o.at().x - 0.5, o.at().z)
		h._haunt(0.033)
	assert_true(h.rules.people.p0.life < life, "now life")
	# a blow puts it off
	h._hit("s/0", 10.0, Vector3.RIGHT, false, "p0")
	assert_true(m.off_s > 2.0)
	# and it can be found and met
	assert_true(h._pale_near(o.at(), 1.7).is_finite())
	assert_true(h._people_for("p0").any(func(a: Array) -> bool: return a[0] == "s/0"))
	h.rules.phase = "second"
	assert_false(h._pale_near(o.at(), 1.7).is_finite(), "only in the storm")
	h.queue_free()
	await _tree().process_frame


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
