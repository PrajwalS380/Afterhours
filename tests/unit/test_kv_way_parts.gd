extends "res://tests/test_case.gd"
## Quick ways (LB-10): the same as before, in parts when they are long, and the nets ready before anybody walks.

const Slow := preload("res://tests/fixtures/slow_town_ways.gd")


func _places(g: KvGround) -> Array:
	var out := []
	for t: Dictionary in KvTowns.all():
		for q: Vector2 in KvTowns.gates(t.kind):
			out.append(KvTowns._out(t, q))
	for p: Array in g.places:
		out.append(p[5])
	return out + g.wakes


func test_every_way_through_a_street_is_the_old_one() -> void:
	KvGroundPlan.wanted = true
	var g := KvGround.at_level(6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 10
	var many := 0
	var turns := 0
	for t: Dictionary in KvTowns.all().slice(0, 8):
		var ends: Array = KvTowns.gates(t.kind).map(func(q: Vector2) -> Vector2: return KvTowns._out(t, q))
		for p: Array in g.places:
			if KvTowns.of(p[5].x, -p[5].y) == t:
				ends.append(p[5])
		for i in 8:                              # anywhere, in the middle of a wall too
			ends.append(KvTowns._out(t, KvTowns.KINDS[t.kind].half * Vector2(rng.randf_range(-1, 1), rng.randf_range(-1, 1)) + Vector2(KvTowns.KINDS[t.kind].middle.x, KvTowns.KINDS[t.kind].middle.z)))
		for i in 25:
			var a: Vector2 = ends[rng.randi() % ends.size()]
			var b: Vector2 = ends[rng.randi() % ends.size()]
			var new := KvTowns.way(t, a, b)
			if new != Slow.way(t, a, b):
				assert_eq(new, Slow.way(t, a, b), "%s: from %s to %s" % [t.id, a, b])
				return
			many += 1
			turns += maxi(new.size() - 2, 0)
	assert_eq(many, 200, "ways")
	assert_true(turns > 300, "%d turns in them" % turns)


func test_in_parts_it_is_the_same_way() -> void:
	KvGroundPlan.wanted = true
	var g := KvGround.at_level(6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var places := _places(g)
	var most := 0
	for i in 60:
		var a: Vector2 = places[rng.randi() % places.size()]
		var b: Vector2 = places[rng.randi() % places.size()]
		var book := {}
		var got := [PackedVector2Array()]
		var ticks := 1
		while not g.in_parts(book, func() -> void: got[0] = g.way(a, b)):
			ticks += 1
			await get_tree().physics_frame
			if ticks > 12:
				break
		assert_eq(got[0], g.way(a, b), "from %s to %s" % [a, b])
		most = maxi(most, ticks)
	assert_true(most >= 2 and most <= 6, "the longest took %d ticks" % most)


func test_a_tick_has_an_end_for_everybody_together() -> void:
	KvGroundPlan.wanted = true
	var g := KvGround.at_level(6)
	var t: Dictionary = KvTowns.all()[0]
	var room: Vector2 = g.places.filter(func(p: Array) -> bool: return KvTowns.of(p[5].x, -p[5].y) == t)[0][5]
	var open := {}
	for i in 20:
		open[i] = {}
	var ticks := 0
	await get_tree().physics_frame           # the test before may have used up this one
	while not open.is_empty() and ticks < 90:
		var legs := 0
		for i: int in open.keys():
			var had: int = open[i].size()
			var book: Dictionary = open[i]
			if g.in_parts(book, func() -> void: g.way(Vector2(330 + i, -250), room)):
				open.erase(i)
			legs += book.size() - had
		assert_true(legs >= 1 and legs <= 5, "%d legs in one tick" % legs)
		ticks += 1
		await get_tree().physics_frame
	assert_true(open.is_empty() and ticks > 5, "twenty ways in %d ticks" % ticks)
	print("twenty long ways at once: %d ticks" % ticks)


func test_the_nets_are_begun_with_the_ground() -> void:
	KvGroundPlan.wanted = true
	KvGround._kept.clear()
	for kept: Dictionary in [KvTowns._nets, KvTownFloors._nets]:
		kept.clear()
	KvGround.at_level(6)
	for kind in KvTowns.KINDS.size():
		assert_true(KvTowns._jobs.has(kind) or KvTowns._nets.has(kind), "street %d" % kind)
		for house: String in KvTowns.KINDS[kind].houses:
			assert_true(KvTownFloors._jobs.has(house) or KvTownFloors._nets.has(house), "upstairs in %s" % house)
			assert_true(KvTownFloors.net(house).get_point_count() > 0)
		assert_true(KvTowns.net(kind).region.size.x > 0)
	assert_true(KvTowns._jobs.is_empty() and KvTownFloors._jobs.is_empty(), "every job is collected")


## Once per street, not ten times in the tick of somebody who takes up a gun (it was up to 390 ms).
func test_the_windows_upstairs_are_kept() -> void:
	for kind in KvTowns.KINDS.size():
		var all := []
		for h: String in KvTowns.KINDS[kind].houses:
			for c: Array in KvStreet.ways(KvTowns.KINDS[kind].houses[h]).cover:
				if c[0].y > KvTownFloors.OVER and c[3] == "over" and KvTownFloors.reached(h, c[0]):
					all.append(c)
		assert_eq(KvTownFloors.windows(kind), all, "street %d: the same, in the same order" % kind)
		assert_true(all.size() > 0, "street %d has some" % kind)
		assert_true(is_same(KvTownFloors.windows(kind), KvTownFloors.windows(kind)))
