extends "res://tests/test_case.gd"
## The 24 pieces of clothing (K-32): each on a body, on a hook and folded, one for each part of the body, and quick to put on.


func _body(who := "arjun") -> KvBody:
	var b := KvBody.new()
	b.who = who
	b.steps.ground = func(_p: Vector3) -> Dictionary: return {"y": 0.0, "n": Vector3.UP}
	add_child(b)
	b.place(Vector3.ZERO, 0.0)
	return b


func test_there_are_24_pieces_with_five_numbers() -> void:
	assert_eq(KvWardrobe.PIECES.size(), 24)
	var words := {}
	for k: String in KvWardrobe.PIECES:
		var p := KvWardrobe.of(k)
		assert_true(p.slot in KvWardrobe.SLOTS, "%s goes on a part of the body" % k)
		assert_eq(p.five.size(), 5)
		for n: float in p.five:
			assert_between(n, 0, 10, k)
		words[p.word] = true
		assert_true(KvClothes.KEEPS.has(k) == (p.slot == "body"), "%s: the night knows what it keeps out" % k)
	assert_eq(words.size(), 24, "each has its own name")
	for like: Array in KvClothes.LIKE.values():
		for k: String in like:
			assert_true(KvClothes.KEEPS.has(k), k)


func test_found_coats_keep_the_rules_order() -> void:
	var seen := {}
	for k: String in KvClothes.KEEPS:
		var n: Dictionary = KvClothes.KEEPS[k]
		assert_true(n.rain <= KvClothes.KEEPS.oilskin.rain and n.wind <= KvClothes.KEEPS.oilskin.wind, "%s: nothing keeps out more than oilskin" % k)
		assert_true(n.warm <= KvClothes.KEEPS.wool.warm, "%s: nothing is warmer than wool" % k)
		if k != "":
			assert_true(minf(minf(n.rain, n.wind), n.warm) <= 0.55, "%s has a weakness" % k)
		var worth := snappedf(KvClothes.worth(k), 0.001)
		assert_false(seen.has(worth), "%s is worth as much as %s" % [k, seen.get(worth, "")])
		seen[worth] = k


func test_every_phone_hangs_the_same() -> void:
	var lists := []
	for i in 3:
		var c := KvClothes.new()
		c.plan = KvLanePlan.make()
		c.seed_ = [5, 5, 6][i]
		add_child(c)
		lists.append(c.hang.map(func(d: Dictionary) -> String: return "%s %s" % [d.kind, d.at]))
		c.queue_free()
	assert_eq(lists[0], lists[1])
	assert_true(lists[0] != lists[2], "another night, other clothes")


func test_every_piece_hangs_and_folds() -> void:
	for k: String in KvWardrobe.PIECES:
		for how in ["hung", "folded"]:
			var n := KvPieceShapes.thing(k, how)
			var m := n.mesh
			n.free()
			var box := m.get_aabb()
			var count: int = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size() / 3
			assert_between(count, 60, 6500, "%s %s: triangles" % [k, how])
			assert_true(box.size.length() > 0.12 and box.size.length() < 2.1, "%s %s is %s" % [k, how, box.size])
			for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]:
				if not v.is_finite() or v.length() < 0.9:
					assert_true(false, "%s %s has a broken point" % [k, how])
					break
			assert_true(how == "hung" or box.position.y > -0.01, "%s lies on the ground: %.3f" % [k, box.position.y])


func test_everything_can_be_worn_and_taken_off() -> void:
	for who in ["arjun", "p_zoya"]:
		var b := _body(who)
		var before := b.skeleton.get_child_count()
		for k: String in KvWardrobe.PIECES:
			b.wear([k])
			assert_eq(b.worn.on, {KvWardrobe.of(k).slot: k})
			b.move(1.0 / 30, Vector3.ZERO, 0.0, Vector3.ZERO)
		b.wear(["oilskin", "gloves", "boots", "scarf", "rucksack"])
		assert_eq(b.worn.on.size(), 5, "one piece for each part")
		b.wear([])
		assert_true(b.coat == null and b.worn.on.is_empty(), "nothing is left on")
		assert_eq(b.skeleton.get_child_count(), before, "and nothing hangs on the bones")
		b.queue_free()


func test_a_cape_never_lets_the_chest_through() -> void:
	var b := _body()
	for k in ["cape", "poncho", "tarp", "shawl"]:
		b.wear([k])
		for i in 60:
			b.move(1.0 / 30, Vector3(0, 0, i * 0.05), 0.0, Vector3(0, 0, 1.5))
		for p in b.coat.points:
			assert_true(p.is_finite() and p.y > 0.0 and p.y < 1.7 and Vector2(p.x, p.z).length() < 1.0, "%s: %s" % [k, p])
		for i in KvCoat.STRANDS:
			var p: Vector3 = b.coat.points[i * KvCoat.POINTS + 3]
			assert_true(Vector2(p.x, p.z).length() > 0.09, "%s: strand %d is inside the body: %s" % [k, i, p])
	b.queue_free()


func test_putting_on_is_quick() -> void:
	var a := _body("p_dev")
	var t0 := Time.get_ticks_usec()
	KvWorn.prepare(a, KvWardrobe.PIECES.keys())
	a.queue_free()
	print("WARDROBE: all made ready for one person in %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var b := _body("p_dev")
	var worst := 0.0
	var which := ""
	for k: String in KvWardrobe.PIECES:
		var t := Time.get_ticks_usec()
		b.wear([k])
		var ms := (Time.get_ticks_usec() - t) / 1000.0
		if ms > 3.0:
			print("WARDROBE: %s %.1f ms" % [k, ms])
		if ms > worst:
			worst = ms
			which = k
	print("WARDROBE: putting on takes at most %.1f ms (%s)" % [worst, which])
	assert_true(worst < 8.0, "%.1f ms for %s" % [worst, which])
	b.queue_free()
