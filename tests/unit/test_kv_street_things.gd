extends "res://tests/test_case.gd"
## Cover along the ways of the port (O-4, D-1936).


static func _things(plan: KvLanePlan) -> Array:
	return plan.blocks.filter(KvStreetThings.covers)


func test_nobody_has_to_walk_round_them() -> void:
	var plan := KvLanePlan.make(true)
	var all := _things(plan)
	assert_true(all.size() > 80, str(all.size()))
	var d := KvQuarterPlan.data()
	for b: KvLanePlan.Block in all:
		var r := Rect2(b.lo.x, b.lo.z, b.hi.x - b.lo.x, b.hi.z - b.lo.z)
		for s: Dictionary in d.streets:                       # computers walk half a metre beside the middle
			var free := 0.92 if s.half >= 1.4 else float(s.half)
			var way := Rect2(minf(s.a[0], s.b[0]), minf(s.a[1], s.b[1]), absf(s.a[0] - s.b[0]), absf(s.a[1] - s.b[1]))
			way = way.grow_individual(free, 0, free, 0) if s.a[0] == s.b[0] else way.grow_individual(0, free, 0, free)
			if way.intersects(r):
				assert_true(false, "%s at %s stands in %s" % [b.name, r, s.id])
		for w: Array in d.wakes + d.coats.map(func(c: Array) -> Array: return [c[1], c[2]]):
			if r.grow(0.4).has_point(Vector2(w[0], w[1])):
				assert_true(false, "%s at %s where somebody wakes or a coat hangs" % [b.name, r])
		assert_true(minf(r.size.x, r.size.y) >= 0.55 and b.top(b.lo.x, b.lo.z) - KvQuarterPlan.height(plan, b.lo.x) > 0.75, "thick and high enough")


func test_each_looks_as_big_as_it_is() -> void:
	var plan := KvLanePlan.make(true)
	var seen := {}
	for b: KvLanePlan.Block in _things(plan):
		if seen.has(b.name):
			continue
		seen[b.name] = true
		var s := KvStreetThings.size_of(b)
		for fine: bool in [true, false]:
			var k := KvBuild.new()
			KvStreetThings.draw(k, b.name, Transform3D.IDENTITY, s, 3, fine)
			var box := KvBuild.mesh_of(k.lists()).get_aabb()
			assert_true(box.position.x > -s.x * 0.5 - 0.07 and box.end.x < s.x * 0.5 + 0.07 and box.position.z > -s.z * 0.5 - 0.07 and box.end.z < s.z * 0.5 + 0.07, "%s stands out of its block: %s of %s" % [b.name, box, s])
			assert_true(box.size.x > s.x * 0.88 and box.size.z > s.z * 0.80 and box.end.y > s.y * 0.92 and box.end.y < s.y + 0.09, "%s is smaller than what stops you: %s of %s" % [b.name, box, s])
			assert_true(k.count < (3200 if fine else 700), "%s has %d triangles" % [b.name, k.count])
	assert_eq(seen.size(), 10)
