extends "res://tests/test_case.gd"
## SYS-W15 AC5: every movement state from apply_command has its own pose — standing, walking, running, sprinting,
## crouching, prone, downed, sitting, jumping/falling, sliding, ladder climbing and climbing over — and none of
## them is a T-pose (arms straight out to the sides).


func _make() -> StandInHuman:
	var h := StandInHuman.new()
	h.driven = true
	add_child(h)
	return h


func _frames(h: StandInHuman, n: int, step := Vector3.ZERO) -> void:
	for i in n:
		h.position += step
		h._process(1.0 / 30.0)


func _snapshot(h: StandInHuman) -> Dictionary:
	return h._cur.duplicate()


func test_each_motion_has_its_own_pose() -> void:
	var h := _make()
	_frames(h, 30)
	var stand := _snapshot(h)
	var seen := {}
	for m in ["air", "slide", "ladder", "mantle"]:
		h.motion = m
		_frames(h, 30, Vector3(0, 0.02, 0) if m == "ladder" else Vector3.ZERO)
		var now := _snapshot(h)
		var diff := 0.0
		for k in now:
			diff += absf(float(now[k]) - float(stand.get(k, 0.0)))
		assert_true(diff > 1.0, "%s differs from standing (%.2f)" % [m, diff])
		seen[var_to_str(now)] = true
	assert_eq(seen.size(), 4, "four different poses")
	h.free()


func test_sliding_is_low_and_the_ladder_cycles_with_height() -> void:
	var h := _make()
	h.motion = "slide"
	_frames(h, 30)
	assert_true(h.hips_height() < 0.55, "low slide (hips %.2f m)" % h.hips_height())
	h.motion = "ladder"
	_frames(h, 20, Vector3(0, 0.02, 0))
	var a: float = h._cur.shoulder_l
	_frames(h, 15, Vector3(0, 0.02, 0))   # 0.3 m more: half a cycle
	assert_true(absf(float(h._cur.shoulder_l) - a) > 0.2, "hands move as the body climbs")
	_frames(h, 30)   # holding still on the ladder: the hands settle and stay
	var b: float = h._cur.shoulder_l
	_frames(h, 30)
	assert_near(float(h._cur.shoulder_l), b, 0.02)
	h.free()


func test_no_t_pose_in_any_state() -> void:
	var h := _make()
	h.armed = true
	var states := []
	for p in [StandInHuman.Pose.STAND, StandInHuman.Pose.CROUCH, StandInHuman.Pose.PRONE, StandInHuman.Pose.DOWNED,
			StandInHuman.Pose.SIT]:
		states.append([p, ""])
	for m in ["air", "slide", "ladder", "mantle"]:
		states.append([StandInHuman.Pose.STAND, m])
	for st in states:
		h.pose = st[0]
		h.motion = st[1]
		for speed in [0.0, 1.5, 4.0, 6.5]:   # still, walk, run, sprint
			h.sprinting = speed > 5.0
			_frames(h, 20, Vector3(0, 0, -speed / 30.0))
			for side in ["l", "r"]:
				var out := absf(float(h._cur.get("arm_out_" + side, 0.0)))
				var sh := absf(float(h._cur.get("shoulder_" + side, 0.0)))
				assert_false(out > 1.2 and sh < 0.3, "T-pose in %s %s" % [st, speed])
	h.free()


func test_guns_are_put_away_while_climbing() -> void:
	var h := _make()
	h.armed = true
	_frames(h, 10)
	assert_true(h.gun_shown())
	h.motion = "ladder"
	_frames(h, 10)
	assert_false(h.gun_shown(), "both hands on the ladder")
	h.motion = ""
	_frames(h, 10)
	assert_true(h.gun_shown())
	h.free()


func test_other_players_see_the_movement_state_online() -> void:
	var world := Node3D.new()
	add_child(world)
	var bodies := []
	for i in 2:
		var b: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
		world.add_child(b)
		bodies.append(b)
	bodies[0]._slide_left = 0.5
	var snap := NetProtocol.decode_snapshot(NetProtocol.encode_snapshot(10, 9, bodies, 1, [], null))
	assert_eq(snap.bodies[0].motion, "slide", "the slide travels in the snapshot")
	assert_false(snap.bodies[0].surrendered, "motion bits don't look like hands up")
	assert_eq(snap.bodies[0].melee, -1, "or like a fist fight")
	var puppet: PlayerBody = bodies[1]
	puppet.puppet = true
	puppet.net_motion = snap.bodies[0].motion
	puppet._process(1.0 / 30.0)
	if puppet.human:
		assert_eq(puppet.human.motion, "slide", "a puppet shows the server's movement state")
	world.free()
