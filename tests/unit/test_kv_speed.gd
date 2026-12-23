extends "res://tests/test_case.gd"
## K-01: the timetable, the sums and the parts of the speed test that need no screen.

const Speed := preload("res://game/kv/lab/speed.gd")


func test_the_test_takes_ten_minutes() -> void:
	assert_near(KvSpeedPlan.total_s(), 600.0, 0.001)
	assert_eq(KvSpeedPlan.at(0.0).id, "warm")
	assert_eq(KvSpeedPlan.at(599.9).id, "heat")
	assert_eq(KvSpeedPlan.at(600.0).i, -1)
	for s: Array in KvSpeedPlan.STAGES:
		assert_true(float(s[1]) > KvSpeedPlan.SETTLE_S * 2.0, "%s has time to measure" % s[0])
		assert_true(s[2] == "" or KvSpeedPlan.CLASSES.has(s[2]), s[0])


func test_the_loads_are_those_of_the_plan() -> void:
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/kaalvansh/contracts/7_budget.json"))
	for c: String in KvSpeedPlan.CLASSES:
		var k: Dictionary = KvSpeedPlan.CLASSES[c]
		assert_near(k.all_tris_k, b.tris_k[c][0], 0.001)
		assert_near(k.tris_k, b.tris_k[c][2], 0.001)
		assert_near(k.all_draws, b.draws[c][0], 0.001)
		assert_near(k.draws, b.draws[c][2], 0.001)


func test_the_sums() -> void:
	var n := PackedFloat32Array()
	for i in 100:
		n.append(100 - i)
	assert_near(KvSpeedPlan.share(n, 0.5), 50.0, 0.001)
	assert_near(KvSpeedPlan.share(n, 0.95), 95.0, 0.001)
	assert_near(KvSpeedPlan.share(n, 1.0), 100.0, 0.001)
	assert_near(KvSpeedPlan.share(PackedFloat32Array(), 0.5), 0.0, 0.001)
	assert_eq(KvSpeedPlan.deciding_ms({"gpu": 6.0, "cpu": 9.0, "frame": 16.6}), [9.0, "chip"])
	assert_eq(KvSpeedPlan.deciding_ms({"gpu": 0.0, "cpu": 9.0, "frame": 16.6}), [16.6, "frame"])
	assert_eq(KvSpeedPlan.verdict(8.0, 8.0), "fits")
	assert_eq(KvSpeedPlan.verdict(9.9, 8.0), "tight")
	assert_eq(KvSpeedPlan.verdict(10.1, 8.0), "too heavy")


func test_heat_and_phone_class() -> void:
	var cool := {"t": 10.0, "status": 1, "battery": 36.0}
	assert_near(KvSpeedPlan.warm_after_s([cool]), -1.0, 0.001)
	assert_near(KvSpeedPlan.warm_after_s([cool, {"t": 300.0, "status": 2, "battery": 38.0}]), 300.0, 0.001)
	assert_near(KvSpeedPlan.warm_after_s([cool, {"t": 200.0, "status": -1, "battery": 41.2}]), 200.0, 0.001)
	assert_eq(KvSpeedPlan.class_for(3.7), "weak")
	assert_eq(KvSpeedPlan.class_for(5.6), "middle")
	assert_eq(KvSpeedPlan.class_for(7.4), "strong")
	assert_eq(KvSpeedPlan.class_for(0.0), "middle", "unknown")


func test_sixty_houses_with_the_planned_triangles() -> void:
	var t := KvSpeedTown.new()
	add_child(t)
	for c: String in KvSpeedPlan.CLASSES:
		t.load_class(c, "all")
		assert_eq(t._houses.get_children().filter(func(n: Node) -> bool: return n.get_child_count() > 0).size(), 60, c)
		for v: String in ["near", "middle"]:
			var want: Array = KvSpeedPlan.CLASSES[c][v]
			var pieces := t._panels(want[0] * 1000, want[1])
			assert_eq(pieces.size(), want[1])
			var tris := 0
			for m: ArrayMesh in pieces:
				tris += m.surface_get_array_len(0) / 3
			assert_between(tris / 1000.0, want[0] * 0.8, want[0] * 1.05, "%s %s" % [c, v])
		t.walk(0.5)
	t.free()


func test_a_square_is_written_loaded_and_removed() -> void:
	var t := KvSpeedTown.new()
	add_child(t)
	var s := KvSpeedSquares.new()
	add_child(s)
	assert_true(s.prepare(t, 1) > 1.0, "a square has a real size")
	s.ask()
	for i in 900:
		await get_tree().process_frame
		if not s.loads.is_empty():
			break
		OS.delay_msec(5)
	assert_eq(s.loads.size(), 1)
	assert_eq(s.get_child(0).get_child_count(), KvSpeedSquares.HOUSES)
	s.free()
	t.free()
	KvSpeedSquares.delete_files()
	assert_false(FileAccess.file_exists(KvSpeedSquares.DIR.path_join("square_0.scn")))


func test_the_table_has_every_part() -> void:
	var stage := KvSpeedPlan.sums([10.0, 12.0], [5.0, 6.0], [1.0, 1.0])
	stage.merge({"id": "weak", "class": "weak", "draws": 108, "tris_k": 143, "own_mb": 500, "picture_mb": 100, "free_mb": 900})
	var words := Speed.table({"stages": [stage], "heat": [{"t": 5.0, "stage": "weak", "status": 0, "headroom": 0.4, "battery": 31.0, "frame": 10.0, "own_mb": 500}],
		"loads": [{"ms": 800.0, "read": 600.0, "hang_worst": 4.0}]})
	assert_true("weak,weak,10.00,12.00,12.00,5.00,1.00,108,143" in words)
	assert_true("5,weak,0,0.40,31.0" in words)
	assert_true("1,800,600,4.0" in words)


func test_two_pictures_are_compared() -> void:
	var a := Image.create(20, 20, false, Image.FORMAT_RGB8)
	var b := a.duplicate() as Image
	assert_near(KvSpeedProbe.difference(a, b), 0.0, 0.001)
	b.fill_rect(Rect2i(0, 0, 6, 6), Color(0.5, 0.5, 0.5))
	assert_true(KvSpeedProbe.difference(a, b) > 100.0)
