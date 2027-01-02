extends "res://tests/test_case.gd"
## K-35: crates washed in by the sea.


func _night(seed_: int) -> KvSurviveNight:
	await (Engine.get_main_loop() as SceneTree).process_frame
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = seed_
	(Engine.get_main_loop() as SceneTree).root.add_child(n)
	n._others_go(false)
	return n


func _ticks(k: int) -> void:
	for i in k:
		await (Engine.get_main_loop() as SceneTree).physics_frame


func _end(n: Node) -> void:
	n.queue_free()
	await _ticks(2)


## [level, length] of a rain night, a flood night, a long one, and the last of Kalapur.
func _nights() -> Array:
	return [1, 2, 5, 6, 8, 11, 25].map(func(l: int) -> Array: return [l, float(KvSurvive.of_level(l).minutes) * 60.0])


func test_three_sizes_for_every_seed() -> void:
	var plan := KvLanePlan.make()
	for q: Array in _nights():
		for seed_ in 30:
			var all := KvSeaCrates.plan(q[0], seed_, q[1], plan)
			var sizes := all.map(func(c: Dictionary) -> int: return c.size)
			sizes.sort()
			assert_eq(sizes, [KvCrateShapes.SMALL, KvCrateShapes.MIDDLE, KvCrateShapes.LARGE])
			assert_eq(str(all), str(KvSeaCrates.plan(q[0], seed_, q[1], plan)), "the same on every phone")
			assert_eq(all[0].at_s, 0.0, "one is there from the start")
			assert_true(all[1].at_s > 60.0 and all[1].at_s < all[2].at_s, "then one after the other")
			assert_true(all[2].at_s < q[1] * KvSurvive.BELL, "and before all run to the last shelter")


## The water really stands there when it comes, and nothing of the lane is in its way.
func test_they_land_where_the_water_ends() -> void:
	var plan := KvLanePlan.make()
	for q: Array in _nights():
		for seed_ in 20:
			for c: Dictionary in KvSeaCrates.plan(q[0], seed_, q[1], plan):
				var at: Vector3 = c.where.origin
				if c.at_s > 0.0:
					assert_between(KvSeaCrates.sea(c.at_s, q[0], q[1]) - at.y, 0.08, 0.36, "level %d: it ran aground in shallow water" % q[0])
				var s := KvCrateShapes.SIZES[c.size]
				for b in plan.blocks:
					if b.group != "ground":
						assert_false(b.lo.x < at.x + s.x / 2 and b.hi.x > at.x - s.x / 2 and b.hi.z > at.z - s.z / 2 and b.lo.z < at.z + s.z / 2 + 0.4 and b.lo.y < at.y + 1.0 and b.hi.y > at.y + 0.1, "free of %s" % b.name)
				assert_true(at.z + s.z / 2 < -0.6, "and two can pass beside it")


## What the plan reckons with is the sea that KvFlood really shows.
func test_the_sea_is_the_one_you_see() -> void:
	for q: Array in _nights():
		var f := KvFlood.new()
		f._wet = KvWet.new()
		var now := 0.0
		for i in int(q[1] * KvSurvive.BELL):
			var t := float(i)
			var phase := "search" if t < q[1] * KvSurvive.FIRST else "first" if t < q[1] * KvSurvive.SECOND else "second"
			now = lerpf(now, KvNightKind.sky(q[0], phase, KvSurviveNight.SKY)[5], 1.0 - exp(-1.0 / 5.0))
			for k in 10:
				f.level = move_toward(f.level, now, KvFlood.RISE * 0.1)
			assert_near(f.level, KvSeaCrates.sea(t + 1.0, q[0], q[1]), 0.13, "level %d, second %d" % [q[0], i])
		f._wet.free()
		f.free()


func test_it_comes_without_a_jump() -> void:
	var plan := KvLanePlan.make()
	for q: Array in _nights().slice(1, 3):
		for c: Dictionary in KvSeaCrates.plan(q[0], 5, q[1], plan).slice(1):
			var was := Vector3.INF
			var left := KvSeaCrates.FLOATS_S
			while left > 0.0:
				var at := KvSeaCrates.afloat(c, left, KvSeaCrates.sea(c.at_s - left, q[0], q[1]), 0.0, plan).origin
				assert_true(at.y > KvFlood.ground(plan, at.x, at.z) - 0.02, "never in the ground")
				if was != Vector3.INF:
					assert_true(at.distance_to(was) < 0.16, "%.2f m in a twentieth of a second" % at.distance_to(was))
				was = at
				left -= 0.05
			assert_true(was.distance_to(c.where.origin) < 0.06, "it ends where it will lie")


func test_the_sea_brings_it_and_all_hear_it() -> void:
	var n := await _night(5) as KvSurviveNight
	await _ticks(4)
	var first: Dictionary = n.crates.all.back()
	assert_true(first.sea and first.kind == KvCrateShapes.LARGE)
	var many := n.crates.all.size()
	var heard := []
	n.crates.landed.connect(func(at: Vector3) -> void: heard.append(at))
	var next: Dictionary = n.crates.sea[1]
	n.rules.t = next.at_s - 6.0
	await _ticks(3)
	assert_eq(n.crates._swims.size(), 1, "you see it on the water")
	assert_eq(n.crates._swims.values()[0].find_children("*", "CollisionShape3D", true, false).size(), 0, "and it stops nobody there")
	assert_eq(n.crates.all.size(), many, "nobody can open it yet")
	n.walker.place(next.where.origin + Vector3(0.1, 0.05, 0.1), 0.0)      # somebody stands just there
	n.rules.t = next.at_s + 0.01
	await _ticks(3)
	assert_eq(n.crates.all.size(), many + 1)
	assert_eq(heard.size(), 1)
	assert_false(n.crates._swims.has(1), "it is no picture any more")
	await _ticks(30)
	var d: Dictionary = n.crates.all.back()
	var from: Vector3 = d.where.affine_inverse() * n.walker.body.global_position
	assert_true(absf(from.x) > d.size.x / 2 or absf(from.z) > d.size.z / 2 or from.y > d.size.y - 0.05, "it pushes them aside: %s" % from)
	await _end(n)


