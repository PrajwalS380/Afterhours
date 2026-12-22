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
