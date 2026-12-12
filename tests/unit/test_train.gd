extends "res://tests/test_case.gd"
## SYS-W11 local train (D-1166): one timetable for everyone, from the server clock.

const LINE := Vector2(-150.0, 150.0)


func test_timetable_alternates_and_runs_both_ways() -> void:
	var a := Train.timetable(0.0, LINE)
	assert_eq(int(a.dir), 1)
	assert_true(is_equal_approx(float(a.head_x), LINE.x))
	var b := Train.timetable(Train.PERIOD + 2.0, LINE)
	assert_eq(int(b.dir), -1)
	assert_true(is_equal_approx(float(b.head_x), LINE.y - 2.0 * Train.SPEED))
	var gone := (LINE.y - LINE.x + Train.LENGTH) / Train.SPEED + 1.0
	assert_true(Train.timetable(gone, LINE).is_empty(), "nothing on the line between passes")
	assert_true(is_equal_approx(Train.next_in(gone, LINE), Train.PERIOD - gone))
	assert_eq(Train.next_in(3.0, LINE), 0.0)


func test_two_phones_on_the_same_server_time_see_the_same_train() -> void:
	var t := 1_765_432_100.25            # seconds of server time (any value)
	var one := Train.new()
	one.time_source = func() -> float: return t
	var two := Train.new()
	two.time_source = func() -> float: return t
	for tr in [one, two]:
		tr.tracks = {1: Vector3(0, 8.5, -40), -1: Vector3(0, 8.5, -37)}
		add_child(tr)
	for k in 40:
		t += 7.3
		one._process(0.0)
		two._process(0.0)
		assert_eq(one.visible, two.visible)
		assert_true(one.position.is_equal_approx(two.position))
		if one.visible:
			assert_true(absf(one.position.z - (-40.0 if one.rotation.y == 0.0 else -37.0)) < 0.01, "keeps left")
	one.queue_free()
	two.queue_free()


func test_train_is_cheap() -> void:
	var tr := Train.new()
	tr.time_source = func() -> float: return 5.0
	add_child(tr)
	var meshes := tr.find_children("*", "MeshInstance3D", true, false)
	assert_eq(meshes.size(), 2, "two draw calls for the whole train")
	for m in meshes:
		assert_eq((m as MeshInstance3D).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert_true(tr.visible)
	tr.queue_free()
