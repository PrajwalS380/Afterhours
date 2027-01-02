extends "res://tests/test_case.gd"
## The picture from behind (D-1871): far enough to see who is around you, never into a wall, and your ears stay with you.


func _eye() -> KvEye:
	var e := KvEye.new()
	add_child(e)
	e.make_current()
	return e


func _look(e: KvEye, s := 2.0) -> void:
	for i in int(s * 30.0):
		e.follow(Vector3.ZERO, Vector3(0, 1.62, 0), 0.0, 0.0, 1.0 / 30.0)


func test_you_take_a_third_of_the_picture() -> void:
	var e := _eye()
	await get_tree().physics_frame
	_look(e)
	var tall := 1.75 / (2.0 * tan(deg_to_rad(e.fov) * 0.5) * e.global_position.length())
	assert_true(tall > 0.28 and tall < 0.42, "%.2f of the height" % tall)
	assert_true(e.global_position.y > 1.9, "over your head: %.2f" % e.global_position.y)
	e.fight = 1.0
	_look(e)
	var near := Vector2(e.global_position.x, e.global_position.z).length()
	assert_true(near > 2.9 and near < 3.7, "a little nearer in a fight, not at your neck: %.2f" % near)
	e.queue_free()


func test_a_wall_behind_you_brings_it_in() -> void:
	var wall := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(8, 6, 0.3)
	c.shape = b
	wall.add_child(c)
	wall.position = Vector3(0, 2, 2.0)
	add_child(wall)
	var e := _eye()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_look(e)
	assert_true(e.global_position.z < 1.75, "in front of the wall: %.2f" % e.global_position.z)
	assert_true(e.fov > e.fov_behind + 4.0, "a wider lens instead, to see your body: %.1f" % e.fov)
	e.aim = 1.0
	_look(e)
	assert_true(absf(e.fov - e.lens) < 1.0, "not over the sights: %.1f" % e.fov)
	wall.queue_free()
	e.queue_free()


func test_you_hear_from_where_you_stand() -> void:
	var e := _eye()
	await get_tree().physics_frame
	_look(e)
	var l: AudioListener3D = e.find_children("*", "AudioListener3D", true, false)[0]
	assert_true(l.is_current(), "it listens")
	assert_true(l.global_position.distance_to(Vector3(0, 1.62, 0)) < 0.02, "at your head: %s" % l.global_position)
	e.queue_free()


## Running past a wall: the picture comes in before the wall is there, not at once when it is (D-1952).
func test_it_comes_in_softly_beside_a_wall() -> void:
	var e := KvEye.new()
	add_child(e)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(6, 4, 0.4)
	wall.add_child(shape)
	add_child(wall)
	wall.global_position = Vector3(5.0, 1.5, 1.6)
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).physics_frame
	var last := 0.0
	var v := 0.0
	var jerk := 0.0
	var nearest := 9.0
	for i in 150:
		var at := Vector3(-3.0 + 4.5 * i / 60.0, 0, 0)
		e.follow(at, at + Vector3.UP * 1.6, 0.0, 0.0, 1.0 / 60.0)
		var far := e.global_position.z
		if i > 2:
			jerk = maxf(jerk, absf(far - last - v))
		v = far - last if i > 1 else 0.0
		last = far
		if at.x > 3.0:
			nearest = minf(nearest, far)
	assert_true(jerk < 0.13, "%.2f m change of its speed in one picture" % jerk)
	assert_true(nearest < 1.5, "in the end it stands before the wall: %.2f m" % nearest)
	wall.free()
	e.free()


## In a house it stands over your shoulder and not at the far wall (chapter 71), and it comes in softly.
func test_in_a_house_it_stands_nearer() -> void:
	var e := _eye()
	var ceiling := _thing(Vector3(20, 0.2, 20), Vector3(0, 3.5, 0))
	await get_tree().physics_frame
	_look(e)
	var out := Vector2(e.global_position.x, e.global_position.z).length()
	e.room = 1.0
	var most := 0.0
	var was := e.global_position
	for i in 75:
		e.follow(Vector3.ZERO, Vector3(0, 1.62, 0), 0.0, 0.0, 1.0 / 30.0)
		most = maxf(most, e.global_position.distance_to(was) * 30.0)
		was = e.global_position
	var near := Vector2(e.global_position.x, e.global_position.z).length()
	assert_true(out > 3.9 and near > 2.0 and near < 2.6, "%.2f m outside, %.2f m inside" % [out, near])
	assert_true(most < 5.0, "softly: %.1f m/s" % most)
	ceiling.free()
	e.queue_free()


