extends "res://tests/test_case.gd"
## C-08 (D-3012): the insides of LAST CALL's main buildings.


func _built(bd: Dictionary, openings: Array) -> HallLining.Faces:
	var f := HallLining.Faces.new()
	HallLining.line(f, bd, openings)
	return f


func _house(sector := "apartments", w := 20.0, d := 18.0, floors := 2, roof := false) -> Dictionary:
	return {"sector": sector, "c": Vector3(50, 0, -40), "w": w, "d": d, "height": floors * 3.0, "roof_access": roof}


func _openings(bd: Dictionary) -> Array:
	var out := []
	for f in int(bd.height / 3.0):
		for s: Array in [[Vector3(0, 0, bd.d * 0.5), 0.0, f == 0], [Vector3(0, 0, -bd.d * 0.5), PI, false],
				[Vector3(bd.w * 0.5, 0, 0), PI * 0.5, false], [Vector3(-bd.w * 0.5, 0, 0), -PI * 0.5, false]]:
			out.append({"sector": bd.sector, "pos": bd.c + s[0] + Vector3(0, f * 3.0 + (0.0 if s[2] else 1.0), 0), "yaw": s[1], "door": s[2], "floor": f})
	return out


## Whether any face crosses the segment a → b.
func _hits(f: HallLining.Faces, a: Vector3, b: Vector3) -> bool:
	for i in range(0, f.v.size(), 3):
		if Geometry3D.segment_intersects_triangle(a, b, f.v[i], f.v[i + 1], f.v[i + 2]) != null:
			return true
	return false


func test_doors_windows_and_stairs_stay_open() -> void:
	var bd := _house()
	var f := _built(bd, _openings(bd))
	var c: Vector3 = bd.c
	assert_false(_hits(f, c + Vector3(1.0, 0.1, 7), c + Vector3(1.0, 0.1, 11)), "the door, at its side")
	assert_false(_hits(f, c + Vector3(0, 2.3, 7), c + Vector3(0, 2.3, 11)), "the door, near its top")
	assert_true(_hits(f, c + Vector3(1.4, 1.5, 7), c + Vector3(1.4, 1.5, 11)), "the wall beside it")
	assert_false(_hits(f, c + Vector3(0.7, 1.1, -7), c + Vector3(0.7, 1.1, -11)), "a window")
	assert_true(_hits(f, c + Vector3(0.7, 0.9, -7), c + Vector3(0.7, 0.9, -11)), "the wall under it")
	# the stairs from the ground come up on the +x side by the south wall
	assert_false(_hits(f, c + Vector3(8.2, 2.0, 5.0), c + Vector3(8.2, 4.0, 5.0)), "the stairs' hole")
	assert_true(_hits(f, c + Vector3(-7.9, 2.0, 5.0), c + Vector3(-7.9, 4.0, 5.0)), "no hole on the other side")


func test_it_stays_a_thin_skin() -> void:
	for sector: String in ["warehouses", "apartments", "metro", "rooftops", "nightclub"]:
		var bd := _house(sector, 34.0, 18.0, 2)
		var f := _built(bd, _openings(bd))
		var room := AABB(bd.c + Vector3(-17, 0, -9), Vector3(34, 6, 18)).grow(-0.14)
		room.position.y = 0.0
		room.size.y = 5.76
		var low := 0
		for i in f.v.size():
			var p := f.v[i]
			assert_true(room.grow(0.001).has_point(p), "%s: inside the room at %s" % [sector, p])
			var h := f.cu[i * 4 + 2]
			var wall := minf(minf(p.x - bd.c.x + 16.85, 16.85 - p.x + bd.c.x), minf(p.z - bd.c.z + 8.85, 8.85 - p.z + bd.c.z))
			if h > 0.05 and h < 2.5 and wall > 0.09:
				low += 1
		assert_eq(low, 0, "%s: nothing stands in the room to hide behind" % sector)


func test_every_face_looks_into_the_room_and_is_cheap() -> void:
	var bd := _house("rooftops", 22.0, 22.0, 4, true)
	var f := _built(bd, _openings(bd))
	for i in range(0, f.v.size(), 3):
		var n := (f.v[i + 1] - f.v[i]).cross(f.v[i + 2] - f.v[i])
		assert_true(n.dot(f.nm[i]) < 0.0, "front faces run clockwise")
	assert_true(f.v.size() / 3 < 4000, "%d triangles for four floors" % (f.v.size() / 3))
	assert_eq(f.mesh().get_surface_count(), 1, "one draw")


# ---------------------------------------------------------------- what stands along the walls

const SECTORS := {"warehouses": [34.0, 18.0, 2], "apartments": [20.0, 18.0, 3], "metro": [64.0, 34.0, 2], "nightclub": [40.0, 30.0, 2],
	"rooftops": [22.0, 22.0, 4], "fish_market": [70.0, 26.0, 1], "docks": [30.0, 16.0, 2], "market": [24.0, 18.0, 3]}


