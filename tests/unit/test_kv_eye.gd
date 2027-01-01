extends "res://tests/test_case.gd"
## The picture from behind (D-1871): far enough to see who is around you, never into a wall, and your ears stay with you.


func _eye() -> KvEye:
	var e := KvEye.new()
	add_child(e)
	e.make_current()
	e.calm = true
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
	e.calm = true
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
	e.queue_free()
