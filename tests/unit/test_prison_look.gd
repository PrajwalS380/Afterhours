extends "res://tests/test_case.gd"
## C-14: the prison's dressing is looks only: nothing collides, nothing stands where people walk, and it stays cheap.

const C := preload("res://game/modes/prison/prison_config.gd")
## Solid shapes and their total volume before C-14 (aed24e1), [prison, escape].
const SHAPES := {false: [177, 1300.9], true: [209, 3150.5]}


func _box(k: PartKit) -> AABB:
	return k.mesh().get_aabb()


func _tris(m: ArrayMesh) -> int:
	var n := 0
	for s in m.get_surface_count():
		n += (m.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return n


func test_the_walls_doors_and_floors_people_touch_are_unchanged() -> void:
	for esc: bool in [false, true]:
		var v := PrisonVenue.new()
		v.escape = esc
		add_child(v)
		v.build(false)
		var n := 0
		var vol := 0.0
		for c: CollisionShape3D in v.find_children("*", "CollisionShape3D", true, false):
			n += 1
			if c.shape is BoxShape3D:
				var s: Vector3 = (c.shape as BoxShape3D).size
				vol += s.x * s.y * s.z
		assert_eq(n, SHAPES[esc][0], "as many solid shapes as before (escape %s)" % esc)
		assert_near(vol, SHAPES[esc][1], 0.5, "of the same size (escape %s)" % esc)
		for lamp: Light3D in v.find_children("*", "Light3D", true, false):
			assert_true(lamp.light_energy < 7.0, "no lamp burns the ground white")
		remove_child(v)
		v.free()


## Up to head height the dressing keeps within a hand of the walls, so nobody walks through it.
func test_nothing_stands_in_the_way() -> void:
	for tall: bool in [false, true]:
		var k := PartKit.new()
		PrisonDressing.front(k, 0.0, tall)
		var m := k.mesh()
		for s in m.get_surface_count():
			for p: Vector3 in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if p.y > 0.35 and p.y < 2.2:
					if p.z > 0.32:
						assert_true(false, "the front sticks out at %s" % p)
						return
					if absf(p.x) < 1.5:
						assert_true(false, "something in the doorway at %s" % p)
						return
		assert_true(_tris(m) < 40000, "front: %d triangles" % _tris(m))
	var kc := PartKit.new()
	PrisonDressing.corridor(kc)
	for p: Vector3 in kc.mesh().get_faces():
		if p.y < 2.2 and absf(p.x) < 1.0:
			assert_true(false, "the corridor stays free (%s)" % p)
			return
	assert_true(true)


func test_every_room_has_its_things_in_its_own_walls_and_is_cheap() -> void:
	var rooms := {"mess": [PrisonDressing.mess, Rect2(1.5, -8, 10.5, 8)], "workshop": [PrisonDressing.workshop, Rect2(-12, 0, 10.5, 8)],
		"library": [PrisonDressing.library, Rect2(1.5, 0, 10.5, 8)]}
	for r: String in rooms:
		var k := PartKit.new()
		(rooms[r][0] as Callable).call(k)
		var b := _box(k)
		assert_true((rooms[r][1] as Rect2).encloses(Rect2(b.position.x, b.position.z, b.size.x, b.size.z)), "%s keeps to its room: %s" % [r, b])
		assert_true(b.end.y < C.CEIL, "%s is under the ceiling" % r)
		var t := _tris(k.mesh())
		assert_true(t > 500 and t < 30000, "%s: %d triangles" % [r, t])
	var cell := PartKit.new()
	PrisonDressing.cell_life(cell, C.CELL_W, C.CELL_D)
	var cb := _box(cell)
	assert_true(cb.position.x >= 0.0 and cb.end.x <= C.CELL_W and cb.end.z <= C.CELL_D, "a cell's things stay in the cell")
	assert_true(_tris(cell.mesh()) < 9000, "cell: %d triangles" % _tris(cell.mesh()))
