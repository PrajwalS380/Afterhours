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
