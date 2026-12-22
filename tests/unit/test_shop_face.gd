extends "res://tests/test_case.gd"
## L-518: the shop-houses' architecture (looks only).


func _house(c: Vector3, floors: int, open := false) -> Array:
	var bd := {"shop": true, "front": Vector3(1, 0, 0), "group": "shops_t", "sector": "docks", "c": c, "w": 9.0, "d": 7.5,
		"height": 3.0 * floors, "mat": "shop_a"}
	var door := {"door": true, "style": "shop" if open else "shop_shut", "group": "shops_t", "pos": c + Vector3(4.5, 0, 0)}
	return [bd, door]


func _build(houses: Array) -> Array:
	var root := Node3D.new()
	add_child(root)
	var bs := houses.map(func(h: Array) -> Dictionary: return h[0])
	var os := houses.map(func(h: Array) -> Dictionary: return h[1])
	return [root, ShopFace.add(root, bs, os, func(_s: String) -> Material: return null)]


func test_a_block_is_three_draws_and_nothing_collides() -> void:
	var hs := []
	for i in 10:
		hs.append(_house(Vector3(0, 0, i * 7.5), 1 + i % 3))
	var r := _build(hs)
	assert_true(r[1].size() <= 3, "shapes, small parts and tube light: %d" % r[1].size())
	assert_eq((r[0] as Node3D).find_children("*", "CollisionObject3D", true, false).size(), 0)
	var tris := 0
	for mi: MeshInstance3D in r[1]:
		assert_eq(mi.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		if str(mi.name).begins_with("ShopFace_"):
			tris = mi.mesh.surface_get_array_len(0) / 3
	assert_true(tris / 10 < 1800, "%d triangles a house from far away" % (tris / 10))
	r[0].free()


func test_parts_stay_near_the_wall_and_over_heads() -> void:
	for floors in [1, 2, 3]:
		for i in 12:
			var r := _build([_house(Vector3(i * 31.0, 0, i * 17.0), floors)])
			var wall := i * 31.0 + 4.65
			for mi: MeshInstance3D in r[1]:
				if str(mi.name).begins_with("ShopTubes_"):
					continue
				for p in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
					if p.x - wall > 0.3 and p.y < 2.15:
						assert_true(false, "something at head height %.2f m out, %.2f m up" % [p.x - wall, p.y])
						break
			r[0].free()
	assert_true(true)


func test_no_light_hangs_in_an_open_door() -> void:
	var seen := false
	for i in 40:
		var c := Vector3(i * 23.0, 0, i * 9.0)
		var r := _build([_house(c, 2, true)])
		for mi: MeshInstance3D in r[1]:
			if str(mi.name).begins_with("ShopTubes_"):
				seen = true
				for p in mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
					assert_false(p.y > 0.1 and p.y < 2.3, "a veil across the doorway")
		r[0].free()
	assert_true(seen)


func test_a_power_cut_turns_the_tubes_off() -> void:
	var map := HarbourMap.new()
	map.sector_lights = {"docks": []}
	var m: ShaderMaterial = map._tube_glow("docks")
	assert_eq(map._tube_glow("docks"), m, "one material a sector")
	var rules := LastCallRules.new()
	rules.map = map
	rules.apply_cut("docks")
	assert_eq(float(m.get_shader_parameter("power")), 0.0, "dark in a power cut")
	if rules is Node:
		(rules as Object).free()
	map.free()


func test_balcony_windows_carry_no_ac_unit() -> void:
	var found := 0
	for i in 60:
		var c := Vector3(i * 7.0, 0, 111.0)
		assert_eq(ShopFace.balcony_floor(c, 1), 0)
		var f := ShopFace.balcony_floor(c, 3)
		assert_true(f == 0 or f == 2)
		found += 1 if f > 0 else 0
	assert_between(found, 20, 55)
