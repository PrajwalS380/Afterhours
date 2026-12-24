extends "res://tests/test_case.gd"
## The rules of a night (chapter 58, S-01).

const HOUSES := [["corner", 6], ["room", 14], ["strong", 5]]


func _night(level: int, seed_: int) -> KvSurvive:
	var n := KvSurvive.new()
	var h := []
	for k: Array in HOUSES:
		for i in k[1]:
			h.append({"id": "%s%d" % [k[0], i], "kind": k[0]})
	n.begin(level, seed_, h)
	return n


func test_the_times_of_chapter_58() -> void:
	var n := _night(100, 1)
	assert_eq(n.long, 1200.0)
	var at := {}
	var me: WeakRef = weakref(n)               # a listener that holds the night would keep it for ever
	n.wave.connect(func(w: String) -> void: at[w] = me.get_ref().t)
	n.add("a")
	while n.phase != "closed":
		n.step(0.5)
	assert_near(at.first, 240.0, 0.6)
	assert_near(at.second, 540.0, 0.6)
	assert_near(at.bell, 720.0, 0.6)
	assert_near(at.still, 840.0, 0.6)
	assert_near(at.storm, 857.0, 0.6)
	assert_near(at.closed, 1200.0, 0.6)


func test_no_shelter_fails_without_three_signs() -> void:
	for s in 40:
		var n := _night([1, 5, 25, 300][s % 4], s)
		var signs := {}
		var fell := []
		var me: WeakRef = weakref(n)
		n.sign_of.connect(func(id: String, nth: int) -> void: signs[id] = signs.get(id, []) + [[nth, me.get_ref().t]])
		n.failed.connect(func(id: String) -> void: fell.append([id, me.get_ref().t]))
		n.add("a")
		while n.phase != "closed":
			n.step(0.5)
		for f: Array in fell:
			assert_eq(signs[f[0]].size(), 3, f[0])
			assert_true(f[1] - signs[f[0]][0][1] > 58.0, "%s: only %.0f s" % [f[0], f[1] - signs[f[0]][0][1]])
		assert_eq(fell.size(), 6 + 10 + 6 if KvNightKind.has(n.level, "gale") else 6 + 6 + 9, "corners, a third (half in a gale), two thirds of the rest")
		assert_true(n.shelters.values().any(func(x: KvSurvive.Shelter) -> bool: return x.stands and x.kind == "strong"))


func test_the_cold_takes_200_seconds() -> void:
	var n := _night(100, 2)
	var a := n.add("a", "two")
	n.add("b", "two")
	a.warmth = 0.0
	var s := 0.0
	while a.state == "up":
		n.step(0.1)
		s += 0.1
	assert_near(s, 200.0, 0.5)
	assert_eq(a.state, "down", "a friend is still there")
	for i in 61:
		n.lift("a", 0.1)
	assert_eq(a.state, "up")
	assert_eq(a.life, KvSurvive.LIFTED_LIFE)
	n.hurt("a", 1000.0)
	for i in 61:
		n.step(1.0)
	assert_eq(a.state, "out")


func test_who_is_alone_is_out_at_once() -> void:
	var n := _night(100, 2)
	n.add("a")
	n.add("b")
	n.hurt("a", 200.0)
	assert_eq(n.people.a.state, "out")
	n.hurt("b", NAN)
	assert_eq(n.people.b.life, 100.0)


func test_the_last_one_out_always_gets_in() -> void:
	var n := _night(1, 3)
	for i in 12:
		n.add("p%d" % i)
	assert_false(n.enter("p0"), "not before the storm")
	while n.phase != "storm":
		n.step(0.5)
	for i in 7:
		assert_true(n.enter("p%d" % i))
	assert_false(n.enter("p7"), "one place is kept")
	for i in range(8, 12):
		n.hurt("p%d" % i, 500.0)
	assert_true(n.enter("p7"), "the last one alive out there")
	assert_eq(n.winner, "p7")
	n.step(0.5)
	assert_eq(n.phase, "closed")
	assert_true(n.goes_up("p7") and n.goes_up("p0"))
	assert_false(n.goes_up("p9"))


func test_half_a_team_saves_all() -> void:
	var n := _night(100, 4)
	for i in 4:
		n.add("a%d" % i, "a")
	for i in 3:
		n.add("b%d" % i, "b")
	while n.phase != "storm":
		n.step(1.0)
	n.enter("a0")
	n.enter("a1")
	n.enter("b0")
	n.hurt("a3", 200.0)
	assert_eq(n.people.a3.state, "down", "friends are still there")
	while n.phase != "closed":
		n.step(1.0)
	assert_true(n.goes_up("a3"))
	assert_false(n.goes_up("b1"), "one of three isn't half")


## A hundred nights with people who do anything at any time: the promises hold.
func test_a_hundred_nights() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var from := Time.get_ticks_msec()
	for k in 100:
		var lv: int = [1, 2, 3, 5, 10, 24, 25, 400][k % 8]
		var n := _night(lv, k)
		var l := KvSurvive.of_level(lv)
		for i in int(l.people):
			n.add("p%d" % i, "t%d" % (i / [1, 2, 4][k % 3]), i > 0)
		while n.phase != "closed":
			n.step(2.0)
			for i in 3:
				var id := "p%d" % rng.randi_range(0, int(l.people) - 1)
				match rng.randi_range(0, 3):
					0: n.hurt(id, rng.randf_range(5, 60) if n.phase != "search" else 0.0)
					1: n.lift(id, 6.0)
					2: n.people[id].warmth = rng.randf_range(0, 60)
					3: n.enter(id)
			assert_true(n.taken <= n.places)
		var inside := n.people.values().filter(func(p: KvSurvive.Person) -> bool: return p.state == "in").size()
		assert_eq(inside, n.taken)
		assert_true(n.people.values().all(func(p: KvSurvive.Person) -> bool: return p.state in ["in", "out"]), "nobody is forgotten")
		assert_eq(n.winner != "", inside > 0)
	assert_true(Time.get_ticks_msec() - from < 60000)


func test_the_levels_are_the_plan() -> void:
	assert_eq(KvSurvive.of_level(1).people, 12.0)
	assert_eq(KvSurvive.of_level(1).places, 8.0)
	assert_eq(KvSurvive.of_level(720).level, 720.0)
