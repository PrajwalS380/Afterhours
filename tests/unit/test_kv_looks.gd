extends "res://tests/test_case.gd"
## The looks and the chests of K-49. How they look in the dark is measured by tests/tools/kv_looks_dark.tscn, which needs a picture.
const ALL := [KvGunLook.PAINTED, KvGunLook.CARVED, KvGunLook.TRADES, KvGunLook.TURNING]


func test_every_look_is_there_once_and_has_its_formula() -> void:
	var seen := {}
	for t: Dictionary in ALL:
		for id: String in t:
			assert_false(seen.has(id), "%s twice" % id)
			seen[id] = true
			var m := KvGunLook.material(id)
			assert_true(m == KvGunLook.material(id), "%s: one material for all who wear it" % id)
			assert_true(int(m.get_shader_parameter("look_grade")) > 0, id)
	assert_eq(KvGunLook.PAINTED.size(), 12)
	assert_eq(KvGunLook.TRADES.size(), 12)
	var guns := {}
	for id: String in KvGunLook.TRADES:
		guns[KvGunLook.TRADES[id].gun] = true
	assert_eq(guns.size(), 12, "each trade has a gun of its own")


## The owner, 26 December: no looks that differ by colour only. Each has a drawing of its own, a painted one also a relief and a thing that hangs.
func test_no_two_looks_differ_by_colour_only() -> void:
	var seen := {}
	for t: Dictionary in [KvGunLook.PAINTED, KvGunLook.CARVED, KvGunLook.TRADES]:
		for id: String in t:
			var p: int = t[id].pattern
			assert_false(seen.has(p), "%s has the drawing of %s" % [id, seen.get(p, "")])
			seen[p] = id
	var sizes := {}
	for id: String in KvGunLook.PAINTED:
		assert_true(absf(float(KvGunLook.PAINTED[id].get("deep", 0.0))) >= 0.0003, "%s: a relief" % id)
		var kb := _kb(id, "near") + _kb(id, "middle")
		var own: bool = KvGunLook.PAINTED[id].pattern >= 40        # with a sculpted part of its own: 45 KB more (the Lead, 1 January)
		assert_between(kb, 8.0, 75.0 if own else 30.0, "%s: %.1f KB" % [id, kb])
		var b: AABB = (load("%sshapes/%s_near.res" % [KvMachine.DIR, id]) as ArrayMesh).get_aabb()
		assert_false(sizes.has(b.size), "%s: a shape of its own" % id)
		sizes[b.size] = id


func test_what_hangs_fits_every_gun() -> void:
	for kind: String in KvGunShape.IS:
		assert_true(KvGunLook.TIES.has(kind), kind)
		for id: String in KvGunLook.PAINTED:
			var g := KvGunShape.make(kind, "near")
			KvGunLook.dress(g, id)
			g.tale.step(0.03)
			var s := g.tale.it.skeleton
			var at := g.tale.it.transform * s.get_bone_rest(g.tale.it.parts.hang_1).origin
			assert_true(at.x < -0.008, "%s on %s hangs on the left" % [id, kind])
			var top := g.tale.it.transform * Vector3(0, 0.0136 * s.get_bone_pose_scale(g.tale.it.parts.ring).y, 0)
			assert_true(top.y < g.shape.place("sight_front").origin.y - 0.0015 or kind == "vesper", "%s on %s: the cord stands before the sights: %s, %s" % [id, kind, top, g.shape.place("sight_front").origin])
			g.free()


func test_the_second_thing_hangs_from_the_first_and_all_goes_with_the_barrels() -> void:
	var g := KvGunShape.make("shotgun", "near")
	KvGunLook.dress(g, "kite")
	add_child(g)
	g.rotation.x = 0.8
	for i in 400:
		g.tale.step(1.0 / 60.0)
	for p: String in ["hang_1", "hang_2", "hang_3"]:
		var way := (g.tale.it.global_basis * g.tale._pose(g.tale.it.parts[p]).basis * Vector3.DOWN).normalized()
		assert_true(way.dot(Vector3.DOWN) > 0.97, "%s hangs %s" % [p, way])
	var was := g.tale.it.position
	g.move_parts(1.0, 0.0, 0.0, 0.0)
	g.tale.step(1.0 / 60.0)
	assert_true(g.tale.it.position.y < was.y - 0.03, "open barrels take it down: %s, %s" % [was, g.tale.it.position])
	g.queue_free()


## No white and no black: what a hand mixes. White would shine at night, black would hide.
func test_colours_are_neither_white_nor_black() -> void:
	for t: Dictionary in ALL:
		for id: String in t:
			var a := Color(str(t[id].a))
			assert_between(a.get_luminance(), 0.04, 0.85, id)


func test_a_look_changes_no_number_and_leaves_the_sights_free() -> void:
	for id: String in ["night_bus", "brass_waves", "clockmaker", "cinder"]:
		var plain := KvGunShape.make("kestrel", "near")
		var worn := KvGunShape.make("kestrel", "near")
		KvGunLook.dress(worn, id)
		for mark: String in ["muzzle", "port", "sight_front", "sight_back", "trigger"]:
			assert_true(plain.place(mark).is_equal_approx(worn.place(mark)), "%s moves %s" % [id, mark])
		var from: Vector3 = worn.shape.place("sight_back").origin
		if worn.tale:
			var top := -INF
			for v: Vector3 in worn.tale.it.look.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if absf(v.x) < 0.012:                          # what stands before the eye
					top = maxf(top, v.y)
			assert_true(top < from.y, "%s stands before the sights" % id)
		plain.free()
		worn.free()


