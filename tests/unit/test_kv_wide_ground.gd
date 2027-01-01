extends "res://tests/test_case.gd"
## The big island's ground (chapter 70, W-1): it fits today's lane and port, it never sticks through their floors, and the sea
## round it brings everybody home.

var g := KvGroundPlan.the()


func _plan() -> KvLanePlan:
	KvGroundPlan.wanted = true
	var p := KvLanePlan.make(true, "boat", "lies")
	KvGroundPlan.wanted = true
	return p


func _top(p: KvLanePlan, x: float, z: float) -> float:
	var best := -INF
	for b in p.blocks:
		if x >= b.lo.x and x <= b.hi.x and z >= b.lo.z and z <= b.hi.z and b.group in ["ground", "quarter ground", "steps"]:
			best = maxf(best, b.top(x, z))
	return best


func test_on_from_level_6() -> void:
	assert_true(KvGroundPlan.wanted)
	assert_true(KvLanePlan.make(true, "boat", "none").wide != null)
	assert_true(KvLanePlan.make(false).wide == null, "the first five nights stay in the lane")


func test_big_enough() -> void:
	var dry := 0
	var worst := 0.0
	for i in range(0, KvGroundPlan.N * KvGroundPlan.N, 7):
		dry += int(g.high[i] > 1.0)
		worst = maxf(worst, g.high[i])
	assert_between(dry * 7 * 4.0, 240000.0, 320000.0, "m2 of dry land, ten times today's")
	assert_between(worst, 32.0, 46.0, "Signal Hill")


func test_never_through_a_floor() -> void:
	var p := _plan()
	var bad := []
	for r: Rect2 in KvGroundPlan.BLOCKS:
		var x := r.position.x + 0.3
		while x < r.end.x:
			var z := r.position.y + 0.3
			while z < r.end.y:
				var top := _top(p, x, z)
				if top > -0.5 and g.level(x, z) > top - 0.01:
					bad.append("%.1f %.1f: %.2f over %.2f" % [x, z, g.level(x, z), top])
				z += 1.9
			x += 1.7
	assert_true(bad.is_empty(), "%d places: %s" % [bad.size(), bad.slice(0, 12)])


func test_no_kerb_where_the_port_and_the_tram_street_end() -> void:
	var p := _plan()
	var worst := 0.0
	var where := ""
	for q: Array in [[106.8, 107.4, 50.0, 226.0], [129.8, 130.6, -17.0, 17.0]]:
		var z: float = q[2]
		while z < q[3]:
			var a := _top(p, q[0], z)
			if a > -1.0 and absf(a - g.level(q[1], z)) > worst:
				worst = absf(a - g.level(q[1], z))
				where = "%.1f %.1f: %.2f and %.2f" % [q[0], z, a, g.level(q[1], z)]
			z += 1.0
	assert_true(worst < 0.25, "a step of %.2f m at %s" % [worst, where])


func test_the_body_is_as_high_as_the_plan() -> void:
	var b := g.body()
	add_child(b)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := b.get_world_3d().direct_space_state
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 60:
		var x := rng.randf_range(-30, 600)
		var z := rng.randf_range(-315, 315)
		var r := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 80, z), Vector3(x, -20, z), 1))
		assert_false(r.is_empty(), "no hole at %.1f %.1f" % [x, z])
		if not r.is_empty():
			assert_near(r.position.y, g.level(x, z), 0.02, "at %.1f %.1f" % [x, z])
	b.queue_free()


func test_the_swell_leads_home() -> void:
	var land := KvShorePlan.land(_plan())
	for a in 24:
		var way := Vector2.from_angle(TAU * a / 24.0)
		var at := Vector2(290, 0)
		var last := at
		for k in 420:
			at += way
			if float(KvShorePlan.out(land, at.x, at.y)[0]) <= 0.0:
				last = at
		at = last + way * 24.0
		if float(KvShorePlan.out(land, at.x, at.y)[0]) > KvShorePlan.FULL:             # else it's a bay
			assert_true(KvShorePlan.carries(land, Vector3(at.x, -0.4, at.y)).length() > 5.0, "out there it carries, from %s" % at)
		for k in 400:
			var v := KvShorePlan.carries(land, Vector3(at.x, -0.4, at.y))
			at += Vector2(v.x, v.z) * 0.1
		assert_true(float(KvShorePlan.out(land, at.x, at.y)[0]) < 9.0, "and one ends near land: %s" % at)
