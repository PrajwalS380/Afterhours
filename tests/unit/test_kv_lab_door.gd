extends "res://tests/test_case.gd"
## The first screen of a test build: a picture and four signs, each big enough for a thumb and none on another.


func test_every_sign_can_be_touched() -> void:
	await get_tree().process_frame
	var l: Control = load("res://game/kv/lab/lab.tscn").instantiate()
	get_tree().root.add_child(l)
	for s in [Vector2(1600, 720), Vector2(1280, 720), Vector2(1024, 768)]:
		l.size = s
		for i in l.TESTS.size():
			assert_eq(l.hit(l.spot(i)), i)
			assert_true(Rect2(Vector2.ZERO, s).grow(-l.ring(i)).has_point(l.spot(i)), "inside the screen")
			assert_true(KvSigns.LINES.has(l.TESTS[i][0]))
			assert_true(ResourceLoader.exists(l.TESTS[i][2]))
			assert_false(" " in l.TESTS[i][1], "one word")
		assert_eq(l.hit(s * 0.5), -1, "the middle of the picture opens nothing")
	l.free()
