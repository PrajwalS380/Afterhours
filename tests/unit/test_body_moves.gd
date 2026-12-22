extends "res://tests/test_case.gd"
## L-517: sitting, sleeping, getting up, going prone, jumping and landing, breathing.

const DT := 1.0 / 60.0


func _human() -> StandInHuman:
	var h := StandInHuman.new()
	h.driven = true
	add_child(h)
	_run(h, 0.4)
	return h


func _run(h: StandInHuman, seconds: float, v := Vector3.ZERO) -> void:
	for i in int(seconds / DT):
		h.global_position += v * DT
		h._process(DT)


## No joint ever jumps from one frame to the next, and nothing goes through the floor.
func _smooth(h: StandInHuman, seconds: float, what: String) -> void:
	var worst := 0.0
	var low := 9.0
	for i in int(seconds / DT):
		var before := []
		for b in h._skel.get_bone_count():
			before.append(h._skel.get_bone_pose_rotation(b))
		h._process(DT)
		for b in h._skel.get_bone_count():
			worst = maxf(worst, (before[b] as Quaternion).angle_to(h._skel.get_bone_pose_rotation(b)))
			low = minf(low, h._skel.get_bone_global_pose(b).origin.y)
	assert_true(worst < 0.32, "%s: no joint snaps (%.2f rad in a frame)" % [what, worst])
	assert_true(low > -0.03, "%s: nothing under the floor (%.2f m)" % [what, low])


func test_sit_down_stay_and_get_up() -> void:
	var h := _human()
	assert_true(h.play_emote("sit"))
	_smooth(h, 2.0, "sitting down")
	assert_between(h.hips_height(), 0.12, 0.27, "on the ground")
	_run(h, 6.0)
	assert_between(h.hips_height(), 0.12, 0.27, "stays")
	h.emote = ""
	_run(h, 0.25)
	assert_true(h.hips_height() < 0.6, "getting up takes a moment")
	_smooth(h, 1.6, "getting up")
	assert_true(h.hips_height() > 0.9)
	h.free()


func test_sleep_on_the_back_with_eyes_shut() -> void:
	var h := _human()
	assert_true(h.play_emote("sleep"))
	_smooth(h, 3.2, "lying down")
	assert_true(h.hips_pitch() > 1.2, "face up")
	assert_near(h._moves.lying(), 1.0, 0.001)
	assert_true(float(h._face_w.blink) > 0.95, "eyes shut")
	h.emote = ""
	_smooth(h, 3.0, "waking up")
	assert_true(h.hips_height() > 0.9 and float(h._face_w.blink) < 0.9)
	h.free()


func test_prone_goes_over_the_knees_and_back() -> void:
	var h := _human()
	h.pose = StandInHuman.Pose.PRONE
	_run(h, 0.2)
	assert_between(h.hips_height(), 0.25, 0.75, "on hands and knees")
	_run(h, 1.0)
	assert_true(h.hips_height() < 0.2)
	h.pose = StandInHuman.Pose.STAND
	_run(h, 0.2)
	assert_true(h.hips_height() < 0.85, "up over the knees, not in one snap")
	_run(h, 1.0)
	assert_true(h.hips_height() > 0.9)
	h.free()


func test_a_jump_tucks_and_the_landing_bends_the_knees() -> void:
	var h := _human()
	var v := 5.0
	var dipped := 0.0
	var tucked := 0.0
	for i in 90:
		v -= 14.0 * DT
		h.global_position.y = maxf(0.0, h.global_position.y + v * DT)
		if h.global_position.y == 0.0:
			v = 0.0
		h._process(DT)
		tucked = maxf(tucked, h._moves.air)
		if h.global_position.y == 0.0:
			dipped = maxf(dipped, 0.95 - h.hips_height())
	assert_near(tucked, 1.0, 0.01)
	assert_true(dipped > 0.04, "knees take the landing (%.2f m)" % dipped)
	assert_true(h.hips_height() > 0.9, "and straighten again")
	h.free()


func test_stairs_and_teleports_are_not_jumps() -> void:
	var h := _human()
	_run(h, 0.5, Vector3(0, 2.0, -3.0))
	assert_eq(h._moves.air, 0.0, "running upstairs")
	h.global_position += Vector3(0, 30, 0)
	h._process(DT)
	assert_eq(h._moves.air, 0.0, "a respawn")
	h.free()


func test_a_long_sprint_leaves_you_breathing_hard() -> void:
	var m := BodyMoves.new()
	for i in 60 * 13:
		m.update(DT, 0.0, 0, true, "", 6.0)
	assert_near(m.tired, 1.0, 0.01)
	for i in 60 * 15:
		m.update(DT, 0.0, 0, false, "", 0.0)
	assert_near(m.tired, 0.0, 0.01, "and calm again")
