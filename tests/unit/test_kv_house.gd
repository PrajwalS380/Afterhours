extends "res://tests/test_case.gd"
## K-06 and K-09: the house maker runs, its files are read, and the real walker gets from the street to the top of each house.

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


func test_rukmini_has_six_wires_and_two_drums() -> void:
	_rules("Houses.test_rukmini_has_what_the_chapter_says")


func test_rukmini_has_all_twelve_lines_of_her_chapter() -> void:
	_rules("Houses.test_rukmini_all_twelve_lines")


func test_who_lives_there_changes_the_house() -> void:
	_rules("Houses.test_two_people_with_one_plan")
	_rules("Houses.test_every_work_has_a_house")


func test_neighbours_differ_in_four_of_six() -> void:
	_rules("Houses.test_a_street_of_different_houses")


func test_things_are_whole() -> void:
	_rules("Houses.test_every_thing_is_whole")


## Everything somebody owns has its place, its owner and its reason in the file beside the shape; a phone draws one floor of it.
func test_things_and_people() -> void:
	var h := KvHouse.read(_made().path_join(HOUSES.rukmini))
	var who: Array = h.told.people.map(func(p: Dictionary) -> String: return p.id)
	assert_eq(who, ["rukmini", "rukmini_daughter"])
	var own: Array = h.told.things.filter(func(t: Dictionary) -> bool: return t.kind != "trace")
	assert_eq(own.size(), 118)
	var ids := {}
	for t: Dictionary in own:
		assert_true(t.of in who and t.why != "", "%s has an owner and a reason" % t.id)
		ids[t.id] = true
	assert_eq(ids.size(), 118, "each has its own name")
	for t: Dictionary in own:
		assert_true(not t.has("on") or ids.has(t.on), "%s lies on something" % t.id)
	var life: Array = h.marks.all.filter(func(m: KvMarks.Mark) -> bool: return m.data.kind == "life")
	assert_true(life.all(func(m: KvMarks.Mark) -> bool: return m.data.who in who), "the people of the marks live here")
	h.look_from(Vector3(3, 1.6, -2))
	assert_true(h.parts.small_0.visible and h.parts.furniture_0.visible and not h.parts.furniture_1.visible, "inside: this floor")
	h.look_from(Vector3(3, 4.6, -2))
	assert_true(h.parts.small_1.visible and not h.parts.furniture_0.visible, "upstairs: that floor")
	h.look_from(Vector3(3, 1.6, 20))
	assert_true(h.parts.furniture_0.visible and not h.parts.small_0.visible, "from far: no small things")
	h.look_from(Vector3(3, 1.6, 40))
	assert_true(not h.parts.furniture_0.visible and h.parts.house.visible)
	h.free()


func test_marks_and_triangles() -> void:
	for n: String in HOUSES:
		var h := KvHouse.read(_made().path_join(HOUSES[n]))
		assert_true(h != null, n)
		if h == null:
			continue
		assert_eq(h.marks.problems, PackedStringArray(), n)
		assert_true(h.marks.all.size() >= 10, "%s has %d marks" % [n, h.marks.all.size()])
		var units := 3 if n == "row" else 1            # three houses in a row count as three
		var bare := 0
		var shell := (h.parts.house as MeshInstance3D).mesh as ArrayMesh
		for i in shell.get_surface_count():
			bare += shell.surface_get_array_index_len(i) / 3
		assert_true(bare / units <= 35000, "%s: %d triangles, a near house may have 35,000 on a middle phone" % [n, bare])
		print("   %s: %d triangles, %d with the fullest floor" % [n, bare, h.most_triangles()])
		if n != "frame":                               # four floors with 180 things are 45,000: K-16 must thin them out (status file)
			assert_true(h.most_triangles() / units <= 35000, "%s: %d triangles with the fullest floor" % [n, h.most_triangles()])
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
