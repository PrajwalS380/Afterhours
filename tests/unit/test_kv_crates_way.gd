extends "res://tests/test_case.gd"
## No crate bars a way (D-2028): one stood right behind a door of the first lane, and nine people of one night were stuck before it.


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	b.position = at
	add_child(b)
	return b


func test_a_doorway_stays_free() -> void:
	var all: Array = [_wall(Vector3(-2.5, 1.5, 300), Vector3(4, 3, 0.2)), _wall(Vector3(2.5, 1.5, 300), Vector3(4, 3, 0.2))]      # a door of 1 m between them
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := (get_tree().root as Window).world_3d.direct_space_state
	var size := Vector3(1.16, 0.54, 0.6)
	assert_true(KvCrates.bars(space, Transform3D(Basis.IDENTITY, Vector3(0, 0, 300.5)), size), "right behind the door")
	assert_true(KvCrates.bars(space, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0.1, 0, 300.3)), size), "turned, in the door")
	assert_false(KvCrates.bars(space, Transform3D(Basis.IDENTITY, Vector3(2.4, 0, 300.45)), size), "beside it, at the wall")
	assert_false(KvCrates.bars(space, Transform3D(Basis.IDENTITY, Vector3(0, 0, 303)), size), "in the open")
	for b: Node in all:
		b.free()


func test_no_crate_of_a_night_bars_a_way() -> void:
	KvGroundPlan.wanted = true
	KvSurviveNight.level = 6
	for s in [3, 4]:
		var n := KvSurviveNight.new()
		n.seed_ = s
		add_child(n)
		for i in 4:
			await get_tree().physics_frame
		var bad := []
		for c: Dictionary in n.crates.all:
			var own: Array[RID] = []
			for x in n.crates.get_children():
				if x is StaticBody3D and x.global_position.distance_to(c.where.origin) < 0.02:
					own.append(x.get_rid())
			if KvCrates.bars(n.get_world_3d().direct_space_state, c.where, KvCrateShapes.SIZES[c.kind], own):
				bad.append(c.where.origin)
		assert_true(n.crates.all.size() >= 35, "%d crates" % n.crates.all.size())
		assert_eq(bad, [], "seed %d" % s)
		n.queue_free()
		for i in 3:
			await get_tree().physics_frame
	KvSurviveNight.level = 1


## They fell off the stairs of a house: what comes next lies a storey over them, and they plan anew from where they are (D-2028).
func test_who_lost_the_stairs_plans_anew() -> void:
	KvGroundPlan.wanted = true
	KvSurviveNight.level = 6
	var n := KvSurviveNight.new()
	n.seed_ = 3
	add_child(n)
	for i in 4:
		await get_tree().physics_frame
	var o: KvSurvivor = n.others.values()[0]
	o.place(Vector3(284.5, 7.4, 174.2), 0.0)
	await get_tree().physics_frame
	o.want = "look"
	o._place = Vector2(282.0, -177.2)
	o._place_y = 15.4
	o.trail = [{"p": Vector3(284.45, 11.4, 172.6), "yaw": 0.0, "do": ""}, {"p": Vector3(282.05, 15.4, 177.2), "yaw": 0.0, "do": ""}]
	o.next = 0
	for i in 30:
		o._lost_the_stairs(1.0 / 30.0)
	assert_true(o.trail.size() > 4, "a new way, by the stairs: %d steps" % o.trail.size())
	assert_true(absf(o.trail[0].p.y - o.at().y) < 1.2, "and it begins on this floor: %.1f, they stand at %.1f" % [o.trail[0].p.y, o.at().y])
	n.queue_free()
	for i in 3:
		await get_tree().physics_frame
	KvSurviveNight.level = 1


## Every place in a shelter of the lane or of a street is one where a body can stand, no two are the same (D-2028).
func test_places_in_shelters_are_places() -> void:
	KvGroundPlan.wanted = true
	KvSurviveNight.level = 6
	var n := KvSurviveNight.new()
	n.seed_ = 3
	add_child(n)
	for i in 4:
		await get_tree().physics_frame
	var bad := []
	var few := []
	for p: Array in n.ground.places:
		var all: Array = n._places_of(p[0])
		if all.size() < p[2]:
			few.append("%s %d of %d" % [p[0], all.size(), p[2]])
		for q: Vector2 in all:
			if KvRooms.open(p[5]) and not KvRooms.open(q):
				bad.append("%s %s" % [p[0], q])
	assert_eq(bad, [])
	assert_eq(few, [], "room for as many as it holds")
	n.queue_free()
	for i in 3:
		await get_tree().physics_frame
	KvSurviveNight.level = 1
