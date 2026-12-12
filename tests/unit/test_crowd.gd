extends "res://tests/test_case.gd"
## City life (SYS-W11): the ambient crowd walks its street, keeps out of the fountain, gives way to players, flees an
## alarm through the exits and comes back later; tier sizes; never solid, never shootable.


func _crowd(count: int, people: Array = []) -> Crowd:
	var c := Crowd.new()
	c.area = Rect2(-10, -22, 20, 44)
	c.exits = [Vector3(0, 0, -24), Vector3(0, 0, 24)]
	c.keep_clear = [[Vector3.ZERO, 2.9]]
	c.browse_spots = [[Vector3(10.3, 0, 5), -PI * 0.5]]
	c.avoid = func() -> Array: return people
	add_child(c)
	c.populate(7, count)
	return c


func _run(c: Crowd, seconds: float) -> void:
	for i in int(seconds * 30.0):
		c._process(1.0 / 30.0)


func test_tier_sizes_grow() -> void:
	assert_true(Crowd.COUNT[0] < Crowd.COUNT[1] and Crowd.COUNT[1] < Crowd.COUNT[2])


func test_walks_and_keeps_out_of_the_fountain() -> void:
	var c := _crowd(12)
	var start: Array = c.walkers.map(func(w): return (w.human as Node3D).global_position)
	var moved := 0
	for t in 60:
		_run(c, 1.0)
		for w: Dictionary in c.walkers:
			var p: Vector3 = (w.human as Node3D).global_position
			assert_true(Vector2(p.x, p.z).length() > 2.9 - 0.35, "kept out of the fountain: %s" % p)
	for i in c.walkers.size():
		if (c.walkers[i].human as Node3D).global_position.distance_to(start[i]) > 2.0:
			moved += 1
	assert_true(moved >= 8, "people walk about (%d of 12)" % moved)
	c.free()


func test_nobody_is_solid_or_shootable() -> void:
	var c := _crowd(4)
	assert_eq(c.find_children("*", "CollisionObject3D", true, false).size(), 0, "no bodies, no hitboxes")
	c.free()


func test_gives_way_to_a_player() -> void:
	var me := [Vector3(0, 0, -10)]
	var c := _crowd(1, me)
	var w: Dictionary = c.walkers[0]
	var h: Node3D = w.human
	h.global_position = Vector3(0, 0, -16)
	w.target = Vector3(0, 0, -4)
	w.state = "walk"
	var closest := INF
	for i in 300:
		c._process(1.0 / 30.0)
		closest = minf(closest, h.global_position.distance_to(me[0]))
	assert_true(closest > 0.5, "never walks into the player (closest %.2f m)" % closest)
	c.free()


func test_alarm_sends_people_out_and_they_come_back() -> void:
	var c := _crowd(10)
	var n := c.alarm(Vector3(0, 0, 8), 100.0)
	assert_eq(n, 10, "everyone heard it")
	_run(c, 15.0)
	var gone := c.walkers.filter(func(w): return not (w.human as Node3D).visible).size()
	assert_eq(gone, 10, "all ran out of the street")
	_run(c, 45.0)
	var back := c.walkers.filter(func(w): return (w.human as Node3D).visible).size()
	assert_eq(back, 10, "and came back")
	c.free()
