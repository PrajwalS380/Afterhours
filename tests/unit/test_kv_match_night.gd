extends "res://tests/test_case.gd"
## S-31: a room's match in the real lane: coming back, teams, what is in the hand, nothing kept in the story, and no trace
## of it in the next ordinary night.


func _night(mode: String, more := {}) -> KvSurviveNight:
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	KvSurvivor.far_m = -1.0
	var d := {"mode": mode, "level": 1, "team_size": 1, "rules": {}, "seats": [{"id": "x", "name": "", "team": 0}, {"id": "y", "name": "Ravi", "team": 0}]}
	d.merge(more, true)
	KvMatch.wanted = d
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	return n


func _end(n: KvSurviveNight) -> void:
	KvSurvivor.far_m = 40.0
	n.queue_free()
	await get_tree().process_frame


func _s(seconds: float) -> void:
	for i in int(seconds * 30.0):
		await get_tree().physics_frame


func test_you_come_back_with_another_kit_and_nothing_is_written_down() -> void:
	var n := _night("kv_deathmatch")
	n.others.values().map(func(o: KvSurvivor) -> void: o.process_mode = Node.PROCESS_MODE_DISABLED)
	assert_true(n.room != null)
	assert_true(KvMatch.wanted.is_empty(), "the next night is an ordinary one again")
	assert_eq(n.name_of("p0"), "Ravi")
	var first: String = n.fists.arm
	assert_true(KvGuns.is_gun(first), "a gun from the first moment: " + first)
	await _s(KvMatch.SAFE_S + KvSurviveNight.LYING_S + 0.6)
	var nights: int = int(KvStory.kept().n.nights)
	n.rules.hurt("me", 500.0, "p1", first)
	await _s(0.2)
	assert_eq(n.room.m.points.team1 + n.room.m.points.team0, 1)
	assert_true(n.walker.fallen)
	assert_true(n.room.back_in("me") > 0.0)
	assert_true(n._end <= 0.0, "your night goes on")
	await _s(KvMatch.BACK_S + 0.3)
	assert_eq(n.rules.people.me.state, "up")
	assert_false(n.walker.fallen)
	assert_true(KvGuns.is_gun(n.fists.arm))
	assert_near(n.rules.people.me.life, 100.0, 0.1)
	assert_eq(int(KvStory.kept().n.nights), nights)
	await _end(n)


func test_your_own_team_is_not_hurt_unless_the_rule_says_so() -> void:
	for on: bool in [false, true]:
		var n := _night("kv_deathmatch", {"rules": {"friendly_fire": on}})
		n.others.values().map(func(o: KvSurvivor) -> void: o.process_mode = Node.PROCESS_MODE_DISABLED)
		await _s(KvMatch.SAFE_S + KvSurviveNight.LYING_S + 0.6)
		var mate := ""
		for id: String in n.others:
			if n.room.m.mates("me", id):
				mate = id
		assert_eq(n.name_of(mate) != "", true)
		n.rules.hurt(mate, 10.0, "me", "vesper")
		assert_eq(n.rules.people[mate].life < 100.0, on)
		await _end(n)


func test_the_rules_leave_no_trace_in_the_next_night() -> void:
	var n := _night("kv_ladder", {"rules": {"weather": "snow", "guns": "pistol", "bots_skill": "hard"}})
	assert_true(KvSurvivor.as_level > 0)
	await _end(n)
	assert_eq(KvSurvivor.as_level, 0)
	assert_true(KvArms.only.is_empty())
	assert_true(KvNightKind.tonight.is_empty())
	KvSurviveNight.level = 1
	n = KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	assert_true(n.room == null)
	assert_eq(n.others.size(), 11)
	assert_eq(n.fists.arm, "")
	await _end(n)


func test_the_table_ends_it() -> void:
	var n := _night("kv_ladder")
	await _s(0.3)
	n.room.m._end("me")
	await _s(KvMatchNight.END_S + 0.4)
	assert_true(n.room.tally.shows_table())
	assert_eq(KvMatch.last.winner, "me")
	assert_eq(KvMatch.last.rows.size(), n.rules.people.size())
	KvMatch.last = {}
	await _end(n)
