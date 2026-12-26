extends "res://tests/test_case.gd"
## The rules of a room's match (chapter 66, S-31).


func _of(mode: String, seats := 1, more := {}) -> KvMatch:
	var s := []
	for i in seats:
		s.append({"id": "u%d" % i, "name": "N%d" % i, "team": i % 2})
	var m := KvMatch.of({"mode": mode, "seats": s, "rules": more}, 5)
	for i in m.people(12):
		m.seat("me" if i == 0 else "p%d" % (i - 1), i)
	return m


func test_two_even_teams_first_to_forty() -> void:
	var m := _of("kv_deathmatch", 3)
	assert_eq(m.all.size(), 12, "bots fill up")
	assert_eq(m.teams.values().count("team0"), 6, "even")
	assert_true(m.mates("me", "p1"), "who sat together stays together")
	assert_false(m.may_hurt("me", "p1"), "no friendly fire as usual")
	var foe: String = m.teams.keys().filter(func(w: String) -> bool: return not m.mates("me", w) and w != "me")[0]
	m.felled("p1", "me")
	assert_eq(m.points.team0, 0, "your own people don't count")
	m.felled(foe, foe)
	assert_eq(m.points.team1, 0, "nor does your own tin")
	var ends := [0]
	m.ended.connect(func(_w: String) -> void: ends[0] += 1)
	for i in 45:
		m.felled(foe, "me", "kestrel")
	assert_eq(m.points.team0, 40, "and there it ends")
	assert_eq(ends[0], 1, "once")
	assert_true(m.won("me") and m.won("p1") and not m.won(foe), "the whole team")
	assert_eq(m.table()[0].who, "me")
	assert_eq(m.table()[0].downs, 40)


func test_the_time_ends_it_too() -> void:
	var m := _of("kv_deathmatch", 1, {"length": 0.5})
	assert_eq(m.to(), 20)
	var foe: String = m.teams.keys().filter(func(w: String) -> bool: return m.teams[w] == "team1")[0]
	m.felled("me", foe)
	m.step(301.0)
	assert_eq(m.winner, "team1")


func test_the_ladder() -> void:
	var m := _of("kv_ladder")
	assert_eq(m.all.size(), 10)
	assert_false(m.mates("p0", "p1"), "everybody for themselves")
	assert_eq(m.kit("me", 0), [KvMatch.LADDER[0]])
	m.felled("p0", "me", "winch")
	assert_eq(m.rungs.me, 0, "a tin or another gun doesn't take you up")
	m.felled("p0", "me", KvMatch.LADDER[0])
	assert_eq(m.rungs.me, 0, "two for each rung")
	m.felled("p0", "me", KvMatch.LADDER[0])
	assert_eq(m.rungs.me, 1)
	m.felled("me", "p0", "fist")
	assert_eq(m.rungs.me, 0, "beaten by hand: one down")
	assert_eq(m.rungs.p0, 1)
	m.felled("me", "p0", "fist")
	assert_eq(m.rungs.me, 0, "never below the first")
	for i in KvMatch.LADDER.size() * 2 - 1:
		m.felled("p0", "me", KvMatch.LADDER[m.rungs.me])
	assert_true(m.over and m.won("me"))
	assert_eq(m.table()[0].who, "me")


func test_the_same_lot_for_both_sides() -> void:
	var m := _of("kv_deathmatch")
	assert_eq(m.kit("me", 3), m.kit("p4", 3))
	assert_eq(m.kit("me", 0).size(), 2, "a long one and a short one")
	assert_true(range(6).any(func(i: int) -> bool: return m.kit("me", i) != m.kit("me", 0)), "another one with another life")
	m = _of("kv_deathmatch", 1, {"guns": "sniper"})
	for i in 8:
		assert_true(m.kit("me", i).all(func(g: String) -> bool: return g in KvMatch.KINDS.sniper))
	m = _of("kv_deathmatch", 1, {"guns": "none"})
	assert_true(m.kit("me", 0)[0] in KvMatch.STICKS)
	for g: String in KvMatch.SHORT + KvMatch.LONG:
		assert_true(KvGuns.is_gun(g), g)


func test_rules_out_of_a_message() -> void:
	var r := KvMatch.checked({"damage": 2.0, "length": "long", "guns": true, "nonsense": 1, "friendly_fire": 1})
	assert_eq(r.damage, 2.0)
	assert_eq(r.length, 1)
	assert_eq(r.guns, "all")
	assert_eq(r.friendly_fire, false)
	assert_false(r.has("nonsense"))


func test_the_server_knows_the_same_rules() -> void:
	var ts := FileAccess.get_file_as_string("res://server/src/rooms_kv.ts")
	if ts == "":
		return
	for r: String in KvMatch.RULES:
		if r in ["level", "team_size"]:
			continue
		var said := "%s: { of: %s, all: %s }" % [r, JSON.stringify(KvMatch.RULES[r].of).replace(",", ", "), str(KvMatch.RULES[r].get("all", false))]
		assert_true(ts.contains(said), said)
	for m: String in KvMatch.MODES:
		assert_true(ts.contains("%s: { max: %d, teams: %d" % [m, KvMatch.MODES[m].most, KvMatch.MODES[m].teams]), m)


