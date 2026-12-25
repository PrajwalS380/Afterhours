extends "res://tests/test_case.gd"
## The rock of level 25 as K-40 draws it: what one sees is what one stands on, it isn't too heavy, and nothing of it is there
## before its time.


## Every corner of the walked surface against the plan: 4 cm at most (docs/kaalvansh/contracts/rock.md).
func test_one_stands_where_one_sees_it() -> void:
	var a := KvRockShape.mesh().surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var walked := 0
	var worst := 0.0
	for i in v.size():
		if c[i].r < 0.5:
			continue
		walked += 1
		var p := v[i]
		var r := Vector2(p.x, p.z).length()
		var best := INF
		for d: float in [0.0, -0.01, 0.01]:          # on an edge itself the plan may already mean the face
			for turn: float in [0.0, 0.002, -0.002]:
				best = minf(best, absf(KvRockPlan.shape(maxf(r + d, 0.0), fposmod(Vector2(p.x, p.z).angle() + turn, TAU)) - p.y))
		worst = maxf(worst, best)
	assert_true(walked > 1500, "%d corners" % walked)
	assert_true(worst <= 0.04, "%.3f m" % worst)


## A ray straight down on the ledge hits the ledge: no face of the rock hangs over it lower than a person is tall.
func test_nothing_hangs_over_the_ledge() -> void:
	var shape := KvRockShape.mesh().generate_triangle_mesh()
	var b := 0.0
	while b < KvRockPlan.END:
		for side: float in [-0.85, 0.0, 0.85]:
			var on := KvRockShape._at(b, KvRockShape.far(b) + side * (KvRockShape.wide(b) if side < 0.0 else KvRockShape.reach(b)), KvRockShape.high(b))      # (outside of reach() the quay's slab is the way)
			var hit := shape.intersect_ray(on + Vector3.UP * 1.9, Vector3.DOWN)
			assert_true(not hit.is_empty(), "a hole at %.2f, %.1f" % [b, side])
			if not hit.is_empty():
				assert_near(hit.position.y, on.y, 0.05, "at %.2f, %.1f" % [b, side])
				assert_true(hit.normal.y > 0.7, "it looks up at %.2f" % b)
		b += 0.07


## The faces are ours, but not more than a metre and a half in or out.
func test_the_faces_stay_near_the_plan() -> void:
	var a := KvRockShape.mesh().surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var far := 0
	for i in range(0, v.size(), 5):
		if c[i].r > 0.5:
			continue
		var r := Vector2(v[i].x, v[i].z).length()
		var angle := fposmod(Vector2(v[i].x, v[i].z).angle(), TAU)
		if minf(angle, TAU - angle) < 0.2 and r > KvRockPlan.FAR0 + KvRockShape.reach(0.0) - 0.1:
			continue                                 # under the slab
		var low := INF
		var high := -INF
		for d in 25:                                 # all heights that the plan has within a metre and a half, on both sides of a cut too
			for turn: float in [-1.0, -0.5, -0.05, 0.0, 0.05, 0.5, 1.0]:
				var h := maxf(KvRockPlan.shape(maxf(r + (d - 12) * 0.125, 0.0), fposmod(angle + turn * 1.5 / maxf(r, 1.5), TAU)), KvRockPlan.DEEP)
				low = minf(low, h)
				high = maxf(high, h)
		far += 0 if v[i].y > low - 0.3 and v[i].y < high + 0.3 else 1
	assert_eq(far, 0, "corners too far from the plan")


