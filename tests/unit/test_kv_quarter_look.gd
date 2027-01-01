extends "res://tests/test_case.gd"
## How the port quarter looks (K-37): its houses stand where the plan says, no two neighbours are alike, nothing sticks out
## into a way, and a phone draws few things of it.

var _lane: KvLane


func _built() -> KvLane:
	_lane = KvLane.new()
	_lane.quarter = true
	_lane.dressed = true
	_lane.solid = false
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)
	return _lane


func test_every_plot_has_its_house() -> void:
	await Engine.get_main_loop().process_frame
	var sum := 0
	for id: String in KvQuarterLook.ids():
		var dir := KvQuarterLook.HOUSES + id
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + "/house.json"))
		var p := KvQuarterLook.plot(id)
		assert_near(told.size.wide, p.x1 - p.x0, 0.01, id + " is as wide as its plot")
		assert_near(told.size.deep, p.z1 - p.z0, 0.01, id + " is as deep as its plot")
		assert_eq(int(told.size.storeys), int(p.floors), id + " floors")
		assert_true(KvQuarterLook.row_of(id) != "", id + " belongs to a row")
		for f in ResourceLoader.list_directory(dir):
			if f.ends_with(".res"):
				sum += FileAccess.get_file_as_bytes(dir + "/" + f).size()
		for n: String in ["near", "middle"]:
			assert_true(ResourceLoader.exists(dir + "/" + n + ".res"), id + " " + n)
	assert_true(sum < 40 * 1024 * 1024, "the quarter's houses take %d MB" % (sum / 1048576))


func test_no_two_neighbours_are_alike() -> void:
	await Engine.get_main_loop().process_frame
	var list := KvQuarterLook.ids()
	for i in list.size() - 1:
		var a := KvQuarterLook.plot(list[i])
		var b := KvQuarterLook.plot(list[i + 1])
		if list[i][0] != list[i + 1][0]:
			continue
		var x: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KvQuarterLook.HOUSES + list[i] + "/house.json"))
		var y: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KvQuarterLook.HOUSES + list[i + 1] + "/house.json"))
		var c: Array = x.coats[x.front].coats[0]
		var d: Array = y.coats[y.front].coats[0]
		var gap := Vector3(c[0] - d[0], c[1] - d[1], c[2] - d[2]).length()
		assert_true(gap > 0.1 or a.floors != b.floors, "%s and %s differ in colour or in height" % [list[i], list[i + 1]])
		assert_true(gap > 0.04, "%s and %s have the same paint" % [list[i], list[i + 1]])


func test_nothing_sticks_out_into_a_way() -> void:
	await Engine.get_main_loop().process_frame
	for id: String in KvQuarterLook.ids():
		var h := KvHouse.read(KvQuarterLook.HOUSES + id)
		var s: Dictionary = h.told.size
		var worst := 0.0
		for n: String in h.parts:
			var m: ArrayMesh = (h.parts[n] as MeshInstance3D).mesh
			for i in m.get_surface_count():
				for v: Vector3 in m.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
					var street: float = -s.up - s.slope * v.x
					if v.y > street and v.y < street + 2.2:
						worst = maxf(worst, maxf(maxf(v.z, -s.deep - v.z), maxf(-v.x, v.x - s.wide)))
		assert_true(worst <= 0.355, "%s sticks out %.2f m below 2.2 m" % [id, worst])
		h.free()


func test_a_phone_draws_few_things_of_it() -> void:
	await Engine.get_main_loop().process_frame
	var was := Graphics.tier
	var lane := _built()
	var q := lane.quarter_look
	assert_true(q != null)
	assert_eq(q.houses.size(), 31)
	for b in lane.find_children("*", "MeshInstance3D", true, false):
		if b.has_meta("group"):
			assert_true(b.get_meta("group") not in KvQuarterLook.ids(), "no grey block of %s is left" % b.get_meta("group", ""))
	for tier in 3:
		Graphics.tier = tier
		var most := 0
		var where := Vector3.ZERO
		for at: Vector2 in _places():
			var eye := Vector3(at.x, KvQuarterPlan.height(lane.plan, at.x) + 1.6, at.y)
			q.look_from(eye)
			var c := _draws(q)
			if c > most:
				most = c
				where = eye
		print("QUARTER tier %d: at most %d draws, at %s, all round" % [tier, most, where])
		if tier < 2:
			assert_true(most <= 90 * 2, "tier %d: %d draws all round; a picture sees less than half" % [tier, most])
	Graphics.tier = 1
	q.look_from(Vector3(50, 4, 78))
	assert_true((q.houses.R3 as KvHouse).visible)
	assert_true((q.houses.R3.parts.near as Node3D).visible, "beside you the near version")
	assert_false((q.houses.R3.parts.middle as Node3D).visible)
	assert_true((q.houses.R5.parts.middle as Node3D).visible, "a few doors on the middle one")
	assert_true((q.houses.R8.parts.far as Node3D).visible and not (q.houses.R8.parts.middle as Node3D).visible, "down the street the far one")
	q.look_from(Vector3(50, 4, 200))
	var in_sight := 0
	for id: String in q.houses:
		var h: KvHouse = q.houses[id]
		if not h.visible:                                    # behind others (KvSeen)
			continue
		in_sight += 1
		var shown := h.parts.keys().filter(func(n: String) -> bool: return h.parts[n].visible and n != "outside")
		assert_eq(shown, ["far"], "from 100 m away %s is one small mesh" % id)
	assert_between(in_sight, 1, 30, "some are hidden, but not all")
	q.look_from(Vector3(41, 4.5, 70))
	assert_true((q.houses.R2.parts.house as Node3D).visible, "in the rope maker's room every surface is its own")
	assert_false((q.houses.R2.hides as Node3D).visible, "and nothing hides it")
	Graphics.tier = was


