extends "res://tests/test_case.gd"
## Everything swings (chapter 74): only because the body moves, on every phone alike, and never through the body.


## 0.8 s at 5 m/s and a sudden stop. [farthest, where it is after `rest` s]
func _stop(hz: float, rest: float) -> Array:
	var b := KvBounce.new(2.7, 0.17, 0.034)
	var at := Vector3.ZERO
	var far := 0.0
	for i in int((0.8 + rest) * hz):
		at += Vector3(0, 0, 5.0) / hz * (1.0 if i < 0.8 * hz else 0.0)
		far = maxf(far, b.step(1.0 / hz, at).length())
	return [far, b.o.length()]


func test_it_swings_on_after_a_stop_and_comes_to_rest() -> void:
	var r := _stop(60.0, 2.5)
	assert_true(r[0] > 0.015 and r[0] <= 0.0341, "far enough to be seen, never farther than its straps: %.3f m" % r[0])
	assert_true(r[1] < 0.0015, "and then it hangs still: %.4f m" % r[1])


func test_a_slow_phone_swings_like_a_fast_one() -> void:
	assert_near(_stop(24.0, 1.0)[0], _stop(120.0, 1.0)[0], 0.008)


func test_whoever_stands_still_has_nothing_that_moves() -> void:
	var b := KvBounce.new()
	for i in 200:
		b.step(1.0 / 60.0, Vector3(3, 1, 2))
	assert_eq(b.o, Vector3.ZERO)


func test_put_somewhere_else_it_does_not_fly_after() -> void:
	var b := KvBounce.new()
	b.step(0.016, Vector3.ZERO)
	b.step(0.016, Vector3(40, 0, 0))
	b.step(0.016, Vector3(40, 0, 0))
	assert_eq(b.o, Vector3.ZERO)


func _runs(kinds: Array) -> KvBody:
	var c := Camera3D.new()
	add_child(c)
	c.position = Vector3(0, 1.6, -5)
	c.make_current()
	var b := KvBody.new()
	b.who = "p_ishan"
	add_child(b)
	b.wear(kinds)
	await get_tree().process_frame
	return b


func test_clothes_bring_a_pack_and_the_guns_stand_at_it() -> void:
	var b: KvBody = await _runs([])
	b.sling(0, "khatmal")
	b.sling(1, "shikra")
	assert_true(b.worn == null or b.worn.pack == null, "nobody wakes with a pack")
	b.wear(KvWardrobe.laden("oilskin"))
	assert_true(b.worn.pack != null)
	assert_eq(b.worn.pack.guns.get_child_count(), 2, "both moved over")
	b.wear(KvWardrobe.laden("wool"))
	await get_tree().process_frame
	assert_eq(b.worn.pack.guns.get_child_count(), 2, "another coat: still two")
	b.sling(0, "")
	await get_tree().process_frame
	assert_eq(b.worn.pack.guns.get_child_count(), 1)
	b.wear([])
	await get_tree().process_frame
	assert_true(b.worn == null or b.worn.pack == null)
	assert_true(is_instance_valid(b._slung[1]), "without a pack it hangs on its strap again")
	b.become("p_tara")
	b.wear(KvWardrobe.laden("oilskin"))
	assert_eq(b.worn.pack.guns.get_child_count(), 1, "another body keeps it too")
	b.free()


func test_running_rocks_the_pack_but_never_into_the_back() -> void:
	var b: KvBody = await _runs(KvWardrobe.laden("oilskin"))
	var at := Vector3.ZERO
	var tilt := 0.0
	var inside := 0.0
	for i in 100:
		at.z += 5.5 / 60.0
		get_viewport().get_camera_3d().position = at + Vector3(0, 1.6, -5)
		b.move(1.0 / 60.0, at, 0.0, Vector3(0, 0, 5.5))
		await get_tree().process_frame            # the bones carry it only once a picture
		tilt = maxf(tilt, b.worn.pack.sack.basis.get_rotation_quaternion().get_angle())
		inside = maxf(inside, b.worn.pack.sack.position.z)
	assert_true(b.loose_k > 0.9, "somebody sees it")
	assert_true(tilt > 0.03 and tilt < 0.4, "it rocks: %.3f rad" % tilt)
	assert_true(inside < 0.006, "%.4f m" % inside)
	assert_true(b.carried.length() < 0.11)
	b.free()


func test_the_picture_goes_with_the_feet_and_can_be_kept_still() -> void:
	var e := KvEye.new()
	add_child(e)
	for quiet: bool in [false, true]:
		e.calm = quiet
		e._foot = Vector3.ZERO
		e._foot_v = Vector3.ZERO
		e.stepped(1.0, 6.0)
		var far := 0.0
		for i in 40:
			e.follow(Vector3.ZERO, Vector3(0, 1.6, 0), 0.0, 0.0, 1.0 / 60.0)
			far = maxf(far, e._foot.length())
		assert_true(far == 0.0 if quiet else far > 0.006 and far < 0.03, "%s %.4f" % [quiet, far])
	e.free()


func test_your_own_shot_shakes_the_picture_but_not_the_aim() -> void:
	var e := KvEye.new()
	add_child(e)
	for quiet: bool in [false, true]:
		e.calm = quiet
		e.breathes = false
		e._shot = Vector3.ZERO
		e._shot_v = Vector3.ZERO
		e.follow(Vector3.ZERO, Vector3(0, 1.6, 0), 0.0, 0.0, 1.0 / 60.0)
		var to := e.ahead()
		var far := 0.0
		for i in 60:
			if i < 30 and i % 6 == 0:
				e.shot(2.0)
			e.follow(Vector3.ZERO, Vector3(0, 1.6, 0), 0.0, 0.0, 1.0 / 60.0)
			far = maxf(far, (-e.global_basis.z).angle_to(to))
			assert_true(e.ahead().angle_to(to) < 0.0005, "the aim stays: %.5f" % e.ahead().angle_to(to))
		assert_true(far < 0.0005 if quiet else far > 0.006 and far < 0.05, "%s %.4f" % [quiet, far])
		assert_true(e._shot.length() < 0.001, "gone half a second after the last: %.5f" % e._shot.length())
	e.free()
