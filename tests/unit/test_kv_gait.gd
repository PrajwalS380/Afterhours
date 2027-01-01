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


## A real person who stops leans back by two or three degrees, sinks a little, and the arms swing on once.
func test_stopping_out_of_a_run() -> void:
	var b := KvBody.new()
	add_child(b)
	b.place(Vector3.ZERO, 0.0)
	var at := Vector3.ZERO
	var v := 0.0
	var most := {"brake": 0.0, "hang": 0.0, "back": 0.0}
	var rest := 0.0
	for i in 60 * 5:
		var t := i * DT
		v = move_toward(v, 4.5 if t < 2.0 else 0.0, (12.0 if t < 2.0 else 20.0) * DT)
		at.z += v * DT
		b.move(DT, at, 0.0, Vector3(0, 0, v))
		if t > 2.0:
			most.brake = maxf(most.brake, b.brake)
			most.hang = maxf(most.hang, b.hang)
			most.back = maxf(most.back, -b._lean.x)
			if t > 3.2:
				rest = maxf(rest, absf(b.hang))
	assert_between(most.brake, 0.5, 1.0, "the hips sink")
	assert_between(most.hang, 0.12, 0.4, "the arms go on for a moment")
	assert_true(most.back < deg_to_rad(4.0), "back by %.1f degrees" % rad_to_deg(most.back))
	assert_true(rest < 0.04, "and hang still a second later: %.3f" % rest)
	b.free()


func test_they_fall_away_from_what_struck_them() -> void:
	var b := KvBody.new()
	add_child(b)
	var here := Vector3(900, 0, 900)                 # nothing else stands there
	var falls := func(way: Vector3, v: Vector3) -> Vector3:
		b.lie = 0.0
		b.place(here, 0.0)
		for i in 60:
			b.move(DT, here, 0.0, v)
		if way != Vector3.ZERO:
			b.jolt(way)
		for i in 40:
			b.lie = minf(b.lie + DT / 0.9, 1.0)
			b.move(DT, here, 0.0, Vector3.ZERO if i > 0 else v)
		return b.fall_way
	assert_true((falls.call(Vector3(0, 0, -2), Vector3.ZERO) as Vector3).z < -0.99, "shot from the front: onto the back")
	assert_true((falls.call(Vector3(2, 0, 0), Vector3.ZERO) as Vector3).x > 0.99, "from the side: to the other one")
	assert_true((falls.call(Vector3.ZERO, Vector3(0, 0, 3)) as Vector3).z > 0.99, "out of a run: on as they ran")
	var wall := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	(c.shape as BoxShape3D).size = Vector3(4, 3, 0.2)
	wall.add_child(c)
	add_child(wall)
	wall.global_position = here + Vector3(0, 1.5, -0.8)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var w: Vector3 = falls.call(Vector3(0, 0, -2), Vector3.ZERO)
	assert_true(w.z > -0.45, "a wall behind: along it, not through it (%.2f)" % w.z)
	wall.free()
	b.free()


## Struck from the side: the foot on that side opens, legs never cross, the far arm flies out, and soon all of it is over.
func test_a_shove_from_the_side_opens_that_foot() -> void:
	for side: float in [1.0, -1.0]:
		var b := KvBody.new()
		add_child(b)
		b.place(Vector3.ZERO, 0.0)
		for i in 60:
			b.move(1.0 / 60.0, Vector3.ZERO, 0.0, Vector3.ZERO)
		var v := Vector3(1.7 * side, 0, 0)
		var at := Vector3.ZERO
		b.jolt(v * 1.6)
		var most := 0.0
		var crossed := 0
		var far := 0.0
		for i in 90:
			v = v.move_toward(Vector3.ZERO, 5.0 / 60.0)
			at += v / 60.0
			b.move(1.0 / 60.0, at, 0.0, v)
			most = maxf(most, b.reel)
			if b.steps.feet[0].spot.x < b.steps.feet[1].spot.x:
				crossed += 1
			var mine := "L" if side < 0.0 else "R"          # the far one
			far = maxf(far, absf(b.bone_local("wrist_" + mine).x))
		assert_eq(crossed, 0, "the legs never cross (%.0f)" % side)
		assert_true(most > 0.5, "off balance: %.2f" % most)
		assert_true(far > 0.42, "the far arm flies out: %.2f m" % far)
		assert_true(b.reel < 0.02, "and over after a second and a half: %.3f" % b.reel)
		b.free()
