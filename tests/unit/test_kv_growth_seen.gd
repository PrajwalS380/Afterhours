extends "res://tests/test_case.gd"
## Plants that houses hide aren't drawn (K-64), and nothing is missing when one turns round or steps into the open.


func _drawn(g: KvGrowth) -> int:
	var n := 0
	for id: String in g._many:
		if id != "palm shade" and g._many[id].visible:
			n += g._many[id].multimesh.visible_instance_count
	return n


func test_every_plot_is_in_the_table() -> void:
	var t := KvGrowth.table()
	for q: Array in KvGrowth.all():
		assert_true(t.plots.has(Vector2i(floori(q[1] / KvGrowth.CELL), floori(q[3] / KvGrowth.CELL))), "made before the plants moved: run tools/kv/island/seen.py")
	assert_eq(t.of.size(), int(KvGrowth.SEEN_IN.size.x / KvGrowth.SPOT) * int(KvGrowth.SEEN_IN.size.y / KvGrowth.SPOT) * 2)
	for i: int in t.of:
		if i >= t.rows.size():
			assert_true(false, "a spot without a row")
			break


func test_between_houses_few_are_drawn_and_outside_all() -> void:
	var g := KvGrowth.new()
	var lane := Vector3(45, 3.0, 0)
	g.see(lane)
	var all := _drawn(g)
	g.ground = func(_x: float, _z: float) -> float: return 1.3
	g.see(lane)
	var few := _drawn(g)
	assert_true(few * 2 < all, "%d of %d in the lane" % [few, all])
	g.see(Vector3(45, 20.0, 0))
	assert_eq(_drawn(g), all, "from high up all are there")
	g.see(Vector3(250, 3.0, 0))
	assert_true(_drawn(g) > 0, "and off the table")
	g.free()


func test_turning_round_brings_them_at_once() -> void:
	var g := KvGrowth.new()
	g.ground = func(_x: float, _z: float) -> float: return 1.3
	var at := Vector3(104, 3.0, 37)
	g.see(at, Vector2(-1, 0))
	g.see(at, Vector2(1, 0))
	var now := _drawn(g)
	g._seen = Vector3.INF
	g.see(at, Vector2(1, 0))
	assert_eq(now, _drawn(g))
	assert_true(now > 0, "the hill beyond the street's end")
	g.free()


func test_grass_rests_on_paving_only() -> void:
	assert_true(not KvGrowth.grassy(Vector2(45, 0), 10.0), "in the lane")
	assert_true(not KvGrowth.grassy(Vector2(31, 60), 10.0), "in the port")
	assert_true(KvGrowth.grassy(Vector2(109, 60), 10.0), "at its edge")
	assert_true(KvGrowth.grassy(Vector2(250, 0), 10.0), "on the island")
	assert_true("vec4(-4.2, -17.6, 129.0, 17.6)" in FileAccess.get_file_as_string("res://game/kv/world/island/kv_leaves.gdshader") and "vec4(-18.0, 17.6, 107.0, 229.0)" in FileAccess.get_file_as_string("res://game/kv/world/island/kv_leaves.gdshader"))


## 180 degrees in 0.3 s at 30 pictures a second, and each picture is drawn with the plants chosen for the one before.
func test_a_fast_turn_shows_no_gap() -> void:
	var g := KvGrowth.new()
	var at := Vector3(250, 12.0, 0)
	var spin := PI / 9.0
	var missing := 0
	for k in 20:
		g.see(at, Vector2.from_angle(k * spin))
		var there := PackedVector2Array()
		for id: String in ["palm 0", "palm 1", "palm 2", "palm 3"]:
			var b: PackedFloat32Array = g._put[id]
			for i in b.size() / 12:
				there.append(Vector2(b[i * 12 + 3], b[i * 12 + 11]))
		var sees := Vector2.from_angle((k + 1) * spin)
		for c: Array in g._cells:
			for q: Array in c[1]:
				var to: Vector2 = q[1] - Vector2(at.x, at.z)
				if int(q[0]) == KvGrowth.PALM and absf(sees.angle_to(to)) < deg_to_rad(62.0):
					var gap := INF
					for p in there:
						gap = minf(gap, p.distance_squared_to(q[1]))
					missing += int(gap > 0.25)
	assert_eq(missing, 0, "palms that come late")
	g.free()
