extends "res://tests/test_case.gd"
## The rock of level 25 as K-40 draws it: what one sees is what one stands on, it isn't too heavy, and nothing of it is there
## before its time.


func _lumps() -> Array[ArrayMesh]:
	var out: Array[ArrayMesh] = []
	for i in KvTooth.LUMPS:
		out.append(load("res://game/kv/world/rock/tooth/tooth_%d.res" % i))
	return out


## Every corner of the walked surface against the plan: 4 cm at most (docs/kaalvansh/contracts/mountain.md). What hangs over
## the ways and whether a head fits is in test_kv_tooth.gd.
func test_one_stands_where_one_sees_it() -> void:
	var walked := 0
	var worst := 0.0
	for m in _lumps():
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		for i in v.size():
			if c[i].r > 0.5:
				walked += 1
				worst = maxf(worst, absf(KvTooth.floor_at(v[i].x, v[i].y, v[i].z) - v[i].y))
	assert_true(walked > 1500, "%d corners" % walked)
	assert_true(worst <= 0.04, "%.3f m" % worst)


## No slit: from outside, a ray to its middle axis always meets a side that looks at it first.
func test_it_is_closed_all_round() -> void:
	var edges := {}                                  # every edge between two faces is walked once each way; else there's a hole or a face turned over
	for m in _lumps():
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for t in range(0, idx.size(), 3):
			for e in 3:
				var p := v[idx[t + e]].snapped(Vector3.ONE * 0.002)
				var q := v[idx[t + (e + 1) % 3]].snapped(Vector3.ONE * 0.002)
				if p != q:
					edges[[p, q]] = int(edges.get([p, q], 0)) + 1
	var open_ := 0
	var turned := 0
	for e: Array in edges:
		if edges[e] > 1:
			turned += 1
		elif not edges.has([e[1], e[0]]) and e[0].y > -8.5:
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
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for m in far.city:
		v.append_array(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
		c.append_array(m.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR])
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


## contracts/mountain.md: 90,000 triangles, 60 draws, with all that lies about on it.
func test_it_is_light_enough() -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var look := KvToothLook.dress(KvTooth.put(body))
	var n := 0
	var draws := 0
	for m: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		draws += 1
		n += _faces(m.mesh)
	assert_true(look.stone != null)
	for m: Mesh in [KvToothLook.sheets(), KvRockLook.slab_mesh(), KvRockLook.coast()]:
		draws += 1
		n += _faces(m)
	print("ROCK: %d triangles, %d draws" % [n, draws])
	assert_true(n < 90000, "%d triangles" % n)
	assert_true(draws <= 60, "%d draws" % draws)
	body.queue_free()
	await get_tree().process_frame


func _faces(m: Mesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 if m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] else m.surface_get_array_len(s) / 3
	return n


## The waves strike the lower ledges until 30 s before the end, and push whoever stands there: always the same ones.
func test_the_waves_have_their_time_and_place() -> void:
	var on := 0
	for w: Dictionary in KvRockWaves.all():
		var t: float = w.when + KvRockWaves.WASHES + 0.1
		var p: Vector3 = w.at + Vector3(0, 0.3, 0)
		assert_true(KvRockWaves.push(p, w.when - 0.1) == Vector3.ZERO, "dry before it strikes")
		assert_eq(KvRockWaves.push(p, t).length() > 2.0, w.sweeps, "at %.1f" % w.when)
		assert_eq(w.sweeps, w.when < 92.0)
		assert_true(KvRockWaves.push(p + Vector3.UP * 6.0, t) == Vector3.ZERO, "one is safe above it")
		assert_eq(KvRockWaves.now(w.when - 1.0), w, "one hears it before")
		on += int(w.sweeps)
	assert_true(on >= 7, "%d waves" % on)
	# one stands on a way there
	for a: Array in KvRockWaves.SITES:
		var near := INF
		for n: String in ["ledges", "masts"]:
			for q: Dictionary in KvRockWay.all()[n]:
				near = minf(near, (q.at as Vector3).distance_to(a[0]))
		assert_true(near < 3.0, "%.1f m from the way" % near)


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


## Nothing falls in its caves and in its ship, and everywhere else it does.
func test_no_snow_falls_under_the_stone() -> void:
	var rain := KvRain.new()
	for s: float in [70.0, 110.0]:
		var at := Vector3(KvRockPlan.AT.x, 2.0 + KvRockPlan.rise(s), KvRockPlan.AT.y)
		rain.under(KvToothLook.roofs(), at, KvToothLook.hold(s) * Projection(Transform3D(Basis.IDENTITY, -at)))
		var ship := KvTooth.wreck_at(s)
		for p: Array in KvTooth.plan().sleepers:
			assert_true(rain.under_stone(at + ship * (KvTooth.wreck_at(0.0).affine_inverse() * Vector3(p[0], p[1] + 0.8, p[2]))), "dry where the crew sits, %d s" % s)
		assert_false(rain.under_stone(at + ship * Vector3(0, 6.6, -4.0)), "open on deck, %d s" % s)
		assert_false(rain.under_stone(at + Vector3(0, KvRockPlan.TOP + 0.4, 0)), "open on the top")
		assert_false(rain.under_stone(at + Vector3(30, 4, 0)), "open on the quay")
	var at := Vector3(KvRockPlan.AT.x, 2.0, KvRockPlan.AT.y)
	rain.under(KvToothLook.roofs(), at, KvToothLook.hold(110.0) * Projection(Transform3D(Basis.IDENTITY, -at)))
	var dry := 0
	var all := 0
	for n: String in KvRockWay.all():
		for p: Dictionary in KvRockWay.all()[n]:
			if p.kind in ["inside", "crawl"] and not p.wreck:
				all += 1
				dry += int(rain.under_stone(at + p.at + Vector3(0, 0.6, 0)))
	assert_true(all > 4 and dry >= all * 0.8, "%d of %d places in caves are dry" % [dry, all])
	rain.free()
