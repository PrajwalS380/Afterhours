extends "res://tests/test_case.gd"
## The Stopped (K-34): the same on every phone, still until the storm, and nothing but a picture.

const NIGHTS := 40


func _lane() -> KvLane:
	var l := KvLane.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(l)
	return l


func test_every_pose_is_another_one() -> void:
	assert_eq(KvStoppedLook.POSES.size(), 20)
	var ids := {}
	for p in KvStoppedLook.POSES:
		ids[p.id] = true
	assert_eq(ids.size(), 20)
	var t := KvStoppedFigures.facts()
	var img: Image = (load(KvStoppedFigures.PICTURES + "poses.res") as Texture2D).get_image()
	var least := 1e9
	for a in 20:
		for b in a:
			var most := 0.0                                      # how far one bone or hand is from where the other's is
			for x in range(0, img.get_width(), 3):
				var p := Vector3(img.get_pixel(x, a * int(t.rows)).a, img.get_pixel(x + 1, a * int(t.rows)).a, img.get_pixel(x + 2, a * int(t.rows)).a)
				var q := Vector3(img.get_pixel(x, b * int(t.rows)).a, img.get_pixel(x + 1, b * int(t.rows)).a, img.get_pixel(x + 2, b * int(t.rows)).a)
				most = maxf(most, p.distance_to(q))
			least = minf(least, most)
	assert_true(least > 0.15, "the two most alike differ by %.2f m" % least)


func test_the_same_seed_is_the_same_night() -> void:
	var plan := KvLanePlan.make()
	for s in NIGHTS:
		var a := KvStopped.who(s, 12, plan)
		var b := KvStopped.who(s, 12, plan)
		var seen := {}
		for i in 12:
			assert_eq([a[i].i, a[i].at, a[i].yaw, a[i].wakes], [b[i].i, b[i].at, b[i].yaw, b[i].wakes])
			assert_eq(str(KvStopped.way(a[i], 31.7, plan)), str(KvStopped.way(b[i], 31.7, plan)))
			seen[a[i].i] = true
		assert_eq(seen.size(), 12, "nobody stands there twice")
	assert_true(str(KvStopped.who(1, 12, plan).map(func(o): return o.i)) != str(KvStopped.who(2, 12, plan).map(func(o): return o.i)))


func test_they_stand_until_the_storm_and_then_all_walk_up_the_lane() -> void:
	var plan := KvLanePlan.make()
	for s in NIGHTS:
		for o in KvStopped.who(s, 20, plan):
			for t: float in [-400.0, -1.0, 0.0, 0.9]:
				var w := KvStopped.way(o, t, plan)
				assert_eq(w.walks, 0.0)
				assert_eq(Vector2(w.at.x, w.at.z), o.at)
			var was := KvStopped.way(o, 0.0, plan)
			for k in range(1, 2100):
				var w := KvStopped.way(o, k * 0.1, plan)
				var step := Vector2(w.at.x - was.at.x, w.at.z - was.at.z).length()
				assert_true(step < o.pace * 0.1 * 1.16 + 0.004, "never jumps: %.3f" % step)
				assert_true(absf(angle_difference(was.yaw, w.yaw)) < 0.45, "turns, doesn't flip")
				was = w
			assert_true(was.at.x >= o.at.x + 2.9 and was.at.x <= 87.5, "to the last shelter: %.1f → %.1f" % [o.at.x, was.at.x])
			assert_eq(was.walks, 0.0, "and there they stand again")


func test_they_dont_walk_through_each_other() -> void:
	var plan := KvLanePlan.make()
	var least := 9.0
	for s in NIGHTS:
		var all := KvStopped.who(s, 20, plan)
		for t in range(0, 140, 4):
			var at := all.map(func(o: KvStopped.One) -> Vector3: return KvStopped.way(o, t, plan).at)
			for a in 20:
				for b in a:
					least = minf(least, at[a].distance_to(at[b]))
	assert_true(least > 0.7, "%.2f m between the nearest two" % least)


func test_they_stand_on_the_ground_and_in_no_wall() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := _lane()
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var space := lane.get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var c := CylinderShape3D.new()
	c.radius = 0.2
	c.height = 1.2
	body.shape = c
	body.collision_mask = 1
	var bad := {}
	for s in 12:
		for o in KvStopped.who(s, 20, lane.plan):
			for t: float in [0.0, o.wakes + 3.0, o.wakes + 5.0, 40.0, 70.0, 140.0]:
				var at: Vector3 = KvStopped.way(o, t, lane.plan).at
				var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.2, at + Vector3.DOWN, 1)
				var hit := space.intersect_ray(ray)
				if hit.is_empty() or absf(hit.position.y - at.y) > 0.07:
					bad["%.1f %.2f" % [at.x, at.z]] = "ground %.2f" % (hit.position.y - at.y if hit else -9.0)
				body.transform = Transform3D(Basis(), at + Vector3.UP * 1.05)
				if not space.intersect_shape(body, 1).is_empty():
					bad["%.1f %.2f " % [at.x, at.z]] = "in " + str(space.intersect_shape(body, 1)[0].collider.get_path()).right(50)
	assert_true(bad.is_empty(), str(bad).left(900))
	lane.free()


func test_only_a_picture_and_few_real_bodies() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := _lane()
	var s := KvStopped.new()
	s.setup(lane)
	lane.add_child(s)
	s.new_night(3, 12)
	var eye := Vector3(s.people[4].at.x + 1.0, 5.0, 0.0)
	for i in 60:
		s.update(1.0 / 30, -100.0, eye)
	var real := s.people.filter(func(o: KvStopped.One) -> bool: return o.body != null)
	assert_between(real.size(), 1, s.most)
	assert_eq(s.find_children("*", "CollisionObject3D", true, false).size(), 0, "nobody bumps into them")
	var moved: int = real[0].moved
	for i in 30:
		s.update(1.0 / 30, -100.0, eye)
	assert_eq(real[0].moved, moved, "who stands costs nothing")
	assert_eq(real[0].body.air_temperature, 20.0, "no breath to see")
	for i in 5:
		s.update(1.0 / 30, real[0].wakes + 1.0, eye)
	assert_true(real[0].moved > moved, "and then they move")
	var from := Time.get_ticks_usec()
	for i in 200:
		s.update(1.0 / 60, 30.0, Vector3(-60, 5, 0))
	var ms := (Time.get_ticks_usec() - from) / 200000.0
	assert_true(ms < 1.0, "twelve of them far away: %.2f ms" % ms)
	print("STOPPED %.3f ms a picture" % ms)
	lane.free()
