extends "res://tests/test_case.gd"
## Clothes sculpted as one set (K-54): they fit all six people, keep to their size, change nothing in the night, and leave nothing behind.

const SIX := ["arjun", "meera", "p_ishan", "p_tara", "p_dev", "p_zoya"]
const RAIN := ["rain_coat", "rain_hat", "rain_boots", "rain_cistern"]


func _body(who := "arjun") -> KvBody:
	var b := KvBody.new()
	b.who = who
	b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
	add_child(b)
	b.place(Vector3.ZERO, 0.0)
	return b


func _all(b: KvBody, kinds: Array, level: int) -> Array:
	return kinds.map(func(k: String) -> ArrayMesh:
		KvSet.ready(b, k, level, true)
		return KvSet.mesh(b, k, level))


func _faces(m: ArrayMesh) -> int:
	return m.surface_get_array_index_len(0) / 3


func test_a_look_is_no_piece_that_lies_about() -> void:
	for k: String in KvSet.LOOKS:
		var p := KvSet.of(k)
		assert_false(KvWardrobe.PIECES.has(k), "%s: nobody finds it" % k)
		assert_false(KvClothes.KEEPS.has(k), k)
		assert_false(p.has("five"), "%s has no numbers: it helps nobody" % k)
		assert_true(p.slot in KvWardrobe.SLOTS)
		assert_eq(KvWardrobe.of(k), p, "but it can be put on")
		for part: String in p.parts:
			assert_true(KvSet.PLACE.has(part), part)
	for grade: Array in KvSeaChests.CLOTHES:
		for k: String in RAIN:
			assert_false(k in grade, "%s is in no chest" % k)


func test_a_look_lies_over_what_was_found() -> void:
	assert_eq(KvSet.over(["oilskin", "boots"], ["rain_coat"]), ["rain_coat", "boots"])
	assert_eq(KvSet.over(["oilskin"], []), ["oilskin"])
	assert_eq(KvSet.over([], RAIN).size(), 4, "one for each part of the body")
	assert_eq(KvSet.over(["nonsense"], ["more"]), [])


func test_it_fits_all_six() -> void:
	for who: String in SIX:
		var b := _body(who)
		b.wear(RAIN)
		var m := _all(b, RAIN, 1)
		var shirt: PackedVector3Array = b.mesh_of("cloth").surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var tall := b.worn.head().top
		var hat: AABB = m[1].get_aabb()
		assert_between(hat.end.y - tall, 0.03, 0.22, "%s: the hat sits on the head" % who)
		var low := INF                                                # what is before the face; the spout behind may hang lower
		for v: Vector3 in m[1].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if v.z > b.worn.head().front - 0.02 and absf(v.x) < 0.10:
				low = minf(low, v.y)
		assert_between(low, b.worn.head().eyes + 0.005, tall, "%s: and not before the eyes" % who)
		assert_between(m[2].get_aabb().position.y, -0.02, 0.01, "%s stands on the ground in the boots" % who)
		assert_true(m[3].get_aabb().get_center().z < b.bone_rest("neck01").z - 0.05, "%s carries it on the back" % who)
		var far := 0.0
		var body: PackedVector3Array = m[0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, body.size(), 41):
			var near := INF
			for v in shirt:
				near = minf(near, v.distance_squared_to(body[i]))
			far = maxf(far, sqrt(near))
		assert_true(far < 0.13, "%s: nothing hangs in the air (%.0f cm)" % [who, far * 100.0])
		b.free()


func test_it_keeps_to_its_size() -> void:
	var b := _body()
	b.wear(RAIN)
	var most := [18000, 7500, 2800]
	for level in 3:
		var sum: int = _all(b, RAIN, level).reduce(func(n: int, m: ArrayMesh) -> int: return n + _faces(m), 0)
		assert_true(sum <= most[level], "%s: %d faces" % [KvSet.LEVELS[level], sum])
	b.free()
	var bytes := 0
	for f in DirAccess.get_files_at(KvSet.DIR + "rainkeeper"):
		bytes += FileAccess.get_file_as_bytes(KvSet.DIR + "rainkeeper/" + f).size()
	assert_true(bytes < 1200 * 1024, "the set: %d KB" % (bytes / 1024))


func test_far_away_and_on_small_phones_it_is_coarser() -> void:
	assert_eq([KvSet.level_at(2.0, 2), KvSet.level_at(2.0, 1), KvSet.level_at(2.0, 0)], [0, 0, 1], "the near one never on Low")
	assert_eq([KvSet.level_at(8.0, 2), KvSet.level_at(12.0, 0), KvSet.level_at(40.0, 2)], [1, 2, 2])


