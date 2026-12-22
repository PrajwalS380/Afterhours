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
	assert_true(h.hips_height() < 0.3, "lying down (hips %.2f m)" % h.hips_height())
	assert_near(h.hips_pitch(), -PI * 0.5 + 0.06, 0.1, "face down")
	h.pose = StandInHuman.Pose.CROUCH
	_frames(h, 30)
	assert_between(h.hips_height(), 0.55, 0.7, "crouched hips")
	h.pose = StandInHuman.Pose.STAND
	_frames(h, 30)
	assert_near(h.hips_height(), 0.95, 0.05)
	h.free()


func test_weapon_shows_only_when_armed() -> void:
	var h := _make()
	_frames(h, 2)
	assert_false(h.gun_shown())
	h.armed = true
	_frames(h, 2)
	assert_true(h.gun_shown())
	h.pose = StandInHuman.Pose.DOWNED
	_frames(h, 2)
	assert_false(h.gun_shown(), "downed players don't aim")
	h.free()


func test_layers_and_far_range_apply_to_every_part() -> void:
	var h := _make()
	h.set_layers(2)
	h.set_far_range(40.0)
	var meshes := h.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool:
		return not h.held_gun().is_ancestor_of(n))
	assert_eq(meshes.size(), 3, "one skinned body + the face (AVA-012) + hair cards (SYS-W15, short hair)")
	for g in h.held_gun().find_children("*", "MeshInstance3D", true, false):
		assert_eq((g as VisualInstance3D).layers, 2, "the held gun follows the layers too (no floating gun in first person)")
	var m := h._mesh
	assert_eq(m.layers, 2)
	assert_near(m.visibility_range_end, 40.0, 0.001)
	assert_eq(m.mesh.get_surface_count(), 2, "2 draw calls: body + strap")
	assert_eq(h._face.layers, 2)
	assert_near(h._face.visibility_range_end, StandInHuman.FACE_RANGE_M, 0.001, "face hidden sooner")
	assert_eq(h._hair.layers, 2, "hair cards follow the layers (hidden from your own first-person camera)")
	assert_near(h._hair.visibility_range_end, HairCards.NEAR_M, 0.001, "hair cards hidden sooner")
	h.free()


func test_headless_bodies_skip_the_person() -> void:
	var body: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(body)
	assert_true(body.human == null, "servers and headless tests don't build visuals")
	assert_true(body.get_node_or_null("Visual/Squash/Visor") != null, "capsule parts moved under Squash")
	body.free()