func test_fittings_are_too_shallow_to_hide_behind() -> void:
	for id in ["g_buckets", "g_rack", "g_rack_b", "g_sacks", "g_board", "g_ropes", "h_kitchen", "h_almirah", "h_tv", "h_hooks", "h_frames",
			"s_ad", "s_ad_b", "s_map", "s_seats", "s_fire", "c_sofa", "c_speaker", "c_neon", "o_files", "o_board", "o_bales", "o_ledgers", "o_cooler"]:
		var part := HallFit.unit(id)
		assert_true(part[0].size() > 0, "%s is built" % id)
		var box := AABB(part[0][0], Vector3.ZERO)
		for p: Vector3 in part[0]:
			box = box.expand(p)
		assert_true(box.end.z < 0.4 and box.position.z > -0.03, "%s: %.2f m off the wall, never behind it (%.2f)" % [id, box.end.z, box.position.z])
		assert_true(box.position.y > -0.01 and box.end.y < 2.5 and box.size.x < 2.6, "%s: under the ceiling and inside its bay %s" % [id, box])
		assert_true(part[0].size() / 3 < 6000, "%s: %d triangles" % [id, part[0].size() / 3])
	for id in ["g_hoist", "s_sign", "c_truss", "c_ball"]:
		for p: Vector3 in HallFit.unit(id)[0]:
			assert_true(p.y > 1.95 and p.y < 2.77, "%s hangs over everybody's head" % id)


func test_fittings_keep_clear_of_doors_stairs_and_the_safe() -> void:
	for sector: String in SECTORS:
		var s: Array = SECTORS[sector]
		var bd := _house(sector, s[0], s[1], s[2])
		var places := HallFit.places(bd)
		assert_true(places.size() > 0 or sector == "fish_market", "%s has something in it" % sector)
		for a: Array in places:
			var q: Vector3 = (a[1] as Transform3D).origin - bd.c
			if a[0] in ["g_hoist", "s_sign", "c_truss", "c_ball"]:
				continue
			var along := absf(q.x) if absf(q.z) > s[1] * 0.5 - 0.3 else absf(q.z)
			assert_true(along > 1.4 + 1.25, "%s: %s is clear of the door and the window in the middle (%.1f)" % [sector, a[0], along])
			assert_false(absf(q.x) > s[0] * 0.5 - 3.0 and q.z > s[1] * 0.5 - 6.0, "%s: %s is clear of the stairs" % [sector, a[0]])
			if a[2] == s[2] - 1:
				assert_true(Vector2(q.x + s[0] * 0.5, q.z + s[1] * 0.5).length() > 3.3, "%s: %s is clear of the safe" % [sector, a[0]])


# ---------------------------------------------------------------- the outsides

func test_fronts_stand_clear_of_doors_and_never_collide() -> void:
	var root := Node3D.new()
	add_child(root)
	var bds := []
	var ops := []
	var i := 0
	for sector: String in SECTORS:
		var s: Array = SECTORS[sector]
		var bd := _house(sector, s[0], s[1], s[2], i % 2 == 0)
		bd.c = Vector3(i * 200.0, 0, 0)
		for o: Dictionary in _openings(bd):
			o.door = o.floor == 0
			o.pos.y = o.floor * 3.0 + (0.0 if o.door else 1.0)
			ops.append(o)
		bds.append(bd)
		i += 1
	var m := HallFront.material()
	var added := HallFront.add(root, bds, ops, func(_s: String) -> Material: return m, func(_s: String) -> Material: return m)
	assert_true(added.size() <= SECTORS.size() * 2, "one draw a sector, and one for the lamps' light")
	assert_eq(root.find_children("*", "CollisionObject3D", true, false).size(), 0, "nothing collides")
	for mi: MeshInstance3D in added:
		var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		assert_true(v.size() / 3 < 60000, "%s: %d triangles" % [mi.name, v.size() / 3])
		if not mi.name.begins_with("HallFront"):
			continue
		var bd: Dictionary = bds[SECTORS.keys().find(str(mi.name).trim_prefix("HallFront_"))]
		var bad := 0
		var out := 0
		for p in v:
			for wl: Array in HallFront.walls(bd):
				var q: Vector3 = (wl[0] as Transform3D).affine_inverse() * p
				if q.z < -0.05 or absf(q.x) > wl[1] * 0.5:
					continue
				if q.y < 2.38 and absf(q.x) < 1.09:
					bad += 1
				if q.y < 2.4 and q.z > 0.16:
					out += 1
		assert_eq(bad, 0, "%s: the doorways are open" % mi.name)
		assert_eq(out, 0, "%s: nothing to hide behind below head height" % mi.name)
	remove_child(root)
	root.free()


func test_piers_stand_between_the_windows_and_paper_between_the_piers() -> void:
	for length: float in [16.0, 18.0, 20.0, 34.0, 40.0, 64.0, 70.0]:
		for p in HallFront.piers(length):
			assert_true(absf(p) > 2.5 + 1.5 and absf(p) < length * 0.5 - 1.25, "%.0f m wall: pier at %.2f" % [length, p])
	var bd := _house("warehouses", 34.0, 18.0, 2)
	for i in 60:
		var t := HallFront.between(bd, 34.0, -15.0 + i * 0.5, 0.75)
		for p in HallFront.piers(34.0):
			assert_true(absf(t - p) > 0.9, "a poster at %.2f runs over the pier at %.2f" % [t, p])