func test_on_and_off_leaves_nothing_behind() -> void:
	var b := _body()
	b.wear([])
	b.wear(["oilskin"])
	b.wear([])
	await get_tree().process_frame
	var was := b.find_children("*", "", true, false).size()
	b.wear(RAIN)
	assert_eq(b.worn._sets.size(), 4)
	for slot: String in b.worn._sets:
		assert_eq((b.worn._sets[slot][0] as MeshInstance3D).mesh.get_surface_count(), 1, "one drawing for each part of the body")
	assert_false(b.part("shoes").visible, "a whole boot has no shoe in it")
	for i in 20:
		b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
	b.wear(["oilskin"])
	assert_true(b.part("shoes").visible)
	assert_eq(b.worn._sets.size(), 0)
	b.wear([])
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq(b.find_children("*", "", true, false).size(), was)
	b.free()


func test_from_your_own_eyes_nothing_is_in_the_way() -> void:
	var b := _body()
	b.wear(RAIN)
	b.see_from_eyes(true)
	for i in 10:
		b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
	var eyes := b.worn.head().eyes
	var coat: PackedVector3Array = _all(b, ["rain_coat"], 1)[0].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for v in coat:
		if v.z > 0.05 and v.y > eyes - 0.12:
			assert_true(false, "%s stands before the eyes" % v)
			break
	assert_true(b.skeleton.get_bone_global_pose(b.skeleton.find_bone("head")).basis.get_scale().x < 0.05 or not b.worn._sets.head[0].visible, "the hat isn't in the picture")
	b.free()


func test_a_flash_beside_you_finds_your_coat() -> void:
	var b := _body()
	for kinds: Array in [["oilskin", "gloves"], RAIN]:
		b.wear(kinds)
		for slot: String in b.worn._parts:
			for n: Node in b.worn._parts[slot]:
				if n is MeshInstance3D and n.skin:
					assert_true(n.extra_cull_margin <= 0.2, "%s: a wide box takes in lamps far away, and only eight count" % slot)
	b.free()


func test_helpers_never_wait_for_the_main_thread() -> void:
	var code := FileAccess.get_file_as_string("res://game/kv/things/clothes/kv_set.gd")
	for f: String in ["_cut", "_add", "_net", "_seat", "_seats", "_ring", "_deeper", "_known", "_keep", "_of_shirt"]:
		var from := code.find("static func %s(" % f)
		if from < 0:
			continue
		var body := code.substr(from, code.find("\n\n\n", from) - from)
		for word: String in ["load(", "surface_get", "ArrayMesh", "RenderingServer", "bone_rest", "mesh_of"]:
			assert_false(body.contains(word), "%s runs beside the game and asks for %s: that froze it once (K-54)" % [f, word])
	var all := SIX.map(_body)
	for b: KvBody in all:
		b.wear(RAIN)
	KvSet._meshes.clear()                                             # six people come nearer at the same moment
	KvSet._files.clear()
	KvSet._found.clear()
	var left := 0
	for turn in 1200:
		left = 0
		for b: KvBody in all:
			for k: String in RAIN:
				if not KvSet._meshes.has("%s %s 1" % [b.who, k]):
					KvSet.ready(b, k, 1)
					left += 1
		if left == 0:
			break
		await get_tree().process_frame
		OS.delay_msec(5)
	assert_eq(left, 0, "all of them are drawn at last")
	assert_eq(KvSet._work.size(), 0, "and nobody still works on it")
	for b: KvBody in all:
		b.free()


## Hat, collar and cistern give nobody a bigger or smaller target: the same bullets hit the same parts (the Lead's question, K-54).
func test_clothes_change_no_hit() -> void:
	var bare := _body()
	var dressed := _body()
	dressed.wear(["rain_coat", "rain_hat", "rain_cistern"])
	for b: KvBody in [bare, dressed]:
		b.place(Vector3.ZERO, 0.0)
		b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
	var parts := {}
	for i in 60:
		for x: float in [0.0, 0.12, 0.2, 0.28]:
			var from := Vector3(x, 0.05 + i * 0.035, -8.0)
			var hits := [bare, dressed].map(func(b: KvBody) -> Dictionary: return KvGuns.trace(null, from, Vector3.BACK, [["a", b.steps.pos, b.bone_at("head")]], ""))
			assert_eq(hits[0].part, hits[1].part, "at %s" % from)
			parts[hits[1].part] = true
	assert_true(parts.has("head") and parts.has("body") and parts.has("legs") and parts.has(""), "all parts were met, and the air above the head")
	bare.free()
	dressed.free()
