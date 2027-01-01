extends "res://tests/test_case.gd"
## O-4: something to kneel behind, everywhere, and nothing that stands in anybody's way.


func _solid(plan: KvLanePlan) -> Array:
	return plan.blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.group == "cover")


func test_every_thing_is_solid_and_stands_on_the_ground() -> void:
	for q: bool in [false, true]:
		var plan := KvLanePlan.make(q)
		var cover := _solid(plan)
		assert_eq(cover.size(), KvCoverPlan.places(q).size(), "one body each")
		assert_true(cover.size() > 60, "%d things" % cover.size())
		var ground := plan.blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.group != "cover" and b.hi.x - b.lo.x > 0.3)
		var bad := []
		for b: KvLanePlan.Block in cover:
			var m := (b.lo + b.hi) / 2.0
			var under := -9.0
			for g: KvLanePlan.Block in ground:
				if m.x > g.lo.x and m.x < g.hi.x and m.z > g.lo.z and m.z < g.hi.z:
					var y := g.top(m.x, m.z)
					if y < b.hi.y and y > under:
						under = y
			if plan.wide and KvGroundPlan.beyond(m.x, m.z):          # out there the ground is no block
				under = maxf(under, plan.wide.level(m.x, m.z)) if KvTowns.of(m.x, m.z).is_empty() else plan.level(m.x, m.z)
			var high := b.hi.y - under
			if high < 0.88 or high > 1.75 or b.lo.y > under + 0.45:
				bad.append([b.name, m, high])
		assert_eq(bad.size(), 0, "too high, too low or in the air: %s" % [bad.slice(0, 4)])


func test_nothing_stands_where_people_wake_or_walk() -> void:
	for q: bool in [false, true]:
		var plan := KvLanePlan.make(q)
		var g := KvGround.of(q)
		var bad := []
		for b: KvLanePlan.Block in _solid(plan):
			var box := Rect2(b.lo.x, -b.hi.z, b.hi.x - b.lo.x, b.hi.z - b.lo.z)
			for w: Vector2 in g.wakes:
				if box.grow(0.6).has_point(w):
					bad.append(["wakes", w, b.name])
			for s: Array in g.streets:
				for i in 60:
					if box.grow(0.45).has_point((s[0] as Vector2).lerp(s[1], i / 59.0)):
						bad.append(["street", s[0], b.name, b.lo])
						break
		assert_eq(bad.size(), 0, "in the way: %s" % [bad.slice(0, 4)])


func test_kinds_are_mixed_and_none_is_a_box() -> void:
	var kinds := {}
	for p: Dictionary in KvCoverPlan.places(true):
		kinds[p.kind] = kinds.get(p.kind, 0) + 1
	assert_eq(kinds.size(), 5)
	for k: String in kinds:
		assert_true(kinds[k] >= 8, "%s: %d" % [k, kinds[k]])
	for k: String in KvCoverThings.KINDS:
		var fine := KvCoverThings.shape(k, true).get_faces().size() / 3
		var plain := KvCoverThings.shape(k, false).get_faces().size() / 3
		assert_true(fine > 1500 and fine < 7000, "%s near: %d" % [k, fine])
		assert_true(plain < 950, "%s far: %d" % [k, plain])


func test_what_one_sees_is_as_big_as_what_stops_a_bullet() -> void:
	for k: String in KvCoverThings.KINDS:
		var box := KvCoverThings.shape(k, true).get_aabb()
		var size: Vector3 = KvCoverPlan.SIZES["boat" if k == "boat over" else k][0]
		assert_true(absf(box.size.x - size.x) < 0.35, "%s long: %.2f, %.2f" % [k, box.size.x, size.x])
		assert_true(absf(box.end.y - size.y) < 0.35, "%s high: %.2f, %.2f" % [k, box.end.y, size.y])


func test_only_the_near_ones_are_fine() -> void:
	var t := KvCoverThings.new()
	t.set_meta("draw", true)
	t.setup(true)
	var p: Dictionary = KvCoverPlan.places(true)[0]
	t.look_from(p.at + Vector3(1, 1.6, 1))
	var fine := 0
	var all := 0
	for x in t.drawn:
		all += int(x.visible)
		fine += int(x.visible and KvCoverThings.KINDS.any(func(k: String) -> bool: return x.multimesh.mesh == KvCoverThings.shape(k, true)))
	assert_true(fine > 0 and fine < 16, "%d near by" % fine)
	assert_true(all < KvCoverPlan.places(true).size(), "the farthest rest")
	t.free()
