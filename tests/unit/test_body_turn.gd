extends "res://tests/test_case.gd"
## L-517: feet, hips and chest following the look and the walk.

const DT := 1.0 / 60.0


func _run(b: BodyTurn, look: float, v: Vector3, seconds: float) -> void:
	b.velocity = v
	for i in int(seconds / DT):
		b.update(DT, look, v.length(), true)


func test_a_small_look_round_leaves_the_feet_planted_then_settles() -> void:
	var b := BodyTurn.new()
	_run(b, 0.0, Vector3.ZERO, 0.1)
	_run(b, 0.5, Vector3.ZERO, 0.2)
	assert_near(b.hips, -0.5, 0.02, "hips stay where they were while I look aside")
	_run(b, 0.5, Vector3.ZERO, 1.6)
	assert_near(b.hips, 0.0, 0.03, "after a moment the feet step round")


func test_full_turns_both_ways_step_one_foot_at_a_time_and_never_over_twist() -> void:
	for dir: float in [1.0, -1.0]:
		var b := BodyTurn.new()
		var look := 0.0
		var lifted := {"l": false, "r": false}
		_run(b, 0.0, Vector3.ZERO, 0.1)
		for i in 180:
			look = wrapf(look + dir * TAU / 120.0, -PI, PI)      # a full turn every 2 s
			b.update(DT, look, 0.0, true)
			assert_true(absf(b.hips) <= BodyTurn.TWIST_MAX + 0.001)
			assert_false(b.lift("l") > 0.0 and b.lift("r") > 0.0, "never both feet in the air")
			for s: String in lifted:
				lifted[s] = lifted[s] or b.lift(s) > 0.5
		assert_true(lifted.l and lifted.r, "both feet step")
		_run(b, look, Vector3.ZERO, 1.5)
		assert_near(b.hips, 0.0, 0.03)


func test_legs_point_where_the_body_goes_in_all_eight_directions() -> void:
	for look: float in [0.0, 2.5]:
		for i in 8:
			var b := BodyTurn.new()
			var course := i * TAU / 8.0
			var v := Vector3(0, 0, -3).rotated(Vector3.UP, look + course)
			_run(b, look, v, 1.0)
			var legs := look + b.hips + b.leg("l") + (0.0 if b.way > 0.0 else PI)
			assert_near(absf(angle_difference(legs, look + course)), 0.0, 0.05, "direction %d" % i)
			assert_eq(b.way, -1.0 if i in [3, 4, 5] else 1.0, "direction %d steps the right way" % i)
			assert_true(absf(b.hips) < 1.0, "the pelvis stays within reach of the chest")


func test_starting_leans_forward_and_stopping_leans_back() -> void:
	var b := BodyTurn.new()
	_run(b, 0.0, Vector3.ZERO, 0.1)
	_run(b, 0.0, Vector3(0, 0, -5), 0.12)
	assert_true(b.lean.y < -0.03, "into the start (%f)" % b.lean.y)
	_run(b, 0.0, Vector3(0, 0, -5), 2.0)
	assert_near(b.lean.y, 0.0, 0.01)
	_run(b, 0.0, Vector3.ZERO, 0.12)
	assert_true(b.lean.y > 0.03, "against the stop")


func test_aiming_the_gun_stays_on_the_aim_while_the_feet_catch_up() -> void:
	var h := StandInHuman.new()
	h.driven = true
	h.armed = true
	add_child(h)
	for i in 60:
		h._process(DT)
	var gun := h._skel.find_bone("gun")
	var before := h._skel.get_bone_global_pose(gun).basis.get_rotation_quaternion()
	h.rotation.y = 0.7
	h._process(DT)
	h._process(DT)
	assert_true(absf(h._turn.hips) > 0.5, "the hips lag")
	assert_true(before.angle_to(h._skel.get_bone_global_pose(gun).basis.get_rotation_quaternion()) < 0.03, "the gun doesn't")
	h.free()
