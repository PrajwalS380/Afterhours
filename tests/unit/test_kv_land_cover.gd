extends "res://tests/test_case.gd"
## Something to kneel behind on the big island's open land (K-66): it stands on the ground, in nobody's way, and computer players use it.


func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_everything_stands_on_dry_land_outside_the_towns() -> void:
	KvGroundPlan.wanted = true
	var land := KvGroundPlan.the()
	var kinds := {}
	for q: Array in KvLandCover.all():
		kinds[q[0]] = kinds.get(q[0], 0) + 1
		var y := land.level(q[1], q[3])
		assert_true(q[2] > y - 0.45 and q[2] < y + 0.12, "%s at (%.0f, %.0f): %.2f m over the ground" % [q[0], q[1], q[3], q[2] - y])
		assert_true(KvTowns.of(q[1], q[3]).is_empty() and KvGroundPlan.beyond(q[1], q[3]), "%s at (%.0f, %.0f) on open land" % [q[0], q[1], q[3]])
		assert_true(not land.is_free(q[1], q[3]), "ways know of it")
		assert_true(KvLandCover.SKINS.has(q[0]), q[0])
	assert_eq(kinds.get("hut", 0), 1, "one hut with a roof to climb")
	assert_eq(kinds.get("hut low", 0), 3)
	assert_true(kinds.get("salt", 0) > 30, "salt: %s" % kinds)


func test_salt_has_three_sizes_and_neighbours_differ() -> void:
	KvGroundPlan.wanted = true
	var heaps := KvLandCover.all().filter(func(q: Array) -> bool: return q[0] == "salt")
	var by := {}
	for q: Array in heaps:
		by[KvLandCoverLook.kind_of(q)] = by.get(KvLandCoverLook.kind_of(q), 0) + 1
	assert_eq(by.size(), 3, "%s" % by)
	for a: Array in heaps:
		for b: Array in heaps:
			if a != b and Vector2(a[1] - b[1], a[3] - b[3]).length() < 30.0:
				assert_true(absf(a[5] - b[5]) > 0.004 or absf(angle_difference(a[4], b[4])) > 0.03, "twins at %s and %s" % [a, b])


func test_computer_players_know_all_of_it() -> void:
	KvGroundPlan.wanted = true
	var list := KvLandCover.hiding()
	assert_true(list.size() > 300, "%d places" % list.size())
	var low := list.filter(func(t: Array) -> bool: return t[2] >= KvHiding.LOW and t[2] <= KvHiding.HIGH)
	assert_true(low.size() > 200, "%d low ones" % low.size())
	KvGroundPlan.wanted = false
	assert_eq(KvLandCover.hiding().size(), 0, "none without the island")
	assert_eq(KvLandCover.all().size(), 0)
	KvGroundPlan.wanted = true


func test_every_shape_is_light_from_afar() -> void:
	KvGroundPlan.wanted = true
	var kinds := {}
	for q: Array in KvLandCover.all():
		kinds[KvLandCoverLook.kind_of(q)] = true
	for k: String in kinds:
		var fine := KvLandCoverLook.shape(k, true).get_faces().size() / 3
		var plain := KvLandCoverLook.shape(k, false).get_faces().size() / 3
		print("LAND COVER %s: %d triangles near, %d far" % [k, fine, plain])
		assert_true(fine > 150 and fine < 7000, "%s: %d" % [k, fine])
		assert_true(plain < 900, "%s from afar: %d" % [k, plain])


