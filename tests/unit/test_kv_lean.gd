extends "res://tests/test_case.gd"
## Leaning past an edge while aiming, and looking round while the feet keep their way (D-1826).


func _tree() -> SceneTree:
	return Engine.get_main_loop()


func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	b.add_child(c)
	b.position = at
	_tree().root.add_child(b)
	return b


func test_the_side_of_the_edge() -> void:
	await _tree().process_frame                # the very first test runs while the tree is still being built
	var w := _wall(Vector3(500, 1, -1), Vector3(4, 6, 0.3))      # from x 498 to 502, ahead when yaw is 0
	await _tree().physics_frame
	await _tree().physics_frame
	var space := _tree().root.world_3d.direct_space_state
	assert_eq(KvLean.side(space, Vector3(500, 1.5, 0), 0.0), 0, "the middle of a wall: no edge")
	assert_eq(KvLean.side(space, Vector3(501.75, 1.5, 0), 0.0), 1, "the right edge")
	assert_eq(KvLean.side(space, Vector3(498.25, 1.5, 0), 0.0), -1, "the left edge")
	assert_eq(KvLean.side(space, Vector3(502.4, 1.5, 0), 0.0), 0, "already free")
	assert_eq(KvLean.side(space, Vector3(501.75, 1.5, 2.0), 0.0), 0, "far from the wall")
	assert_eq(KvLean.side(space, Vector3(498.25, 1.5, -2), PI), 1, "from the other side it's the right hand")
	var near := _wall(Vector3(502.1, 1, 0), Vector3(0.1, 6, 3))
	await _tree().physics_frame
	await _tree().physics_frame
	assert_eq(KvLean.side(space, Vector3(501.75, 1.5, 0), 0.0), 0, "no room for the shoulder")
	w.free()
	near.free()


func _night() -> KvSurviveNight:
	KvSurviveNight.level = 1
	var n := KvSurviveNight.new()
	_tree().root.add_child(n)
	for i in 5:
		await _tree().physics_frame
	while n._awake < KvSurviveNight.LYING_S + 0.7:      # on their feet first
		await _tree().physics_frame
	return n


func test_the_head_comes_past_the_wall_and_so_does_the_shot() -> void:
	var n := await _night()
	n.pick_up(n.arms.put("rifle", Transform3D.IDENTITY), "me")
	for s: float in [1.0, -1.0]:
		for stance: int in [0, 1]:
			var at := Vector3(0, 300.0, 0)
			var floor_ := _wall(at + Vector3.DOWN * 0.5, Vector3(40, 1, 40))
			n.walker.place(at + Vector3.UP * 0.02, 0.0)
			n.walker.eye.pitch = 0.0
			n.walker.body._set_stance(stance)
			for i in 25:
				await _tree().physics_frame
			var was := n.walker.look.bone_at("head")
			var wall := _wall(at + Vector3(-s * 1.75, 1, -0.8), Vector3(4, 4, 0.2))      # its edge is 25 cm beside you
			n.fists.gun.aiming = true
			for i in 30:
				await _tree().physics_frame
			var out := (n.walker.look.bone_at("head") - was).x * s
			assert_true(out > 0.32 and out < 0.55, "%.2f m to the side (%s, stance %d)" % [out, s, stance])
			var told: Vector3 = n.walker.body.global_position + KvSurviveNight.unseen_head(n.walker.body, n.walker.facing)
			assert_near(told.x + s * KvLean.FAR, n.walker.look.bone_at("head").x, 0.12, "the server puts it there too")
			var r := n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(n.walker.eye.global_position, n.walker.eye.global_position - n.walker.eye.global_basis.z * 6.0, 1))
			assert_true(r.is_empty(), "nothing before the eyes")
			n.fists.gun.aiming = false
			for i in 20:
				await _tree().physics_frame
			assert_near(n.walker.look.peek, 0.0, 0.01, "straight again")
			wall.free()
			floor_.free()
	n.free()


