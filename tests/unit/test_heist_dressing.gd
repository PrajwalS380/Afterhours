extends "res://tests/test_case.gd"
## C-15: what hangs, lies and glows in the heist rooms and the bank's hall is looks only: flat on the walls and the
## floor, clear of doors, the same every time, and cheap.


func _faces(k: PartKit) -> PackedVector3Array:
	var m := k.mesh()
	return m.get_faces() if m else PackedVector3Array()


func test_every_kind_of_room_has_its_own_things() -> void:
	for room: String in HeistRooms.STYLES:
		assert_true(HeistDressing.ROOMS.has(room), "%s is dressed" % room)
	for room: String in HeistDressing.ROOMS:
		assert_true(HeistRooms.STYLES.has(room), "%s is a real room" % room)
		for id: String in HeistDressing.ROOMS[room][0]:
			assert_true(HeistDressing.WALL.has(id), "%s: %s has a size" % [room, id])


func test_wall_pieces_keep_to_their_size_and_out_of_the_way() -> void:
	for id: String in HeistDressing.WALL:
		var s: Array = HeistDressing.WALL[id]
		for v in 4:
			var k := PartKit.new(false)
			k.main_words = true
			HeistDressing.wall_piece(k, id, v, "lamp")
			var pts := _faces(k)
			assert_true(pts.size() > 60 and pts.size() < 24000, "%s %d: %d corners" % [id, v, pts.size()])
			var deep := 0.0
			var low := 9.0
			var top := 0.0
			var wide := 0.0
			for p in pts:
				if p.y < 2.2:
					deep = maxf(deep, p.z)
				low = minf(low, p.y)
				top = maxf(top, p.y)
				wide = maxf(wide, absf(p.x))
			assert_true(deep <= HeistDressing.DEEP + 0.03 or id in ["sconce", "hose"] and deep < 0.27, "%s %d is flat below head height (%.2f)" % [id, v, deep])
			assert_true(wide <= s[0] * 0.5 + 0.2, "%s %d is as wide as it says (%.2f of %.2f)" % [id, v, wide * 2.0, s[0]])
			assert_true(low >= s[1] - 0.12 and top <= s[2] + 0.12 and top < HeistBuilding.WALL_H, "%s %d: %.2f to %.2f" % [id, v, low, top])


func test_nothing_hangs_over_a_door_or_a_cupboard() -> void:
	var rng := RandomNumberGenerator.new()
	for n in 60:
		rng.seed = n
		var busy := [[-1.4, 1.4, 3.2], [3.0, 4.6, 2.0]]
		var room: String = HeistDressing.ROOMS.keys()[n % HeistDressing.ROOMS.size()]
		for p: Dictionary in HeistDressing.hang(HeistDressing.ROOMS[room][0], 9.7, busy, rng):
			var s: Array = HeistDressing.WALL[p.id]
			assert_true(absf(p.x) + s[0] * 0.5 < 4.85, "inside its wall")
			for b: Array in busy:
				if p.x - s[0] * 0.5 < b[1] and p.x + s[0] * 0.5 > b[0]:
					assert_true(s[1] >= b[2], "%s hangs above what stands there" % p.id)


func test_what_lies_on_the_floor_is_flat() -> void:
	for kind: String in ["medallion", "rug", "runner", "lanes", "bays", "deck", "mats"]:
		var k := PartKit.new(false)
		HeistDressing.on_floor(k, kind, Vector2(9.7, 9.7), [[Vector3(0, 0, -4.85), Vector3.BACK]], 1)
		var hi := 0.0
		for p in _faces(k):
			hi = maxf(hi, p.y)
		assert_true(hi > 0.0 and hi < 0.02, "%s: %.3f m high" % [kind, hi])


func test_the_bank_stands_as_before() -> void:
	var map := GlassTowersMap.new()
	add_child(map)
	map.build(false)
	assert_eq(map.find_children("*", "CollisionShape3D", true, false).size(), 58, "no solid thing added or taken away")
	var portal: MultiMeshInstance3D = map.find_child("VaultPortal", true, false)
	assert_true(portal != null, "the wall over the vault door is closed")
	for p in portal.multimesh.mesh.get_faces():
		if absf(p.x) < 2.4 and p.y < 3.15:
			assert_true(false, "the opening itself stays free (%s)" % p)
			break
	remove_child(map)
	map.free()
