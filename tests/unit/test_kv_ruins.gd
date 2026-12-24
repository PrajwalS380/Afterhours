extends "res://tests/test_case.gd"
## Shelters that fail (K-29): five kinds, three signs each, pieces that fall and stay, and no long picture at the moment it breaks.


func _lane() -> KvLane:
	var lane := KvLane.new()
	lane.dressed = true
	add_child(lane)
	return lane


func _count(r: KvRuin) -> Array:
	var free := 0
	var low := 0
	for i in r.pieces.all.size():
		if r.pieces.is_free(i):
			free += 1
			var o := r.pieces.where(i).origin
			low += int(o.y < 1.2 or r is KvRuinTin and Vector2(o.x - r.house.told.size.wide * 0.5, o.z).length() > 4.5)      # the wind takes tin away, sometimes onto the next roof
	return [free, low]


func test_every_shelter_breaks_in_its_own_way() -> void:
	KvRuinSounds.wait()
	var lane := _lane()
	var ruins := KvRuins.new()
	add_child(ruins)
	var t0 := Time.get_ticks_usec()
	ruins.setup(lane)
	print("RUINS: made in %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var first := 0.0
	var kinds := {}
	for id: String in KvRuins.OF:
		kinds[ruins.kind(id)] = true
	assert_eq(kinds.size(), 5, "five kinds")
	for p: Array in KvShelters.PLACES:
		assert_true(ruins.all.has(p[0]), "%s can break" % p[0])
	await get_tree().physics_frame
	var worst := 0.0
	for id: String in ruins.all:
		var r: KvRuin = ruins.all[id]
		assert_false(r.is_processing(), "%s costs nothing before its first sign" % id)
		for n in [1, 2, 3]:
			var t1 := Time.get_ticks_usec()
			ruins.sign_(id, n)
			first = maxf(first, (Time.get_ticks_usec() - t1) / 1000.0)
			assert_eq(r.stage, n)
			assert_true(r.voice.stream != null and r.voice.playing, "%s: sign %d is heard" % [id, n])
			for i in 8:
				await get_tree().physics_frame
		var t := Time.get_ticks_usec()
		ruins.fall(id)
		worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
	print("RUINS: the break itself takes at most %.1f ms here, a sign %.1f ms" % [worst, first])
	assert_true(worst < 12.0, "%.1f ms for a break" % worst)
	for i in 30 * 9:
		await get_tree().physics_frame
	for id: String in ruins.all:
		var r: KvRuin = ruins.all[id]
		var c := _count(r)
		assert_true(c[0] >= 3, "%s: %d pieces came loose" % [id, c[0]])
		assert_true(c[1] >= c[0] - 2, "%s: %d of %d pieces lie low, or have flown off" % [id, c[1], c[0]])
		assert_eq(r.stage, 4)
	for i in 30 * 12:
		await get_tree().physics_frame
	for id: String in ruins.all:
		var r: KvRuin = ruins.all[id]
		for i in r.pieces.all.size():
			var y := r.pieces.where(i).origin.y
			assert_true(not r.pieces.is_free(i) or id in ["S1", "N1"] or y > 0.0 and y < 1.6, "%s: piece %d lies at %.2f m, on the floor or on furniture" % [id, i, y])
		assert_true(r.pieces.resting(), "%s has come to rest" % id)
		assert_false(r.is_processing(), "%s costs nothing any more" % id)
		if r.house.get("_hole"):
			assert_eq(r.house._hole.hole_open, 1.0, "%s keeps its hole" % id)
	ruins.queue_free()
	lane.queue_free()


func test_a_hole_is_only_in_its_own_house() -> void:
	var a := KvHouse.read(KvLanePlan.HOUSES + "S2")
	var b := KvHouse.read(KvLanePlan.HOUSES + "S3")
	add_child(a)
	add_child(b)
	a.position = Vector3(18, 2, 1.6)
	a.rotation.y = PI
	var before := b.parts.house.get_surface_override_material(0) as ShaderMaterial
	a.cut(AABB(Vector3(8.7, 0.3, -2.9), Vector3(0.4, 1.5, 2.0)), Vector3.UP, Vector3.BACK, 0.075, [[-2.8, -1.0]])
	a.open_hole()
	var mine := a.parts.house.get_surface_override_material(0) as ShaderMaterial
	assert_true("KV_HOLE" in mine.shader.code)
	assert_eq(b.parts.house.get_surface_override_material(0), before)
	assert_false("KV_HOLE" in before.shader.code, "the neighbour pays nothing")
	var lo: Vector3 = mine.get_shader_parameter("hole_lo")
	var hi: Vector3 = mine.get_shader_parameter("hole_hi")
	assert_near(lo.x, 18.0 - 9.1, 0.01, "a south house stands turned round")
	assert_near(hi.z, 1.6 + 2.9, 0.01)
	var row: Vector2 = mine.get_shader_parameter("hole_rows")[0]
	assert_near(row.x, 1.6 + 1.0, 0.01)
	a.look_from(Vector3(4, 1.6, 30.0))                      # versions change with distance: the hole stays in all of them
	for n: String in a.parts:
		assert_true("KV_HOLE" in (a.parts[n].get_surface_override_material(0) as ShaderMaterial).shader.code, n)
	a.queue_free()
	b.queue_free()


func test_no_piece_ever_falls_through_the_floor() -> void:
	var floor_ := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(20, 0.4, 20)
	c.position.y = -0.2
	floor_.add_child(c)
	add_child(floor_)
	var p := KvPieces.new()
	add_child(p)
	await get_tree().physics_frame
	for i in 200:
		var size := Vector3(0.05 + 0.02 * (i % 9), 0.02 + 0.03 * (i % 4), 0.2)
		var k := p.lay(BoxMesh.new(), size, Transform3D(Basis.from_euler(Vector3(i, i * 0.7, i * 0.3)), Vector3(i % 20 - 10, 0.2 + 0.02 * i, i / 20 - 5) * 0.8))
		p.let_go(k, Vector3(0, -0.1 * i, 0), Vector3(i % 7, 3, i % 5))
	for i in 240:
		await get_tree().physics_frame
	assert_true(p.resting(), "all lie still")
	for i in 200:
		assert_between(p.where(i).origin.y, 0.005, 0.5, "piece %d" % i)
	floor_.queue_free()
	p.queue_free()


## Each breaks in its own way, and none of them is a place to stay (D-1822).
func test_what_is_left_of_a_shelter() -> void:
	var lost := {}
	for kind: String in KvShelters.LEFT:
		var n := KvNeeds.new()
		n.harsh = 3.0
		n.warmth = 70.0
		for i in 120:
			n.step(0.5, {"rain": 1.0, "wind": 14.0, "temperature": 12.0}, {"roof": KvShelters.LEFT[kind][0], "walls": KvShelters.LEFT[kind][1], "fire": 0.0})
		lost[kind] = 70.0 - n.warmth
	var good := KvNeeds.new()
	good.harsh = 3.0
	good.warmth = 70.0
	for i in 120:
		good.step(0.5, {"rain": 1.0, "wind": 14.0, "temperature": 12.0}, {"roof": 1.0, "walls": 0.8, "fire": 0.16})
	for kind: String in lost:
		assert_true(lost[kind] > 2.0 * maxf(70.0 - good.warmth, 1.0), "%s: %s, standing %.1f" % [kind, lost, 70.0 - good.warmth])
	assert_true(lost.stove < lost.tin, "without a stove it is drier than without a roof")