## Its own sign, without a wall and without a gun (D-1993).
func test_whoever_wants_to_leans_anywhere() -> void:
	var n := await _night()
	var sc := n.walker.screen
	var at := Vector3(0, 300.0, 0)
	var floor_ := _wall(at + Vector3.DOWN * 0.5, Vector3(40, 1, 40))
	n.walker.place(at + Vector3.UP * 0.02, 0.0)
	for i in 25:
		await _tree().physics_frame
	var was := n.walker.look.bone_at("head")
	var mid := sc.spot("lean")
	var by := Vector2(sc.rad("lean") * 0.5, 0)
	for s: int in [-1, 1]:
		sc.finger_down(7, mid + by * s)
		await _tree().physics_frame
		sc.finger_up(7, mid + by * s)
		for i in 30:
			await _tree().physics_frame
		assert_near(n.walker.look.peek, float(s), 0.01, "a tap, and they stay leaning")
		var out := (n.walker.look.bone_at("head") - was).x * s
		assert_true(out > 0.30 and out < 0.58, "%.2f m to that side" % out)
		assert_near(n.head_of("me").x, n.walker.look.bone_at("head").x, 0.13, "who aims at the head hits it there")
		assert_true(absf(n.walker.eye.global_basis.get_euler().z) > 0.2, "the picture tilts")
	sc.finger_down(7, mid + by)
	sc.finger_up(7, mid + by)
	for i in 30:
		await _tree().physics_frame
	assert_near(n.walker.look.peek, 0.0, 0.01, "the same side again: straight")
	sc.finger_down(7, mid + by)
	for i in 30:
		await _tree().physics_frame
	assert_near(n.walker.look.peek, 1.0, 0.01)
	sc.finger_move(7, mid - by, -by * 2.0)
	for i in 40:
		await _tree().physics_frame
	assert_near(n.walker.look.peek, -1.0, 0.01, "slid across: the other side")
	sc.finger_up(7, mid - by)
	for i in 30:
		await _tree().physics_frame
	assert_near(n.walker.look.peek, 0.0, 0.01, "held, and let go: straight")
	var wall := _wall(at + Vector3(0.50, 1, 0), Vector3(0.1, 4, 4))
	await _tree().physics_frame
	await _tree().physics_frame
	sc.lean = 1
	for i in 30:
		await _tree().physics_frame
	assert_near(n.walker.look.peek, 0.0, 0.01, "never into a wall")
	wall.free()
	floor_.free()
	n.free()


func test_low_behind_a_wall_the_head_comes_up_over_it() -> void:
	var n := await _night()
	n.pick_up(n.arms.put("rifle", Transform3D.IDENTITY), "me")
	for tall: float in [1.2, 1.9]:           # one to look over, one that is too high
		var at := Vector3(0, 300.0, 0)
		var floor_ := _wall(at + Vector3.DOWN * 0.5, Vector3(40, 1, 40))
		n.walker.place(at + Vector3.UP * 0.02, 0.0)
		n.walker.eye.pitch = 0.0
		n.walker.body._set_stance(1)
		for i in 25:
			await _tree().physics_frame
		var was := n.walker.look.bone_at("head").y
		var wall := _wall(at + Vector3(0, tall / 2.0, -0.8), Vector3(8, tall, 0.2))
		n.fists.gun.aiming = true
		for i in 30:
			await _tree().physics_frame
		var up := n.walker.look.bone_at("head").y - was
		if tall < 1.5:
			assert_true(up > 0.26 and up < 0.56, "%.2f m up" % up)      # who is small comes up less; what counts is below
			var told := n.walker.body.global_position.y + KvSurviveNight.unseen_head(n.walker.body, n.walker.facing).y + KvLean.UP
			assert_near(told, n.walker.look.bone_at("head").y, 0.12, "the server puts it there too")
			var r := n.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(n.walker.eye.global_position, n.walker.eye.global_position - n.walker.eye.global_basis.z * 6.0, 1))
			assert_true(r.is_empty(), "nothing before the eyes")
			var m := n.fists.gun.muzzle()
			assert_true(m.y > at.y + tall, "the mouth of the gun is over the wall: %.2f" % (m.y - at.y))
		else:
			assert_near(up, 0.0, 0.08, "too high to look over")
		n.fists.gun.aiming = false
		for i in 25:
			await _tree().physics_frame
		assert_near(n.walker.look.bone_at("head").y, was, 0.06, "down again")
		wall.free()
		floor_.free()
	n.free()


func test_looking_round_leaves_the_feet_and_the_gun() -> void:
	var n := await _night()
	n.pick_up(n.arms.put("revolver", Transform3D.IDENTITY), "me")
	var w := n.walker
	for i in 10:
		await _tree().physics_frame
	var yaw := w.eye.yaw
	var ahead := -(Basis(Vector3.UP, yaw)).z
	var s := w.screen
	s.finger_down(4, s.eye_at())
	assert_true(s.looks_round(), "the finger is on the eye")
	for i in 20:
		s.finger_move(4, s.eye_at() + Vector2(8.0 * i, 0), Vector2(s.size.y / 80.0, 0))
		await _tree().physics_frame
	assert_near(w.eye.yaw, yaw, 0.001, "the way stays")
	assert_true(w.eye.aside_look.x < -0.8, "the picture turned %.2f" % w.eye.aside_look.x)
	assert_true((-w.eye.global_basis.z).dot(ahead) < 0.75, "really")
	var aims := w.eye.aims(n.head_of("me"))
	assert_true((aims[1] as Vector3).dot(-(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, w.eye.pitch)).z) > 0.999, "the gun still points ahead")
	s.finger_up(4, s.eye_at())
	for i in 25:
		await _tree().physics_frame
	assert_eq(w.eye.aside_look, Vector2.ZERO, "it swings back")
	n.free()
