extends "res://tests/test_case.gd"
## A room's match on the game server (S-31): everybody their own seat, the server counts, a phone only shows it.

const FRIENDS := [{"id": "u1", "name": "Asha", "team": 0}, {"id": "u2", "name": "Bina", "team": 1}]


func _host(mode := "kv_deathmatch", rules := {}) -> KvSurviveHost:
	KvSurviveNight.level = 1
	var h := KvSurviveHost.new()
	h.seed_ = 5
	h.match_ = {"mode": mode, "level": 1, "team_size": 6, "rules": rules, "seats": FRIENDS}
	add_child(h)
	return h


func _end(h: Node) -> void:
	KvSurvivor.far_m = 40.0
	KvSurviveNight.level = 1
	h.queue_free()
	await get_tree().process_frame


func _ticks(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _in(h: KvSurviveHost, ticket: String, seat: String) -> KvGuest:
	var g := h.join(77, ticket, seat)
	if g:
		g._heard = true
		g.peer = 0
	return g


func test_everybody_their_own_seat_and_nobody_starts_early() -> void:
	var h := _host()
	assert_true(h.room.waits(), "two phones are still building the place")
	var bot: Vector3 = h.others.p5.at()
	await _ticks(40)
	assert_near(h.room.m.t, 0.0, 0.001, "the clock stands")
	assert_true(h.others.p5.at().distance_to(bot) < 0.3, "and nobody walks")
	var b := _in(h, "tb", "p1")
	assert_eq(b.id, "p1")
	assert_true(h.join(78, "x", "p1") == null, "taken")
	assert_true(h.join(79, "x", "p99") == null, "no such seat")
	assert_true(h.room.waits())
	var a := _in(h, "ta", "p0")
	assert_false(h.room.waits(), "both are here")
	assert_eq([h.rules.people.p0.team, h.rules.people.p1.team], ["team0", "team1"])
	assert_true(h.fists_of("p0").arm != "", "with something in the hand")
	await _ticks(20)
	assert_true(h.room.m.t > 0.1)
	assert_eq(h.join(80, "ta", "p0"), a, "whoever lost the line gets their own body back")
	await _end(h)


func test_the_server_counts_and_stands_you_up() -> void:
	var h := _host()
	var a := _in(h, "ta", "p0")
	_in(h, "tb", "p1")
	await _ticks(3)
	h.rules._safe.clear()
	h.rules.hurt("p0", 400.0, "p1", "vesper")
	await _ticks(2)
	assert_eq(h.room.m.points.team1, 1)
	assert_true(h.rules.people.p0.state != "up")
	assert_eq(h.join(81, "ta", "p0"), a, "out for a moment is not out for good")
	h.room._comes["p0"] = 0.01
	await _ticks(4)
	assert_eq(h.rules.people.p0.state, "up")
	assert_true(h.fists_of("p0").arm != "")
	await _end(h)


func test_a_phone_shows_what_the_server_counted() -> void:
	var h := _host()
	_in(h, "ta", "p0")
	_in(h, "tb", "p1")
	h.room.m.felled("p1", "p0", "vesper")
	var told: Dictionary = bytes_to_var(var_to_bytes(h.room.told_all()))
	var n := KvSurviveNight.new()
	n.rules = KvSurvive.new()
	n.rules.add("me", "x", false)
	n.rules.add("p1", "x", false)
	var f := KvMatchNight.following(n, told)
	var id_of := func(i: int) -> String: return "me" if i == 0 else "p%d" % i
	f.hear_all(told, id_of)
	f.hear(told.score, id_of)
	assert_eq([f.m.teams.me, f.m.teams.p1, f.m.points.team0], ["team0", "team1", 1])
	assert_eq([f.m.all.me.downs, f.m.all.p1.falls], [1, 1])
	assert_eq(n.rules.people.me.team, "team0")
	var end: Dictionary = told.score.duplicate(true)
	end.over = true
	end.winner = "team0"
	f.hear(end, id_of)
	assert_true(f.m.over and f.m.winner == "team0")
	f.free()
	n.free()
	await _end(h)


func test_the_ladder_calls_you_by_your_own_name() -> void:
	assert_eq(KvMatchNight._here("p3", func(i: int) -> String: return "me" if i == 3 else "p%d" % i), "me")
	assert_eq(KvMatchNight._here("team1", func(_i: int) -> String: return "me"), "team1")


func test_only_people_of_the_room_sit_down() -> void:
	var land := KvRoomIsland.new()
	land.match_ = {"mode": "kv_deathmatch", "seats": FRIENDS}
	land.brain = func(what: String, d: Dictionary) -> Dictionary:
		assert_eq(what, "room_kv_who")
		return {"users": [{"good": "u2"}.get(d.tickets[0], "")]}
	assert_eq(await land._seat_for("good"), "p1")
	assert_eq(await land._seat_for("forged"), "")
	land.brain = func(_w: String, _d: Dictionary) -> Dictionary: return {}
	assert_eq(await land._seat_for("good"), "", "a brain that doesn't answer lets nobody in")
	land.brain = Callable()
	assert_eq(await land._seat_for("any"), "p0")
	land._seats["any"] = "p0"
	assert_eq(await land._seat_for("other"), "p1")
	assert_eq(await land._seat_for("any"), "p0", "the same phone, the same seat")
	land.free()
