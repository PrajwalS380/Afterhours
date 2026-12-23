extends "res://tests/test_case.gd"
## K-06: the house maker runs, its files are read, and the real walker gets from the street to the top of each house.

const HOUSES := {"rukmini": "N4", "narrow": "T1", "frame": "T2", "row": "T3", "shed": "T4"}
static var _dir := ""


func _made() -> String:
	if _dir != "":
		return _dir
	var out: Array = []
	var dir := OS.get_user_data_dir().path_join("kv_houses_test")
	var args := [ProjectSettings.globalize_path("res://tools/kv/house/make.py"), "--out", dir]
	for n: String in HOUSES:
		args.append(ProjectSettings.globalize_path("res://tools/kv/house/examples/%s.json" % n))
	assert_eq(OS.execute("python3", args, out, true), 0, "the house maker says: %s" % [out])
	_dir = dir
	return dir


func _rules(part: String) -> void:
	var out: Array = []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/kv/house/test_house.py"), part], out, true)
	assert_eq(code, 0, "%s: %s" % [part, "".join(out).right(900)])


func test_every_rule_refuses_a_wrong_house() -> void:
	_rules("Rules")


func test_the_same_number_gives_the_same_file() -> void:
	_rules("Houses.test_same_number_same_file")


func test_no_piece_is_inside_out() -> void:
	_rules("Houses.test_shape")


func test_many_plots_give_a_house_or_a_reason() -> void:
	_rules("Houses.test_many_plots")


func test_rukmini_has_six_wires_and_two_drums() -> void:
	_rules("Houses.test_rukmini_has_what_the_chapter_says")


func test_marks_and_triangles() -> void:
	for n: String in HOUSES:
		var h := KvHouse.read(_made().path_join(HOUSES[n]))
		assert_true(h != null, n)
		if h == null:
			continue
		assert_eq(h.marks.problems, PackedStringArray(), n)
		assert_true(h.marks.all.size() >= 10, "%s has %d marks" % [n, h.marks.all.size()])
		var units := 3 if n == "row" else 1            # three houses in a row count as three
		assert_true(h.triangles / units <= 35000, "%s: %d triangles, a near house may have 35,000 on a middle phone" % [n, h.triangles])
		h.free()


func test_the_walker_climbs_every_house() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var climbed := 0
	for n: String in HOUSES:
		var h := KvHouse.read(_made().path_join(HOUSES[n]))
		var size: Dictionary = h.told.size
		var street := KvLanePlan.new().block("street", -6, size.wide + 6, -3, -size.up + 6 * size.slope, -size.deep - 6, 6, -size.slope)
		h.stand([street])
		var tree := (Engine.get_main_loop() as SceneTree)
		tree.root.add_child(h)
		var w := KvWalker.new()
		tree.root.add_child(w)
		var way: Array = h.told.walk
		w.place(Vector3(way[0][0], way[0][1] + 0.05, way[0][2]), 0.0)
		var stuck := -1
		for i in way.size():
			var to := Vector3(way[i][0], way[i][1], way[i][2])
			var t := 0
			while stuck < 0:
				var at := w.body.global_position
				var gap := Vector3(to.x - at.x, 0, to.z - at.z)
				if gap.length() < 0.2:
					if absf(at.y - to.y) > 0.3:
						stuck = i
						print("   %s, point %d: %.2f m high instead of %.2f" % [n, i, at.y, to.y])
					break
				t += 1
				if t > 400:
					stuck = i
					print("   %s: stuck on the way to point %d %s at %s" % [n, i, to, at])
					break
				w.eye.yaw = atan2(-gap.x, -gap.z)
				w.screen.move = Vector2(0, 1.0 if gap.length() > 0.6 else 0.5)
				await tree.physics_frame
		assert_eq(stuck, -1, "%s: the walker reaches the top" % n)
		climbed += 1 if stuck < 0 else 0
		w.free()
		h.free()
	assert_eq(climbed, HOUSES.size(), "houses climbed")


func test_every_lamp_hangs_on_a_meter_and_walls_know_their_coats() -> void:
	var h := KvHouse.read(_made().path_join(HOUSES.rukmini))
	var power: Array = h.marks.all.filter(func(m: KvMarks.Mark) -> bool: return m.data.kind == "power")
	assert_eq(power.size(), 1)
	var mine: Array = h.told.lamps.filter(func(l: Dictionary) -> bool: return l.meter == power[0].data.meter).map(func(l: Dictionary) -> String: return l.id)
	assert_eq(mine, power[0].data.lamps, "cut the meter and exactly these go out")
	assert_eq(h.told.lamps.size() - mine.size(), 1, "one lamp hangs on the neighbour's meter")
	var coats: PackedVector4Array = h.walls.get_shader_parameter("coats")
	var lists: PackedVector4Array = h.walls.get_shader_parameter("coat_lists")
	assert_eq(int(lists[0].x), 4, "white, green, blue, blue")
	assert_near(lists[0].y, 2.1, 0.001, "the last blue only as high as she could reach")
	assert_true(coats[0].z > coats[0].x and coats[3].x > 0.7, "newest first: blue, and white at the bottom")
	h.free()