func test_a_large_one_is_a_decision() -> void:
	var n := await _night(5) as KvSurviveNight
	await _ticks(4)
	var large: Dictionary = n.crates.all.back()
	var other: Dictionary = n.crates.all.filter(func(d: Dictionary) -> bool: return d.kind != KvCrateShapes.LARGE)[0]
	var hold := func(d: Dictionary) -> float: return n.crates.options(100.0).filter(func(o: Dictionary) -> bool: return o.id == d.id)[0].hold
	assert_near(hold.call(large), hold.call(other) * 1.4, 0.001, "it takes longer")
	assert_near(n.crates.heard(large.at), n.crates.heard(other.at) * 1.3, 0.001, "and is heard farther")
	var o: KvSurvivor = n.others.values()[0]
	for d: Array in [[large, 45.0, true], [other, 45.0, false], [large, 55.0, false]]:
		o.kind = "hunter"
		o.want = ""
		o.foe = ""
		o.body.global_position = d[0].at + Vector3(float(d[1]), 0, 0) * (1.0 if d[0].at.x < 50.0 else -1.0)
		assert_eq(o.hears(d[0].at), d[2], "%d m from a crate of size %d" % [d[1], d[0].kind])
	await _end(n)


## Three kinds of things, all inside the crate, in each size that has room for them.
func test_what_is_in_them() -> void:
	var n := await _night(5) as KvSurviveNight
	await _ticks(4)
	for k in [1, 2]:
		n.rules.t = n.crates.sea[k].at_s + 0.01
		await _ticks(2)
	assert_eq(n.crates.all.filter(func(d: Dictionary) -> bool: return d.sea).size(), 3)
	for d: Dictionary in n.crates.all.duplicate():
		assert_eq(n.crates.holding(d.at), {}, "a shut one shows nothing")
		var coats := n.clothes.hang.size()
		var arms := n.arms.lies.size()
		n.crates.open(d, "me")
		assert_true(d.bandage)
		assert_true(d.arm == "" or n.arms.lies.size() == arms + 1)
		assert_eq(n.clothes.hang.size(), coats + (1 if d.coat != "" else 0))
		assert_true(d.kind != KvCrateShapes.SMALL or d.coat == "" and d.arm != "shotgun", "nothing that has no room")
		var lie := n.arms.lies.slice(arms).map(func(a: Dictionary) -> Node3D: return a.node) + n.clothes.hang.slice(coats).map(func(a: Dictionary) -> Node3D: return a.node) + [d.wrap]
		for thing: Node3D in lie:
			var all := [thing] + thing.find_children("*", "MeshInstance3D", true, false)
			for m: Node in all:
				if m is MeshInstance3D and m.mesh:
					var box: AABB = d.node.global_transform.affine_inverse() * m.global_transform * m.mesh.get_aabb()
					assert_true(box.position.x > -d.size.x / 2 - 0.01 and box.end.x < d.size.x / 2 + 0.01 and box.position.z > -d.size.z / 2 - 0.01 and box.end.z < d.size.z / 2 + 0.01, "%s %s in size %d: %s" % [d.id, m, d.kind, box])
	assert_eq(n.crates.holding(n.crates.all[0].at).id, n.crates.all[0].id)
	await _end(n)


## A phone builds the sea's crates like the others from what the server tells, and doesn't know what is in them.
func test_a_phone_knows_the_place_only() -> void:
	var n := await _night(5) as KvSurviveNight
	await _ticks(4)
	n.rules.follows = true
	n.rules.t = n.crates.sea[1].at_s + 0.01
	await _ticks(2)
	var d: Dictionary = n.crates.all.back()
	assert_true(d.sea)
	assert_eq(d.coat + d.arm, "")
	var again := KvCrates.new()                  # somebody who comes later
	again.plan = n.lane.plan
	again.seed_ = 5
	again.rules = n.rules
	again.arms = n.arms
	again.clothes = n.clothes
	again._set = true
	n.add_child(again)
	for c: Dictionary in n.crates.all:
		var mine := again.put(c.where, RandomNumberGenerator.new())
		assert_eq([mine.id, mine.kind, mine.sea], [c.id, c.kind, c.sea])
	await _ticks(2)
	assert_eq(again.all.size(), n.crates.all.size(), "none comes twice")
	await _end(n)


func test_the_drawings_are_light() -> void:
	for size in 3:
		for sea: bool in [false, true]:
			var m := KvCrateShapes.body(size, sea)
			var lid := KvCrateShapes.lid(size, sea)
			assert_eq(m.get_surface_count() + lid.get_surface_count(), 2, "one drawing each")
			var many := m.surface_get_array_index_len(0) / 3 + lid.surface_get_array_index_len(0) / 3
			assert_true(many < [1400, 4200][int(sea)], "%d triangles, without the straw that only an open one shows" % many)
			assert_near(m.get_aabb().size.y, KvCrateShapes.SIZES[size].y, 0.03)
