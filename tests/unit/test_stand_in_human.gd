extends "res://tests/test_case.gd"
## Stand-in people (Step 1.11): speed measured from real movement, poses, weapon hold.


func _make() -> StandInHuman:
	var h := StandInHuman.new()
	h.driven = true
	add_child(h)
	return h


func _frames(h: StandInHuman, n: int, step := Vector3.ZERO) -> void:
	for i in n:
		h.position += step
		h._process(1.0 / 30.0)


func test_speed_comes_from_real_movement() -> void:
	var h := _make()
	_frames(h, 45, Vector3(0, 0, -4.0 / 30.0))   # 4 m/s for 1.5 s
	assert_near(h.current_speed(), 4.0, 0.2)
	_frames(h, 45)
	assert_true(h.current_speed() < 0.2, "stops when the body stops")
	h.free()


func test_poses_move_the_hips() -> void:
	var h := _make()
	h.pose = StandInHuman.Pose.PRONE
	_frames(h, 30)
	var hips := h.get_node("hips") as Node3D
	assert_true(hips.position.y < 0.3, "lying down (hips %.2f m)" % hips.position.y)
	assert_near(hips.rotation.x, -PI * 0.5 + 0.06, 0.1, "face down")
	h.pose = StandInHuman.Pose.CROUCH
	_frames(h, 30)
	assert_between(hips.position.y, 0.55, 0.7, "crouched hips")
	h.pose = StandInHuman.Pose.STAND
	_frames(h, 30)
	assert_near(hips.position.y, 0.95, 0.05)
	h.free()


func test_weapon_shows_only_when_armed() -> void:
	var h := _make()
	_frames(h, 2)
	var gun := h.get_node("hips/torso/gun") as Node3D
	assert_false(gun.visible)
	h.armed = true
	_frames(h, 2)
	assert_true(gun.visible)
	h.pose = StandInHuman.Pose.DOWNED
	_frames(h, 2)
	assert_false(gun.visible, "downed players don't aim")
	h.free()


func test_layers_and_far_range_apply_to_every_part() -> void:
	var h := _make()
	h.set_layers(2)
	h.set_far_range(40.0)
	for m in h.find_children("*", "MeshInstance3D", true, false):
		assert_eq((m as MeshInstance3D).layers, 2)
		assert_near((m as MeshInstance3D).visibility_range_end, 40.0, 0.001)
	h.free()


func test_headless_bodies_skip_the_person() -> void:
	var body: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(body)
	assert_true(body.human == null, "servers and headless tests don't build visuals")
	assert_true(body.get_node_or_null("Visual/Squash/Visor") != null, "capsule parts moved under Squash")
	body.free()
