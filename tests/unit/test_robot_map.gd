extends "res://tests/test_case.gd"
## The robot player's walking map (tests/robot): if it is wrong, the robot's list of faults is worth nothing.


func test_it_sees_what_feet_can_do() -> void:
	var at := Vector3(900, 0, 900)
	var world := Node3D.new()
	add_child(world)
	# a floor with a gutter across it, then a step that is too high for walking feet, and a roof over one corner
	_box(world, at + Vector3(0, -0.5, 0), Vector3(8, 1, 3.0))
	_box(world, at + Vector3(0, -0.5, 3.35), Vector3(8, 1, 3.0))
	_box(world, at + Vector3(0, -0.8, 1.7), Vector3(8, 1, 1.0))
	_box(world, at + Vector3(0, -0.25, 6.35), Vector3(8, 1, 3.0))
	_box(world, at + Vector3(2.5, 2.8, 0), Vector3(3, 0.2, 3))
	var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	world.add_child(b)
	b.set_physics_process(false)
	b.global_position = at + Vector3(0, 0, -0.5)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var m := RobotMap.new()
	m.measure(b, [b.global_position], AABB(at - Vector3(5, 3, 3), Vector3(10, 8, 14)))
	assert_true(m.near(at + Vector3(0, 0, 4.0)) >= 0, "over the gutter: it is narrower than a body")
	assert_eq(m.near(at + Vector3(0, 0.25, 6.5), 0.5), -1, "nobody walks up a quarter of a metre in one edge")
	assert_true(m.way(b.global_position, at + Vector3(0, 0, 4.0)).size() > 0)
	assert_near(m.lowest(at), 0.0, 0.05, "the ground that has to hold")
	var rooms := m.rooms()
	assert_true(rooms.size() > 0, "below the roof is a room")
	for p: Vector3 in rooms:
		assert_true(p.x > at.x + 0.9 and p.z < at.z + 1.6, "and only there: %s" % p)
	world.queue_free()


func _box(to: Node3D, at: Vector3, size: Vector3) -> void:
	var n := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	n.add_child(c)
	n.position = at
	to.add_child(n)