## The owner looks at the legs all the time: from head to foot one is in the picture walking, running, firing and in a hall (D-2009).
func test_head_and_feet_are_in_the_picture() -> void:
	for c: Array in [["walks", 0.0, false, 0.0], ["runs", 1.0, false, 0.0], ["fires", 0.0, true, 0.0], ["runs in a hall", 1.0, false, 1.0], ["fires in a hall", 0.0, true, 1.0]]:
		var e := _eye()
		await get_tree().physics_frame
		e.pitch = -0.13
		e.rush = c[1]
		e.pointing = c[2]
		e.room = c[3]
		for i in 120:
			e.follow(Vector3.ZERO, Vector3(0, 1.62, 0), 0.0, 0.0, 1.0 / 30.0)
		for p: Vector3 in [Vector3(0, 0.02, 0), Vector3(0, 1.78, 0)]:
			var q := e.global_transform.affine_inverse() * p
			var up := rad_to_deg(atan2(absf(q.y), -q.z))
			assert_true(up < e.fov * 0.5, "%s: %.2f m high lies %.0f degrees from the middle, the picture ends at %.0f" % [c[0], p.y, up, e.fov * 0.5])
		e.queue_free()


## Down the stairs of a hall with something close behind: the picture comes near, and lower, so the head stays in its middle (D-2013).
func test_down_the_stairs_the_head_stays_in_the_middle() -> void:
	var wall := _thing(Vector3(6, 8, 0.4), Vector3(0, 2, 1.5))
	var e := _eye()
	await get_tree().physics_frame
	e.pitch = deg_to_rad(-26.0)
	e.room = 1.0
	for i in 150:
		e.sunk = 0.33 + 0.06 * sin(i * 0.63)      # the body goes up and down with each tread
		var was := e.global_position.y
		e.follow(Vector3.ZERO, Vector3(0, 1.62 - e.sunk, 0), 0.0, 0.0, 1.0 / 30.0)
		if i > 90:
			assert_true(absf(e.global_position.y - was) * 30.0 < 0.15, "the treads aren't felt: %.2f m/s" % (absf(e.global_position.y - was) * 30.0))
	var q := e.global_transform.affine_inverse() * Vector3(0, 1.29, 0)
	var down := rad_to_deg(atan2(-q.y, -q.z)) / e.fov
	assert_true(absf(down) < 0.25, "the head is %.2f pictures below the middle" % down)
	wall.free()
	e.queue_free()


func _thing(size: Vector3, at: Vector3) -> StaticBody3D:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	c.shape = b
	s.add_child(c)
	s.position = at
	add_child(s)
	return s


## Running past a post: it never fills the picture. A wall beside you never opens (D-1992).
func test_a_post_before_the_lens_is_left_out_and_a_wall_is_not() -> void:
	var e := _eye()
	await get_tree().physics_frame
	_look(e)
	assert_near(e.near, KvEye.PLAIN_NEAR, 0.001)
	var at := e.global_position
	for what: Array in [[Vector3(0.10, 5, 0.10), Vector3(at.x, 2.5, at.z - 0.5), true], [Vector3(0.3, 5, 6), Vector3(at.x + 0.36, 2.5, at.z - 1.0), false]]:
		var t := _thing(what[0], what[1])
		await get_tree().physics_frame
		await get_tree().physics_frame
		e.follow(Vector3.ZERO, Vector3(0, 1.62, 0), 0.0, 0.0, 1.0 / 30.0)
		if what[2]:
			assert_true(e.near > 0.5 and e.near < 1.3, "behind the post it begins: %.2f" % e.near)
		else:
			assert_near(e.near, KvEye.PLAIN_NEAR, 0.001)
		t.queue_free()
		await get_tree().physics_frame
		await get_tree().physics_frame
		e.follow(Vector3.ZERO, Vector3(0, 1.62, 0), 0.0, 0.0, 1.0 / 30.0)
		assert_near(e.near, KvEye.PLAIN_NEAR, 0.001)
	e.queue_free()


## The post goes by from ahead to behind you: the camera stays where it is, all the way.
func test_it_does_not_jump_for_a_post_that_goes_by() -> void:
	var e := _eye()
	await get_tree().physics_frame
	_look(e)
	var at := e.global_position
	var t := _thing(Vector3(0.10, 5, 0.10), Vector3(at.x, 2.5, 0.8))
	for i in 46:
		t.position.z = 0.8 + i * 0.1
		await get_tree().physics_frame
		await get_tree().physics_frame
		e.follow(Vector3.ZERO, Vector3(0, 1.62, 0), 0.0, 0.0, 1.0 / 60.0)
		assert_true(e.global_position.distance_to(at) < 0.12, "the post at %.1f: %.2f m away" % [t.position.z, e.global_position.distance_to(at)])
		var gap := e.global_position.z - t.position.z
		assert_true(gap < 0.05 or gap > KvEye.POST - 0.36 or e.near > gap, "%.2f m before the lens and drawn" % gap)
	t.queue_free()
	e.queue_free()


## Sprinting along a row of roof posts, whichever shoulder they pass: you never grow in the picture and shrink again.
func test_a_row_of_posts_does_not_pull_the_picture_in() -> void:
	for x: float in [-0.9, -0.45, 0.0, 0.3, 0.56, 0.8, 1.1]:
		var posts := []
		for i in 4:
			posts.append(_thing(Vector3(0.12, 5, 0.12), Vector3(x, 2.5, -6.0 - 4.0 * i)))
		await get_tree().physics_frame
		await get_tree().physics_frame
		var e := _eye()
		e.rush = 1.0
		var least := INF
		var most := 0.0
		for i in 240:
			var at := Vector3(0, 0, 8.0 - i * 6.3 / 60.0)
			e.follow(at, at + Vector3.UP * 1.62, 0.0, 0.0, 1.0 / 60.0)
			if i > 90:
				var far := e.global_position.z - at.z
				least = minf(least, far)
				most = maxf(most, far)
		assert_true(least > 1.9, "posts %.2f m aside: %.2f to %.2f m behind you" % [x, least, most])
		for p: Node in posts:
			p.queue_free()
		e.queue_free()
		await get_tree().physics_frame


