extends "res://tests/test_case.gd"
## You were right: the past once more, with a face (chapter 44, 23:00, D-1775).


func _night() -> KvNight:
	await get_tree().process_frame
	KvWake.wanted = false
	var n := KvNight.new()
	n.corner.file = "user://test_kv_corner_reveal.json"
	n.case.book.file = "user://test_kv_reveal.json"
	get_tree().root.add_child(n)
	for i in 5:
		await get_tree().physics_frame
	n.offers.on = false
	return n


func test_the_one_you_named_kneels_there() -> void:
	var n: KvNight = await _night()
	n.walker.place(Vector3(24.0, n.lane.plan.street(24.0) + 0.05, 0.0), 0.0)
	n.case.book.truth = {"who": "rukmini", "why": "I wanted to sell it, and couldn't."}
	var ends := []
	var at := n.minute
	n.reveal.play("rukmini", func() -> void: ends.append(1))
	assert_eq(n.reveal.figure.who, "rukmini")
	assert_true(n.in_past() and n.reveal._cam.current, "a film: its own lens")
	assert_true(not n.walker.screen.enabled, "nothing to press")
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(n.reveal._dark.color.a > 0.9, "out of the dark")
	n.reveal._t = KvReveal.SAYS_S + 0.2
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(n.case.say.signs, ["key", "cash"], "they say why, in signs")
	assert_eq(n.case.say.speaker_id, "rukmini")
	assert_true(n.reveal._cam.is_position_in_frustum(n.reveal.figure.bone_at("head")), "you see the face")
	var tap := InputEventScreenTouch.new()
	tap.pressed = true
	n.reveal._input(tap)
	assert_true(n.reveal._t >= KvReveal.OUT_S, "a tap blows the candle out")
	n.reveal._t = KvReveal.LASTS
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(ends.size(), 1, "once")
	assert_true(n.walker.eye.current and n.walker.screen.enabled and n.walker.look.visible and n.folk.visible, "you are back")
	assert_true(n.sound.hush < 0.01 and not n.in_past())
	assert_true(absf(n.minute - at) < 0.05, "it isn't on anybody's clock")
	assert_eq(n.reveal._things.is_queued_for_deletion() if is_instance_valid(n.reveal._things) else true, true)
	n.free()


func test_everybody_fits_into_the_picture() -> void:
	var n: KvNight = await _night()
	for q: Dictionary in KvLanePeople.ALL:
		n.reveal.play(q.id, func() -> void: pass)
		n.reveal._t = KvReveal.SAYS_S + 0.5
		for i in 12:
			await get_tree().process_frame
		var head := n.reveal.figure.bone_at("head") + Vector3.UP * 0.05
		assert_true(n.reveal._cam.is_position_in_frustum(head), "%s's face" % q.id)
		var r := n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(n.reveal._cam.global_position, head, 1))
		assert_true(r.is_empty(), "nothing before %s" % q.id)
		assert_between(n.reveal._cam.global_position.distance_to(head), 0.7, 2.0)
		n.reveal.finish()
	n.free()


func test_the_seal_and_the_silence() -> void:
	var n: KvNight = await _night()
	n.case.find("c0", "")
	n.case._show(n.case._table(n.case.book.suspects[0].id))
	var a: KvAccuse = n.case.page
	assert_eq(a.silence(), 0.0)
	a._held = KvAccuse.HOLD_S * 0.5
	assert_between(a.silence(), 0.4, 0.5)
	n.reveal._quiet_seal()
	assert_true(n.sound.hush > 0.4, "the world listens")
	a.result = "wrong_person"
	a._held = 0.0
	n.reveal._quiet_seal()
	assert_eq(n.sound.hush, 0.0, "wrong: the rain is back")
	n.case.close_page()
	n.free()
