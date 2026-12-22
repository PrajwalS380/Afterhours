extends "res://tests/test_case.gd"
## D-1612 (L-517): hands and feet on what is being climbed, and the arm that throws. Looks only.

const PlayerScene := preload("res://game/actors/player.tscn")


func test_ladder_hands_and_feet_hold_real_rungs() -> void:
	for phase: float in [0.0, 0.5]:
		for base: float in [0.6, 1.8]:
			var last := ClimbPose.rung_height(0.0, base, phase).x
			for i in range(1, 400):
				var f := i * 0.01
				var h := ClimbPose.rung_height(f, base, phase)
				if h.y == 0.0:
					assert_near(fposmod(h.x + 0.001, Ladder.RUNG_EVERY), 0.001, 0.002, "holding a rung at %.2f m" % f)
				assert_true(h.x >= last - 0.0001 and h.x - f > base - 0.65 and h.x - f < base + 0.01, "always within reach, never back down (%.2f)" % f)
				last = h.x


func test_ladder_moves_one_hand_at_a_time() -> void:
	for i in 200:
		var f := i * 0.01
		var a := ClimbPose.rung_height(f, 1.8, 0.0).y
		var b := ClimbPose.rung_height(f, 1.8, 0.5).y
		assert_true(a == 0.0 or b == 0.0, "one hand always holds on")


func _climber(h: StandInHuman) -> void:
	for i in 30:
		h._pose(0.05)


func test_palms_stay_on_the_edge() -> void:
	var h := StandInHuman.new()
	add_child(h)
	h.driven = true
	h.climb = {"kind": "climb", "edge": Vector3(0, 0.95, -0.45)}
	for y: float in [0.0, 0.3, 0.6]:
		h.position = Vector3(0, y, 0)
		h.reset_physics_interpolation()
		_climber(h)
		for side: String in ["l", "r"]:
			var p := Vector3(0, h._cur.hips_y, 0) + Basis(Vector3.RIGHT, h._cur.torso_x) * h.palm(side)
			assert_near(p.y + y, 0.98, 0.08, "%s palm on top of the wall, body %.1f m up" % [side, y])
			assert_near(p.z, -0.5, 0.08, "%s palm at its edge" % side)
	h.free()


func test_a_mantling_body_tells_its_looks_where_the_edge_is() -> void:
	var ground := StaticBody3D.new()
	for spec: Array in [[Vector3(0, -0.5, 0), Vector3(20, 1, 20)], [Vector3(0, 0.45, -2.0), Vector3(3, 0.9, 2.4)]]:
		var c := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = spec[1]
		c.shape = b
		c.position = spec[0]
		ground.add_child(c)
	add_child(ground)
	var p := PlayerScene.instantiate() as PlayerBody
	add_child(p)
	p.global_position = Vector3(0, 0.02, -0.3)
	for i in 3:
		await get_tree().physics_frame
	var edge := ClimbPose.find_edge(p.get_world_3d().direct_space_state, p.global_position, Vector3(0, 0, -1), 1, [p.get_rid()])
	assert_near(edge.y, 0.9, 0.01, "the top of the block")
	assert_near(edge.z, -0.8, 0.02, "its near side")
	p.human = StandInHuman.new()              # bodies have no figure without a screen
	p.add_child(p.human)
	assert_true(p._try_mantle(), "climbs it")
	p._climb_look()
	assert_eq(p.human.climb.kind, "climb")
	assert_true((p.human.climb.edge as Vector3).distance_to(edge) < 0.03, "the same edge from the climb itself and from looking")
	# another phone only hears "climb" and finds the edge for itself
	var q := PlayerScene.instantiate() as PlayerBody
	add_child(q)
	q.global_position = p.global_position
	q.human = StandInHuman.new()
	q.add_child(q.human)
	var snap := NetProtocol.decode_snapshot(NetProtocol.encode_snapshot(1, 1, [p], 0, [], null))
	NetProtocol.apply_busy(q, snap.bodies[0])
	assert_eq(q.climb_kind(), "climb")
	q._climb_look()
	assert_true((q.human.climb.edge as Vector3).distance_to(edge) < 0.03)
	NetProtocol.apply_busy(q, {"busy": 0})
	q._climb_look()
	assert_true(q.human.climb.is_empty(), "and lets go")
	for n: Node in [p, q, ground]:
		n.queue_free()


func test_throwing_swings_the_left_arm() -> void:
	var p := PlayerScene.instantiate() as PlayerBody
	add_child(p)
	p.inventory.add_throwable("frag", 1)
	var cmd := InputCommand.new()
	cmd.action = InputCommand.Action.THROW_FRAG
	p.apply_command(cmd, 1.0 / 30.0)
	assert_true(p.throw_progress() > 0.0, "the arm comes over")
	cmd = InputCommand.new()
	for i in 30:
		p.apply_command(cmd, 1.0 / 30.0)
	assert_eq(p.throw_progress(), 0.0)
	cmd.action = InputCommand.Action.THROW_FRAG
	p.apply_command(cmd, 1.0 / 30.0)
	assert_eq(p.throw_progress(), 0.0, "nothing left to throw, no movement")
	p.queue_free()
	assert_true(ViewModel.throw_path(0.0).y > 0.1 and ViewModel.throw_path(0.28).z < -0.55 and ViewModel.throw_path(1.0).y < -0.4, "up, out, away")