## Firing from behind (D-1994): it comes nearer while the gun is up, and the picture stays still (D-1997).
func test_it_comes_nearer_when_you_point() -> void:
	var e := _eye()
	await get_tree().physics_frame
	_look(e)
	var far_ := Vector2(e.global_position.x, e.global_position.z).length()
	e.pointing = true
	_look(e)
	var near := Vector2(e.global_position.x, e.global_position.z).length()
	assert_true(near < far_ - 0.4 and near > 3.2, "%.2f, then %.2f m" % [far_, near])
	e.queue_free()


## A wall with a hole in it: [left, right, bottom, top] of the hole.
func _stands_behind_hole(left: float, right: float, low: float, high: float) -> float:
	var all := [_thing(Vector3(left + 6.0, 6, 0.3), Vector3((left - 6.0) * 0.5, 3, 1.5)), _thing(Vector3(6.0 - right, 6, 0.3), Vector3((right + 6.0) * 0.5, 3, 1.5)),
		_thing(Vector3(right - left, 6.0 - high, 0.3), Vector3((left + right) * 0.5, (high + 6.0) * 0.5, 1.5))]
	if low > 0.0:
		all.append(_thing(Vector3(right - left, low, 0.3), Vector3((left + right) * 0.5, low * 0.5, 1.5)))
	var e := _eye()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_look(e)
	var z := e.global_position.z
	for t: Node in all:
		t.free()
	e.queue_free()
	return z


## You never see yourself through somebody's window (D-2025); a door and a wide gate stay open for the picture.
func test_it_stays_on_your_side_of_a_window() -> void:
	var z: float = await _stands_behind_hole(-0.4, 1.5, 0.9, 2.7)
	assert_true(z < 1.35, "a window is wall: %.2f" % z)
	z = await _stands_behind_hole(-0.3, 1.4, 0.0, 2.7)
	assert_true(z > 2.5, "through a door it follows: %.2f" % z)
	z = await _stands_behind_hole(-4.0, 4.0, 0.9, 4.0)
	assert_true(z > 2.5, "and over a low wall: %.2f" % z)


## A wall close behind you, and its edge just past your left shoulder: over that shoulder there is room, but from there the wall
## would hide you (D-2026). A post behind you is no wall: the picture stays far.
func test_it_never_stands_where_a_wall_hides_you() -> void:
	var z: float = await _stands_behind(Vector3(4.0, 6, 3.0), Vector3(1.86, 3, 2.1))
	assert_true(z < 1.3, "before the edge, you whole in the picture: %.2f" % z)
	z = await _stands_behind(Vector3(0.16, 6, 0.16), Vector3(0.1, 3, 1.5))
	assert_true(z > 2.5, "a post is let through: %.2f" % z)


func _stands_behind(size: Vector3, at: Vector3) -> float:
	var t := _thing(size, at)
	var e := _eye()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_look(e)
	var z := e.global_position.z
	t.free()
	e.queue_free()
	return z


## In a house, too: a wall close behind your right shoulder and room behind the left one (D-2027). It changes over, and stays there a while.
func test_indoors_it_takes_the_shoulder_that_has_room() -> void:
	var t := _thing(Vector3(4.0, 6, 3.0), Vector3(2.35, 3, 2.1))
	var e := _eye()
	e.room = 1.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	_look(e, 3.0)
	assert_true(e.global_position.z > 1.6, "there is room, and it takes it: %.2f" % e.global_position.z)
	assert_true(e.global_position.x < -0.3, "over the other shoulder: %.2f" % e.global_position.x)
	t.free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_look(e, 3.0)
	assert_true(e.global_position.x > 0.3, "and back to yours when there is room again: %.2f" % e.global_position.x)
	e.queue_free()


## In a room with a wall right behind you it sinks beside your shoulder: from above you would slide out of the picture (D-2029).
func test_in_a_tight_room_you_stay_in_the_picture() -> void:
	var t := _thing(Vector3(8.0, 2.9, 1.0), Vector3(0, 1.45, 1.4))
	var e := _eye()
	e.room = 1.0
	await get_tree().physics_frame
	await get_tree().physics_frame
	_look(e, 3.0)
	assert_true(e.global_position.z < 0.95, "it has no room: %.2f" % e.global_position.z)
	assert_true(e.global_position.y < 1.65, "so it is low: %.2f" % e.global_position.y)
	t.free()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_look(e, 3.0)
	assert_true(e.global_position.y > 1.75, "and above the furniture when there is room: %.2f" % e.global_position.y)
	e.queue_free()