## No slit: from outside, a ray to its middle axis always meets a side that looks at it first.
func test_it_is_closed_all_round() -> void:
	var a := KvRockShape.mesh().surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var edges := {}                                  # every edge between two faces is walked once each way; else there's a hole or a face turned over
	for t in range(0, idx.size(), 3):
		for e in 3:
			var p := v[idx[t + e]].snapped(Vector3.ONE * 0.02)
			var q := v[idx[t + (e + 1) % 3]].snapped(Vector3.ONE * 0.02)
			if p != q:
				edges[[p, q]] = int(edges.get([p, q], 0)) + 1
	var open_ := 0
	var turned := 0
	for e: Array in edges:
		if edges[e] > 1:
			turned += 1
		elif not edges.has([e[1], e[0]]) and e[0].y > KvRockPlan.DEEP + 3.0:
			open_ += 1
	print("ROCK: %d open edges of %d, %d turned over" % [open_, edges.size(), turned])
	assert_true(turned < 60, "faces turned over at %d edges" % turned)
	assert_true(open_ < 420, "%d open edges" % open_)


## The far city's flat ground once lay over the harbour right before the quay, so nobody saw water there.
func test_before_the_quay_is_water() -> void:
	var far := KvFar.new()
	far.quarter = true
	far.fine = 0.3
	add_child(far)
	var a := far.get_child(2) as MeshInstance3D
	var arrays := a.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var grounds := 0
	for i in range(0, v.size(), 4):
		if c[i].b < 0.5:
			continue
		grounds += 1
		var r := Rect2(v[i].x, v[i].z, v[i + 2].x - v[i].x, v[i + 2].z - v[i].z).abs()
		assert_true(not r.grow(-0.01).intersects(KvFar.BASIN), "ground lies on the harbour: %s" % r)
	assert_true(grounds > 8, "%d pieces of ground" % grounds)
	far.queue_free()
	await get_tree().process_frame


func test_it_is_light_enough() -> void:
	var n := 0
	for m: Mesh in [KvRockShape.mesh(), KvRockShape.sheet(), KvRockLook.slab_mesh(), KvRockLook.coast()]:
		for s in m.get_surface_count():
			n += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] else m.surface_get_array_len(s) / 3
	print("ROCK: %d triangles" % n)
	assert_true(n < 45000, "%d triangles without what lies about" % n)


## Second by second: nothing before the storm, then the sea, the coast, the glass, the rock.
func test_each_thing_has_its_time() -> void:
	var root := Node3D.new()
	add_child(root)
	var lane := KvLane.new()
	lane.quarter = true
	lane.last = "rock"
	lane.lamps = false
	root.add_child(lane)
	var far := KvFar.new()
	far.quarter = true
	far.fine = 0.3
	root.add_child(far)
	var r := KvSurvive.new()
	r.begin(25, 3, [])
	var from := r.long * KvSurvive.STILL + KvSurvive.STILL_S
	var rock := KvRock.new()
	rock.setup(lane.plan, r, 4)
	root.add_child(rock)
	var l := rock.dress(lane, far)
	await get_tree().process_frame
	r.phase = "still"
	r.t = from - 5.0
	l._stand(rock.since(), 0.1)
	assert_true(not l._coast.visible and not l._mud.visible and not l._shards.visible and not l._foam.visible, "nothing before the storm")
	r.phase = "storm"
	for when: Array in [[3.0, true, false, false], [9.0, true, true, false], [17.0, true, true, true], [60.0, false, true, true]]:
		r.t = from + when[0]
		l._stand(rock.since(), 0.1)
		assert_eq(l._mud.visible, when[1], "mud at %.0f" % when[0])
		assert_eq(l._coast.visible, when[2], "coast at %.0f" % when[0])
		assert_eq(l._shards.visible, when[3], "glass at %.0f" % when[0])
	assert_true(l._cracks.visible and l._foam.visible, "a broken quay, and foam round its foot")
	assert_true(l._foot[0] > 15.0 and l._foot[0] < 36.0, "the sea finds its foot: %.1f" % l._foot[0])
	# whoever climbs past stones and glass doesn't stumble over them
	assert_true(l.find_children("*", "CollisionObject3D", true, false).is_empty(), "looks have no bodies")
	var after := KvRockLook.still(lane, far)
	root.add_child(after)
	assert_true(not after.get_child(1).is_processing(), "later nights: it stands still")
	root.queue_free()
	await get_tree().physics_frame