func test_teams_of_two_fill_up() -> void:
	var m := KvMatch.of({"mode": "kv_survive", "team_size": 2, "seats": [{"team": 0}, {"team": 3}]}, 2)
	for i in 8:
		m.seat("w%d" % i, i)
	assert_eq(m.teams.w0, "team0")
	assert_eq(m.teams.w1, "team3")
	assert_eq(m.teams.w2, "team0", "nobody alone who needn't be")
	for k: String in m.points:
		assert_true(m.teams.values().count(k) <= 2, k)


func _duel(size: int) -> KvMatch:
	var m := KvMatch.of({"mode": "kv_duel", "team_size": size, "seats": [{"id": "x", "name": "", "team": 0}]}, 3)
	assert_eq(m.people(1), size * 2)
	for i in size * 2:
		m.seat("p%d" % i, i)
	return m


func test_a_duel_is_the_best_of_seven_rounds() -> void:
	var m := _duel(2)
	var ends: Array = []
	m.round_over.connect(func(side: String) -> void: ends.append(side))
	var a: Array = m.all.keys().filter(func(w: String) -> bool: return m.teams[w] == "team0")
	var b: Array = m.all.keys().filter(func(w: String) -> bool: return m.teams[w] == "team1")
	assert_eq([a.size(), b.size(), m.to()], [2, 2, 4])
	m.felled(b[0], a[0])
	assert_eq(ends, [], "one of two still stands")
	assert_true(m.sits_out(b[0]) and not m.sits_out(b[1]))
	m.felled(b[1], a[0])
	assert_eq([ends, m.points.team0], [["team0"], 1])
	m.felled(a[0], b[0])
	m.felled(a[1], b[0])
	assert_eq(m.points.team1, 0, "between two rounds nothing counts")
	m.step(KvMatch.BACK_S + 0.1)
	assert_eq(m.kit(a[0], 2), m.kit(b[0], 2), "the same guns for both")
	m.hurt(a[0], b[1], 30.0)
	m.step(KvMatch.ROUND_S + 0.1)
	assert_eq([m.points.team1, ends[-1]], [1, "team1"], "nobody fell: who did more harm has it")
	m.step(KvMatch.BACK_S + 0.1)
	m.step(KvMatch.ROUND_S + 0.1)
	assert_eq([m.points.team0 + m.points.team1, ends[-1], m.over], [2, "", false], "two who only hide: nobody has it")
	for i in 3:
		m.step(KvMatch.BACK_S + 0.1)
		m.felled(b[0], a[0])
		m.felled(b[1], "")
	assert_true(m.over and m.won(a[1]) and not m.won(b[1]))


func test_friends_who_sit_on_one_side_get_somebody_to_fight() -> void:
	var seat := func(t: int) -> Dictionary: return {"id": "x", "name": "", "team": t}
	var m := KvMatch.of({"mode": "kv_duel", "team_size": 1, "rules": {"bots": "off"}, "seats": [seat.call(0), seat.call(0)]}, 3)
	assert_eq([m.seats[0].team, m.seats[1].team, m.team_size], [0, 1, 1])
	m = KvMatch.of({"mode": "kv_duel", "team_size": 1, "seats": [seat.call(0), seat.call(1), seat.call(0)]}, 3)
	assert_eq([m.team_size, m.people(1)], [2, 4], "the computer fills the other side")
	m = KvMatch.of({"mode": "kv_duel", "team_size": 1, "seats": [seat.call(0), seat.call(0)]}, 3)
	assert_eq([m.seats[1].team, m.team_size, m.people(1)], [0, 2, 4], "together against two computers")
	for bots: String in ["off", "fill"]:
		m = KvMatch.of({"mode": "kv_deathmatch", "rules": {"bots": bots}, "seats": [seat.call(1), seat.call(1), seat.call(1)]}, 3)
		assert_eq(m.seats.map(func(s: Dictionary) -> int: return s.team), [1, 1, 0] if bots == "off" else [1, 1, 1])


func test_two_who_hide_for_ever_end_too() -> void:
	var m := _duel(1)
	for i in 4000:
		m.step(1.0)
		if m.over:
			break
	assert_true(m.over)


func test_snipers_and_hardcore() -> void:
	var m := KvMatch.of({"mode": "kv_snipers", "rules": {"guns": "pistol"}}, 3)
	assert_true(m.guns().all(func(g: String) -> bool: return g in KvMatch.KINDS.sniper), "whatever else is asked")
	assert_eq([m.to(), m.two_sides(), m.fights()], [30, true, true])
	var h := KvMatch.of({"mode": "kv_hardcore", "team_size": 4}, 3)
	assert_eq([h.hard(), h.fights(), h.people(12), h.team_size], [true, false, 12, 4])
	for mode: String in KvMatch.MODES:
		assert_true(KvRoomPage.SIGN.has(mode) and mode in KvRoomPage.MODES, mode)
