extends "res://tests/test_case.gd"
## L-522: the best moment: recorded while you play, the best one kept, acted out afterwards, always closable.


func test_more_people_beats_distance() -> void:
	assert_true(BestMoment.score([{"d": 5.0}, {"d": 5.0}]) > BestMoment.score([{"d": 300.0}]))
	assert_true(BestMoment.score([{"d": 60.0}]) > BestMoment.score([{"d": 10.0}]))


func test_a_moment_is_recorded_played_and_closed() -> void:
	var lc: Node = (load("res://game/modes/last_call/last_call.tscn") as PackedScene).instantiate()
	add_child(lc)
	for i in 40:
		await get_tree().physics_frame
	var m: BestMoment = lc.moment
	assert_false(m.has_clip(), "nothing has happened yet")
	m.play()
	assert_false(m.playing, "and there is nothing to play")
	var foe: PlayerBody = lc.bodies[4]
	foe.global_position = lc.player.global_position + Vector3(6, 0, 0)
	await get_tree().physics_frame
	foe.downed.emit(lc.player)
	foe.died.emit(lc.player)
	assert_eq(m._hits.size(), 1, "knocked and finished is one person")
	for i in 5:
		await get_tree().physics_frame
	m.close()
	assert_true(m.has_clip(), "kept, though the match ended right after")
	assert_true(m.caption().contains("One clean elimination"), m.caption())
	assert_near(m.speed_at(float(m.best.hits[0].t)), 0.25, 0.01, "slow motion on the hit")
	var real_at: Vector3 = lc.player.global_position
	lc._watch_moment()
	assert_true(m.playing and not lc._layer.visible, "the film has the screen to itself")
	assert_true(m._stand_ins.size() >= 2, "you and them")
	for i in 5:
		await get_tree().process_frame
	m.stop()
	assert_true(not m.playing and lc._layer.visible, "closing it gives the results back")
	assert_near(lc.player.global_position.distance_to(real_at), 0.0, 0.5, "nobody real was moved")
	lc.queue_free()
	await get_tree().physics_frame
