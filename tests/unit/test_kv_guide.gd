extends "res://tests/test_case.gd"
## The silent guide: it shows only who hesitates, and only what they haven't done yet.


func test_it_helps_only_who_hesitates() -> void:
	await get_tree().process_frame
	var kept: Variant = Settings.get_value("profile", "kv_learned")
	Settings.set_value("profile", "kv_learned", "")
	KvWake.wanted = false
	var n := KvNight.new()
	n.case.book.file = "user://test_kv_guide.json"
	DirAccess.remove_absolute(n.case.book.file)
	get_tree().root.add_child(n)
	for i in 4:
		await get_tree().physics_frame
	var g := n.guide
	g.set_process(false)
	g._process(1.0)
	assert_eq(g.showing, "", "not at once")
	g._process(3.0)
	assert_eq(g.showing, "walk")
	assert_true(g._light.visible, "light at the board")
	for i in 8:
		n.walker.body.global_position.x += 0.2
		g._process(0.03)
	assert_true(g.learned.has("walk") and g.showing == "", "you did it: gone")
	g._process(4.0)
	assert_eq(g.showing, "look")
	for i in 8:
		n.walker.eye.yaw += 0.1
		g._process(0.03)
	g._process(4.0)
	assert_eq(g.showing, "", "nothing left to show")
	assert_eq(str(Settings.get_value("profile", "kv_learned")), "walk,look", "and it's kept")
	n.case.find("c0")
	assert_true(g.wants_board(), "the watch lies there now")
	n.case.came_back(false)
	assert_true(g.wants_board(), "who looked away has to go back")
	n.case.came_back(true)
	g._process(0.1)
	assert_false(g._light.visible, "done here")
	n.free()
	Settings.set_value("profile", "kv_learned", kept)