func test_what_a_trade_brings_moves() -> void:
	for id: String in KvGunLook.TRADES:
		var t: Dictionary = KvGunLook.TRADES[id]
		var g := KvGunShape.make(t.gun, "near")
		KvGunLook.dress(g, id)
		assert_true(g.tale != null, id)
		for p: String in t.get("moves", {}):
			assert_true(g.tale.it.parts.has(p), "%s has no %s" % [id, p])
		if t.has("north"):
			assert_true(g.tale.it.parts.has(t.north), id)
		assert_true(not t.get("moves", {}).is_empty() or not g.tale._hangs.is_empty() or t.has("north"), "%s: nothing moves" % id)
		assert_true(t.says.has("open") and t.says.has("shut"), "%s has its own sound of loading" % id)
		for i in 40:
			g.move_parts(1.0, 0.0, 0.0, 0.0)
			g.tale.step(1.0 / 30.0)
		g.set_level("far")
		assert_false(g.tale.visible, "from 15 m on nobody sees it")
		KvGunLook.dress(g, "")
		assert_true(g.tale == null and g.shape.wears == null, "back to its normal look")
		g.free()


func test_the_clockmakers_wheels_turn_while_you_load_only() -> void:
	var g := KvGunShape.make("kestrel", "near")
	KvGunLook.dress(g, "clockmaker")
	var wheel := func() -> float: return g.tale.it.share.get("wheel_1", 0.0)
	for i in 10:
		g.move_parts(0.0, 0.0, 0.0, 0.0)
		g.tale.step(0.03)
	assert_near(wheel.call(), 0.0, 0.001)
	for i in 20:
		g.move_parts(1.0, 0.0, 0.0, 0.0)
		g.tale.step(0.03)
	assert_true(wheel.call() > 0.1)
	g.free()


func test_a_string_hangs_down_however_the_gun_is_held() -> void:
	var g := KvGunShape.make("bagula", "near")
	KvGunLook.dress(g, "fisher")
	add_child(g)
	for tilt: float in [0.0, 0.7, -0.6]:
		g.rotation.x = tilt
		for i in 240:
			g.tale.step(1.0 / 60.0)
		var b: int = g.tale.it.parts.hang_3
		var way := (g.tale.it.skeleton.global_basis * Basis(g.tale.it.skeleton.get_bone_pose_rotation(b)) * Vector3.DOWN).normalized()
		assert_true(way.dot(Vector3.DOWN) > 0.97, "tilted by %.1f it hangs %s" % [tilt, way])
	g.queue_free()


func test_all_looks_together_are_small() -> void:
	var kb := 0.0
	for id: String in KvGunLook.TRADES.keys() + KvGunLook.PAINTED.keys():
		for l: String in ["near", "middle"]:
			kb += _kb(id, l)
	assert_true(kb < 1400.0, "%d KB" % kb)        # 1,308 KB: twelve looks got a part of their own, up to 45 KB each (the Lead, 1 January). The phone file is near its limit: ask before going beyond
	for k: String in KvChest.KINDS:
		for l: String in ["near", "middle"]:
			kb += _kb("chest_" + k, l)
	assert_true(kb < 8.0 * 1024.0, "all looks and chests under 8 MB: %d KB" % kb)


func _kb(n: String, l: String) -> float:
	var path := "%sshapes/%s_%s.res" % [KvMachine.DIR, n, l]
	assert_true(ResourceLoader.exists(path), path)
	return FileAccess.get_file_as_bytes(path).size() / 1024.0 if FileAccess.file_exists(path) else 0.0


func test_a_chest_opens_in_four_seconds_and_only_if_you_hold() -> void:
	for k: String in KvChest.KINDS:
		var c := KvChest.make(k)
		add_child(c)
		var told := {"gave": 0, "opened": 0}
		c.gave.connect(func() -> void: told.gave += 1)
		c.opened.connect(func() -> void: told.opened += 1)
		for i in 15:
			c.hold(1.0 / 30.0)
		c.let_go()
		assert_near(c.at, 0.0, 0.001, "let go too early: as it was")
		assert_eq(told.gave, 0)
		for i in 37:
			c.hold(1.0 / 30.0)
		assert_eq(told.gave, 1, "the lock gives")
		c.set_process(false)
		for i in 90:
			c._process(1.0 / 30.0)
		assert_eq(told.opened, 1)
		assert_near(c.at, KvChest.ALL, 0.001)
		assert_true(c.box.share.lid > 0.9)
		c.queue_free()


func test_the_longest_gun_fits_into_a_chest() -> void:
	var c := KvChest.make("bronze")
	add_child(c)
	for kind: String in ["longshot", "winch", "kestrel", "vesper"]:
		var g := KvGunShape.make(kind, "near")
		c.lay(g)
		var b: AABB = g.transform * (g.shape.transform * (g.shape.skeleton.transform * g.shape.look.mesh.get_aabb()))
		assert_true(b.size.x <= 1.10 and absf(b.get_center().x) < 0.01, "%s: %s" % [kind, b])
		assert_between(b.position.y, 0.0, 0.02, "%s lies on the cloth" % kind)
		g.free()
	c.queue_free()
