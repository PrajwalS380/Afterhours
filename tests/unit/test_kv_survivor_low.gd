extends "res://tests/test_case.gd"
## Computer players go low, lie down and slide with the same buttons as you (D-1835).


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_shots_send_them_down() -> void:
	await _tree().process_frame
	var h := KvSurviveHost.new()
	h.level = 1
	h.seed_ = 5
	_tree().root.add_child(h)
	for i in 10:
		await _tree().physics_frame
	var o: KvSurvivor = h.others.p0
	o._think_in = 1000.0                     # only what the shot does
	o.kind = "careful"
	o.want = ""
	o.place(Vector3(30, h.lane.plan.level(30, 0) + 0.05, 0), 0.0)
	o.hears_shot(Vector3(50, o.at().y, 0))
	for i in 24:
		await _tree().physics_frame
	assert_eq(o.body.stance, PlayerBody.Stance.PRONE, "a far shot: flat on the ground")
	for i in 120:
		await _tree().physics_frame
	assert_eq(o.body.stance, PlayerBody.Stance.STAND, "and up again")
	assert_true(o.at().x < 28.0, "running from it: %.1f" % o.at().x)
	# out of the run
	o.place(Vector3(40, h.lane.plan.level(40, 0) + 0.05, 0), 0.0)
	o._go("away", null, Vector2(16.0, 0.0))
	o.slide_now = true
	var slid := false
	for i in 90:
		await _tree().physics_frame
		slid = slid or o.body.is_sliding()
	assert_true(slid, "slides")
	assert_eq(o.body.stance, PlayerBody.Stance.STAND, "and runs on")
	# a knee for a calm hand
	o._let_go()
	o.want = ""
	o.low_s = 1.0
	for i in 15:
		await _tree().physics_frame
	assert_eq(o.body.stance, PlayerBody.Stance.CROUCH)
	o.hands = 3.0
	for i in 25:
		await _tree().physics_frame
	assert_eq(o.body.stance, PlayerBody.Stance.STAND, "hands up is for standing people")
	h.queue_free()
	await _tree().process_frame