func _places() -> Array:
	var out := []
	for x in range(-9, 105, 6):
		out.append(Vector2(x, 78))
	for x in range(30, 101, 6):
		out.append(Vector2(x, 37.5))
		out.append(Vector2(x, 60.5))
	for z in range(20, 225, 12):
		out.append(Vector2(-9, z))
	return out


func _draws(q: KvQuarterLook) -> int:
	var c := 0
	for m: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		if m.is_visible_in_tree():
			c += m.mesh.get_surface_count()
	return c


func test_the_windows_go_dark_with_the_citys_wire() -> void:
	await Engine.get_main_loop().process_frame
	var lane := _lane if is_instance_valid(_lane) else _built()
	var near: MeshInstance3D = lane.quarter_look.houses.R3.parts.near
	lane.lights.dim("line/city", 0.0)
	assert_eq((near.get_instance_shader_parameter("room_light") as Color).a, 0.0)
	lane.lights.dim("line/city", 1.0)
	assert_true((near.get_instance_shader_parameter("room_light") as Color).a > 0.5)
	assert_eq(lane.quarter_look.quay.cranes.size(), 2, "two cranes, whose upper parts can turn")
	lane.free()


## The test robot of the lane (K-04), small and tall, in the two stretches where the workshops are.
func test_small_and_tall_bodies_use_the_streets_and_the_workshops() -> void:
	await Engine.get_main_loop().process_frame
	var all := KvLanePlan.make(true)
	for part: Array in [[54.0, Vector2(50, 60.5), ["M2"], [Vector2(50, 37.5), Vector2(35, 45), Vector2(85, 45), Vector2(97, 60.5)]],
			[78.0, Vector2(50, 78), ["R2", "R5", "R7", "T2", "T5"], [Vector2(0, 78), Vector2(103, 78), Vector2(35, 70), Vector2(85, 70)]]]:
		var plan := KvLanePlan.new()
		for b in all.blocks:
			if b.hi.z > part[0] - 18.0 and b.lo.z < part[0] + 18.0:
				var c := KvLanePlan.Block.new()
				c.name = b.name
				c.lo = b.lo - Vector3(0, 0, part[0])
				c.hi = b.hi - Vector3(0, 0, part[0])
				c.dx = b.dx
				c.dz = b.dz
				c.flat = b.flat
				plan.blocks.append(c)
		for tall: float in [1.45, 1.95]:
			var w := KvLaneWalk.body(plan, tall)
			var from: Vector2 = part[1]
			w.walk_from(Vector3(from.x, KvQuarterPlan.height(all, from.x), from.y - part[0]))
			var goals: Array = part[3].duplicate()
			for id: String in part[2]:
				var p := KvQuarterLook.plot(id)
				goals.append(Vector2((p.x0 + p.x1) * 0.5, (p.z0 + p.z1) * 0.5))
				for d: Array in p.doors:
					goals.append(KvQuarterPlan.door(p, d, -1.0))
			for g: Vector2 in goals:
				assert_true(w.been(Vector3(g.x, all.level(g.x, g.y), g.y - part[0])), "%.2f m tall gets to %s" % [tall, g])


## On every picture setting one sees from door to door through a workshop: no wall that only one version has.
func test_every_version_of_a_workshop_is_one_room() -> void:
	await Engine.get_main_loop().process_frame
	for id: String in KvQuarterLook.workshops():
		var h := KvHouse.read(KvQuarterLook.HOUSES + id)
		var s: Dictionary = h.told.size
		for n: String in h.parts:
			if n.get_slice("~", 0) not in ["house", "near"]:
				continue
			var tm := (h.parts[n] as MeshInstance3D).mesh.generate_triangle_mesh()
			for x: float in [0.33, 0.5]:
				for y: float in [1.2, 2.0]:
					var a := Vector3(s.wide * x, y, -0.5)
					var b := Vector3(s.wide * x, y, 0.5 - s.deep)
					var hit := tm.intersect_segment(a, b)
					var back := tm.intersect_segment(b, a)
					assert_true(hit.is_empty() and back.is_empty(), "%s %s: a wall in the room at %s" % [id, n, hit.get("position", back.get("position", Vector3.ZERO))])
		h.free()
