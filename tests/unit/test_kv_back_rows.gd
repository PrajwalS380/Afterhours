extends "res://tests/test_case.gd"
## What the big island sees of the lane's neighbours (KvBackRows).


func test_every_neighbour_is_a_house_as_high_as_its_block() -> void:
	KvGroundPlan.wanted = true
	var plan := KvLanePlan.make(true, "boat", "none")
	KvGroundPlan.wanted = true
	var all := KvBackRows.places(plan)
	assert_eq(all.size(), plan.blocks.filter(func(b: KvLanePlan.Block) -> bool: return b.name == "neighbour").size())
	var kinds := {}
	for p: Dictionary in all:
		var b: KvLanePlan.Block = p.block
		kinds[p.id] = true
		assert_near(b.hi.y, p.floor + p.high, 0.01, "as high as it looks")
		var q := KvQuarterLook.plot(p.id)
		var t: Transform3D = p.stands
		var box := AABB(t * Vector3.ZERO, Vector3.ZERO).expand(t * Vector3(q.x1 - q.x0, 0, q.z0 - q.z1))
		assert_near(box.position.x, b.lo.x, 0.02, "its walls stand on the block")
		assert_near(box.end.x, b.hi.x, 0.02)
		assert_near(box.position.z, b.lo.z, 0.02)
		assert_near(box.end.z, b.hi.z, 0.02)
		assert_true(t.basis.determinant() > 0.0, "not mirrored")
		assert_between(t.basis.x.length(), 0.6, 1.45, "%s isn't stretched much" % p.id)
	assert_true(kinds.size() >= 10, "ten kinds of houses, not two: %d" % kinds.size())
	for id: String in kinds:
		assert_true(ResourceLoader.exists(KvQuarterLook.HOUSES + id + "/far.res"), "%s for far away" % id)
