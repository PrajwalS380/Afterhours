extends "res://tests/test_case.gd"
## Steps of real people (chapter 72, M-4).

const DT := 1.0 / 60.0


func _walk(b: KvBody, v: Vector3, s: float, each: Callable) -> void:
	var at := Vector3.ZERO
	b.place(at, 0.0)
	for i in int(s / DT):
		at += v * DT
		b.move(DT, at, 0.0, v)
		if i > 60:
			each.call()


func test_a_step_ends_where_it_began() -> void:
	for back: bool in [false, true]:
		for speed: float in [0.5, 1.3, 2.4, 3.5, 4.5, 6.3]:
			var a := KvGait.at(0.9999, speed, back)
			var b := KvGait.at(0.0, speed, back)
			for n: String in ["armL", "foreL", "armR", "foreR", "sway"]:
				assert_true((a[n] as Vector3).distance_to(b[n]) < 0.02, "%s at %.1f" % [n, speed])
				assert_true((a[n] as Vector3).is_finite())


func test_arms_go_against_the_legs() -> void:
	for speed: float in [1.3, 4.5]:
		var front := KvGait.at(0.0, speed, false)      # the left foot has just come down in front
		assert_true(front.armR.z > front.armL.z + 0.2, "the right arm is in front at %.1f" % speed)
		var half := KvGait.at(0.5, speed, false)
		assert_true(half.armL.z > half.armR.z + 0.2, "half a step later the left one")


func test_nothing_jumps_from_picture_to_picture() -> void:
	var b := KvBody.new()
	add_child(b)
	for v: Vector3 in [Vector3(0, 0, 1.4), Vector3(0, 0, 4.5), Vector3(0, 0, 6.3), Vector3(0, 0, -3.3), Vector3(4.0, 0, 0)]:
		var was := [Vector3.INF, 0.0]
		_walk(b, v, 3.0, func() -> void:
			var hand := b.global_transform.affine_inverse() * b.bone_at("wrist_L")
			if (was[0] as Vector3).is_finite():
				was[1] = maxf(was[1], hand.distance_to(was[0]) / DT)
			was[0] = hand)
		assert_true(was[1] < 1.5 + 1.1 * v.length(), "the hand moves %.1f m/s at %s" % [was[1], v])
	b.free()


func test_backwards_people_take_short_steps() -> void:
	var b := KvBody.new()
	add_child(b)
	var far := [0.0]
	_walk(b, Vector3(0, 0, -3.375), 3.0, func() -> void: far[0] = maxf(far[0], b.steps.feet[0].spot.distance_to(b.steps.feet[1].spot)))
	assert_true(far[0] < 1.05, "%.2f m between the feet" % far[0])
	b.free()