## Shot at in the open between two stones: behind one within 4 s, and shoots back from there.
func test_somebody_shot_at_in_the_open_gets_behind_a_stone() -> void:
	await _tree().process_frame
	var h := KvSurviveHost.new()
	h.level = 6
	h.seed_ = 5
	_tree().root.add_child(h)
	for i in 10:
		await _tree().physics_frame
	assert_true(h.lane.plan.wide != null, "level 6 is on the big island")
	var o: KvSurvivor = h.others.p0
	var foe: KvSurvivor = h.others.p1
	for id: String in h.others:
		var q: KvSurvivor = h.others[id]
		q._think_in = 10000.0
		q.want = ""
		q.trail = []
	var space := o.body.get_world_3d().direct_space_state
	var low := KvLandCover.hiding().filter(func(t: Array) -> bool: return t[2] > 0.85 and t[2] < 1.35 and t[0].get_center().x > 150.0)
	var spot := Vector3.INF
	var from := Vector3.INF
	var eye := Vector3.INF
	for a: Array in low:
		for b: Array in low:
			var p: Vector2 = a[0].get_center()
			var q: Vector2 = b[0].get_center()
			if spot != Vector3.INF or p.distance_to(q) < 8.0 or p.distance_to(q) > 13.0:
				continue
			var m := (p + q) * 0.5
			var side := (q - p).orthogonal().normalized()
			from = Vector3(m.x, h.lane.plan.level(m.x, m.y), m.y)
			var e := m - side * 16.0
			eye = Vector3(e.x, h.lane.plan.level(e.x, e.y) + 1.5, e.y)
			if absf(eye.y - 1.5 - from.y) > 1.0 or space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, from + Vector3.UP * 1.0, 1)).size() > 0:
				continue
			var found := h.hiding().near(space, from, eye, 9.0)
			if not found.is_empty() and found[0] == found[1]:
				spot = found[0]
	assert_true(spot != Vector3.INF, "a place between two stones")
	if spot == Vector3.INF:
		h.queue_free()
		return
	# fifty ask in one tick: with the land's list, and as it was without
	var bare := KvHiding.new(h.lane.plan)
	for who: Array in [["without", bare], ["with", h.hiding()], ["without", bare], ["with", h.hiding()]]:
		var t := Time.get_ticks_usec()
		var many := 0
		for i in 50:
			many += 0 if (who[1] as KvHiding).near(space, from + Vector3(i % 5 * 0.2, 0, i / 5 * 0.2), eye, 9.0).is_empty() else 1
		print("LAND COVER fifty askers %s the land: %d us, %d found something" % [who[0], Time.get_ticks_usec() - t, many])
	o.place(from + Vector3.UP * 0.05, 0.0)
	foe.place(eye - Vector3.UP * 1.45, 0.0)
	h.pick_up(h.arms.put("kestrel", Transform3D(Basis.IDENTITY, o.at())), "p0")
	o.kind = "hunter"
	o.want = "person"
	o.goal = "p1"
	var there := -1
	var shots := [0]
	o.shot_at.connect(func(_k: String) -> void: shots[0] += 1)
	for i in 420:
		await _tree().physics_frame
		foe.held_s = 1.0
		h.rules.people.p1.life = 100.0
		h.rules.people.p0.life = 100.0
		if i % 60 == 0:
			o._came = 0.0
			o._cover_s = minf(o._cover_s, 5.0)
		if there < 0 and o._cover != Vector3.INF and o.at().distance_to(o._cover) < 0.45:
			there = i
			shots[0] = 0
	assert_true(there >= 0 and there <= 120, "behind a stone after %.1f s" % (there / 30.0))
	assert_true(shots[0] > 0, "and shoots back from there: %d shots" % shots[0])
	h.queue_free()
	await _tree().process_frame


## ground.py reckons with the stones' real shapes: the same numbers as the game's.
func test_the_maker_of_the_ground_knows_the_stones() -> void:
	var told: Array = JSON.parse_string(FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://tools/kv/island/hulls.json")))
	for i in KvGrowth.SHAPES:
		var real := KvGrowth._hull(i)
		assert_eq(told[i].size(), real.size())
		for k in real.size():
			assert_near(real[k].distance_to(Vector3(told[i][k][0], told[i][k][1], told[i][k][2])), 0.0, 0.003, "stone %d: run kv_open_dump and write its hulls into tools/kv/island/hulls.json" % i)
	KvGroundPlan.wanted = true
	var high := 0
	var all := 0
	for k in KvGrowth.all().size():
		var q: Array = KvGrowth.all()[k]
		if int(q[0]) == KvGrowth.KNEE:
			all += 1
			var w := KvGrowth.placed(q)
			var top := -INF
			for v in KvGrowth._hull(k % KvGrowth.SHAPES):
				top = maxf(top, (w * v).y)
			if top - KvGroundPlan.the().level(q[1], q[3]) > 0.85:
				high += 1
	assert_true(high > all * 0.95, "%d of %d kneel-high stones hide somebody who kneels" % [high, all])
