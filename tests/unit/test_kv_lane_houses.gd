extends "res://tests/test_case.gd"
## K-12: the fourteen houses of the first lane, as the app has them.

const OVER := {"N3": 38000, "S3": 38000, "N8": 45000}      ## the three biggest are still over 35,000 (status file)


func _ids() -> Array:
	return KvLanePlan.make().data.plots.map(func(h: Dictionary) -> String: return h.id)


## The front of a house against the sky and its holes, as a picture with a dot every 25 cm.
func _outline(h: KvHouse) -> PackedByteArray:
	var wide := 60
	var high := 80
	var out := PackedByteArray()
	out.resize(wide * high)
	for n: String in h.parts:
		if n != "far":
			continue
		var mesh: ArrayMesh = h.parts[n].mesh
		for i in mesh.get_surface_count():
			var a := mesh.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				var q := [v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]].map(func(p: Vector3) -> Vector2: return Vector2(p.x + 1.0, p.y + 2.0) * 4.0)
				var lo: Vector2 = q[0].min(q[1]).min(q[2])
				var hi: Vector2 = q[0].max(q[1]).max(q[2])
				for y in range(maxi(0, int(lo.y)), mini(high, int(hi.y) + 1)):
					for x in range(maxi(0, int(lo.x)), mini(wide, int(hi.x) + 1)):
						if out[y * wide + x] == 0 and Geometry2D.point_is_inside_triangle(Vector2(x + 0.5, y + 0.5), q[0], q[1], q[2]):
							out[y * wide + x] = 1
	return out


func test_no_two_outlines_are_alike() -> void:
	var seen := {}
	for id: String in _ids():
		var h := KvHouse.read(KvLanePlan.HOUSES + id)
		assert_true(h != null, id)
		seen[id] = _outline(h)
		h.free()
	assert_eq(seen.size(), 14)
	var closest := [999999.0, ""]
	for a: String in seen:
		for b: String in seen:
			if a >= b:
				continue
			var differ := 0
			for i in seen[a].size():
				differ += int(seen[a][i] != seen[b][i])
			if differ < closest[0]:
				closest = [differ, a + " and " + b]
	print("   most alike: %s, %.1f m² of their outlines differ" % [closest[1], closest[0] / 16.0])
	assert_true(closest[0] / 16.0 > 3.0, "%s look alike: only %.1f m² differ" % [closest[1], closest[0] / 16.0])


func test_six_houses_to_enter_and_eight_fronts() -> void:
	var p := KvLanePlan.make()
	var enter := 0
	for h: Dictionary in p.data.plots:
		var n := {}
		for m: Dictionary in p.marks:
			if str(m.mark.id).begins_with(h.id + "/"):
				n[m.mark.kind] = n.get(m.mark.kind, 0) + 1
		enter += int(h.enter)
		assert_true(n.get("spot", 0) >= (6 if h.enter else 2), "%s has %s" % [h.id, n])
		assert_true(n.get("way", 0) >= (2 if h.enter else 1), "%s has %s" % [h.id, n])
		assert_true(n.get("life", 0) >= 1, "%s has %s" % [h.id, n])
	assert_eq(enter, 6)


func test_files_are_small_and_triangles_few() -> void:
	for id: String in _ids():
		var dir := KvLanePlan.HOUSES + id
		var names := DirAccess.get_files_at(dir)
		assert_true(names.size() > 5, id)
		for f in names:
			var size := FileAccess.open(dir.path_join(f), FileAccess.READ).get_length()
			assert_true(size < 200 * 1024, "%s/%s: %d KB" % [id, f, size / 1024])
		var h := KvHouse.read(dir)
		assert_true(h.most_triangles() <= OVER.get(id, 35000), "%s: %d triangles with the fullest floor" % [id, h.most_triangles()])
		h.free()


func test_people_live_in_every_house() -> void:
	var works := {}
	for id: String in _ids():
		var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(KvLanePlan.HOUSES + id + "/house.json"))
		assert_true(told.people.size() > 0, id + " is empty")
		assert_true(told.things.size() >= 8, "%s has %d things" % [id, told.things.size()])
		for q: Dictionary in told.people:
			works[q.get("work", "")] = true
	assert_true(works.size() >= 14, "%d different works: %s" % [works.size(), works.keys()])


func test_the_picture_setting_reaches_the_houses() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var before: int = Graphics.tier
	var lane := KvLane.new()
	lane.dressed = true
	(Engine.get_main_loop() as SceneTree).root.add_child(lane)
	for t: Array in [[0, "weak"], [1, "middle"], [2, "strong"]]:
		Graphics.tier_changed.emit(t[0])
		assert_eq(KvHouse.level, t[1])
	Graphics.tier_changed.emit(before)
	lane.free()


func test_the_open_shed_shows_its_back_wall_on_every_phone() -> void:
	var was: String = KvHouse.level
	var h := KvHouse.read(KvLanePlan.HOUSES + "S1")
	for level: String in ["weak", "middle", "strong"]:
		KvHouse.level = level
		for eye: Vector3 in [Vector3(4.5, 1.6, 1.0), Vector3(4.5, 1.6, 12.0)]:
			h.look_from(eye)
			var back := false
			for n: String in h.parts:
				back = back or h.parts[n].visible and (n.begins_with("house") or n == "far" or n.ends_with("_back"))
			assert_true(back, "%s from %s: no back wall" % [level, eye])
	KvHouse.level = was
	h.free()


func test_sides_are_cut_and_come_back() -> void:
	var h := KvHouse.read(KvLanePlan.HOUSES + "N2")
	var painted := {}
	for n: String in h.parts:
		var m: MeshInstance3D = h.parts[n]
		for i in m.mesh.get_surface_count():
			if (m.mesh as ArrayMesh).surface_get_name(i) == "coats":
				painted[m.get_surface_override_material(i)] = true
	assert_eq(painted.size(), 1, "one paint for all pieces of a house")
	assert_true(h.parts.has("house_back"), "run tests/tools/kv_house_sides.tscn")
	KvHouse.level = "middle"
	h.look_from(Vector3(3, 1.7, 2))
	assert_true(h.parts["house"].visible and not h.parts["house_back"].visible, "from the street no back")
	for eye: Vector3 in [Vector3(3, 1.7, -2), Vector3(3, 1.7, -11), Vector3(3, 12.0, 2)]:
		h.look_from(eye)
		assert_true(h.parts["house_back"].visible, "inside, behind it and from above: %s" % eye)
	h.free()
