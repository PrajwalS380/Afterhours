extends "res://tests/test_case.gd"
## Roofs that the gale takes on level 16 (S-16).

var rules: KvSurvive


func _roofs(seed_ := 3) -> KvTinRoofs:
	rules = KvSurvive.new()
	rules.begin(16, seed_, KvShelters.houses(KvGround.at_level(16)))
	var r := KvTinRoofs.new()
	r.setup(KvLanePlan.make(true), rules, seed_)
	add_child(r)
	r.set_physics_process(false)
	return r


func test_every_corner_loses_its_roof_when_it_fails() -> void:
	for s: int in [3, 7, 11]:
		var r := _roofs(s)
		assert_true(r.flights.size() >= 8, "seed %d: %d of 9 fly" % [s, r.flights.size()])
		for f in r.flights:
			if f.id != KvTinRoofs.SHED:
				assert_eq(f.t, rules.shelters[f.id].fails_at, f.id)
				assert_true(KvQuarterPlan.inside(f.to.x, f.to.z).is_empty(), "%s comes down inside a house" % f.id)
		assert_true(KvTinRoofs.ways(r.plan, rules, s) == r.flights, "the server's roofs do the same")
		r.free()


func test_a_roof_never_jumps_and_ends_flat() -> void:
	var r := _roofs()
	for f in r.flights:
		var was := KvTinRoofs.pose(f, f.t - 14.0)
		assert_true(was.origin.distance_to(f.from) < 0.01, "%s lies on its walls" % f.id)
		var t: float = f.t - 14.0
		while t < f.t + f.long + 2.0:
			t += 0.02
			var now := KvTinRoofs.pose(f, t)
			var v := now.origin.distance_to(was.origin) / 0.02
			assert_true(v < 45.0, "%s: %.0f m/s at %.2f" % [f.id, v, t - f.t])
			was = now
		assert_true(was.origin.distance_to(f.to) < 0.05, "%s ends where it should: %.2f m off" % [f.id, was.origin.distance_to(f.to)])
		assert_true(was.basis.y.y > 0.98, "%s lies flat" % f.id)
	r.free()


func test_it_tells_once_and_nothing_to_who_comes_late() -> void:
	var r := _roofs()
	var tore := []
	var fell := []
	r.tore.connect(func(at: Vector3) -> void: tore.append(at))
	r.landed.connect(func(at: Vector3, _w: float) -> void: fell.append(at))
	var f: Dictionary = r.flights[0]
	rules.t = f.t - 5.0
	while rules.t < f.t + f.long + 1.5:
		rules.t += 0.05
		r._physics_process(0.05)
	assert_true(tore.size() >= 1 and tore[0] == f.from)
	assert_true(fell.size() >= 1 and fell[0] == f.to)
	r.free()
	r = _roofs()
	fell.clear()
	r.landed.connect(func(at: Vector3, _w: float) -> void: fell.append(at))
	var node := Node3D.new()
	add_child(node)
	f = r.flights[0]
	r.show_them({f.id: node})
	rules.t = f.t + 200.0
	r._physics_process(0.05)
	assert_eq(fell.size(), 0, "it lies there already")
	assert_true(node.position.distance_to(f.to) < 0.05, "and one sees it there")
	node.free()
	r.free()


func test_who_sees_it_come_knows_where() -> void:
	var r := _roofs()
	var f: Dictionary = r.flights[0]
	rules.t = f.t + 0.3
	assert_false(r.danger(f.to).is_empty())
	assert_true(r.danger(f.to + Vector3(9, 0, 0)).is_empty())
	rules.t = f.t + f.long + 1.0
	assert_true(r.danger(f.to).is_empty(), "it's over")
	r.free()
