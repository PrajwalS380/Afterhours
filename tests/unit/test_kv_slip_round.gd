extends "res://tests/test_case.gd"
## Nobody hangs on the edge of a door, a crate or a pillar (D-2023).

const FAR := Vector3(340, 0, 340)


## Walks for `ticks` towards −z, turned by `deg`, among these boxes [middle, size]; says where it ends.
func _walk(boxes: Array, deg := 0.0, crouched := false, ticks := 60) -> Vector3:
	var all := Node3D.new()
	add_child(all)
	for b: Array in boxes + [[Vector3(0, -0.5, 0), Vector3(30, 1, 30)]]:
		var s := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		(c.shape as BoxShape3D).size = b[1]
		s.add_child(c)
		all.add_child(s)
		s.global_position = b[0] + FAR
	var p: PlayerBody = KvWalker.PlayerScene.instantiate()
	p.pace = KvPace.new()
	all.add_child(p)
	p.global_position = FAR + Vector3(0, 0.02, 0)
	for i in ticks + 8:
		await get_tree().physics_frame
		var c := InputCommand.new()
		c.tick = i
		c.yaw = deg_to_rad(deg)
		c.move = Vector2(0, 1) if i >= 8 else Vector2.ZERO
		if crouched and i == 2:
			c.buttons = InputCommand.Flag.CROUCH
		p.apply_command(c, 1.0 / 30.0)
	var at := p.global_position - FAR
	all.queue_free()
	return at


## A crate whose edge stands so far into the way of a shoulder (m).
func _edge(into: float) -> Array:
	var r := 0.35
	var p := KvWalker.PlayerScene.instantiate()
	for c: Node in p.get_children():
		if c is CollisionShape3D and c.shape is CapsuleShape3D:
			r = c.shape.radius
	p.free()
	return [[Vector3(r - into + 1.0, 1.0, -2.0), Vector3(2, 2, 1)]]


func test_an_edge_lets_one_past() -> void:
	for into: float in [0.05, 0.15, 0.30, 0.40]:
		var at: Vector3 = await _walk(_edge(into))
		assert_true(at.z < -3.0, "%.2f m of the shoulder behind an edge: goes past, not %.2f" % [into, at.z])
		assert_near(at.x, -into, 0.13, "and not farther aside than it must")


func test_a_wall_stays_a_wall() -> void:
	var at: Vector3 = await _walk([[Vector3(0, 1, -2), Vector3(8, 2, 0.4)]])
	assert_true(at.z > -1.8, "no way through")
	assert_near(at.x, 0.0, 0.02, "and no sliding along it")
	at = await _walk(_edge(0.52))
	assert_true(at.z > -1.5, "behind a crate one stays behind it")


func test_who_crouches_behind_something_stays_there() -> void:
	var at: Vector3 = await _walk(_edge(0.30), 0.0, true)
	assert_true(at.z > -1.5, "in cover")


## A gallery along doors that lie 45 cm deep in the wall: close along it one slips into each, and comes out again by oneself.
func test_deep_doors_beside_the_way() -> void:
	var boxes := []
	for k in 6:
		boxes.append([Vector3(1.0, 1.2, -1.0 - k * 2.4), Vector3(1.0, 2.4, 1.2)])
	boxes.append([Vector3(1.5, 1.2, -6), Vector3(1.1, 2.4, 14)])
	var at: Vector3 = await _walk(boxes, -15.0, false, 170)
	assert_true(at.z < -8.0, "all along the wall: %.2f" % at.z)


## Who starts to run on open ground is held by nothing: no push from behind (it once gave 15 cm in one picture).
func test_a_start_is_no_jump() -> void:
	var was: Vector3 = Vector3.ZERO
	var step := 0.0
	for k in range(1, 12):
		var at: Vector3 = await _walk([], 0.0, false, k)
		var now := was.z - at.z
		assert_true(now - step < 0.03, "tick %d: %.3f m after %.3f" % [k, now, step])
		step = now
		was = at
