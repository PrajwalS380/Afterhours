extends "res://tests/test_case.gd"
## Eyes get used to the dark away from every lamp, and only there (D-2019).


func test_brighter_where_no_lamp_burns() -> void:
	KvSurviveNight.level = 1
	KvSurviveNight.opening_wanted = false
	var n := KvSurviveNight.new()
	n.seed_ = 2
	add_child(n)
	await get_tree().physics_frame
	var lamps: KvLamps = n.lane.lights
	lamps._lit = 0.25
	n._sees_dark = -1.0
	n._eyes_get_used(0.03)
	assert_near(n._air.tonemap_exposure, KvNight.EXPOSED, 0.01, "beside lamps nothing changes")
	lamps._lit = 0.0
	n._eyes_get_used(0.03)
	assert_true(n._air.tonemap_exposure < KvNight.EXPOSED * 1.06, "never at once: %.2f" % n._air.tonemap_exposure)
	for i in 300:
		n._eyes_get_used(0.03)
	assert_near(n._air.tonemap_exposure, KvNight.EXPOSED * KvSurviveNight.SEES_DARK, 0.03, "but after a while one sees")
	n.queue_free()
	await get_tree().process_frame
