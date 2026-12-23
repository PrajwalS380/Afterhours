extends "res://tests/test_case.gd"
## Heist buildings from generated layouts (DR-055 AC3, D-1088): every graph door is a real doorway in a shared wall,
## no other doorways exist, entries open to the street, locked doors block, and bots can walk from the street to the
## vault once the doors are open.


func test_practice_layouts_load_and_are_checked() -> void:
	var all := HeistLayout.practice_layouts()
	assert_eq(all.size(), 15)
	var templates := {}
	for h in all:
		templates[(h as HeistLayout).template] = true
		assert_true((h as HeistLayout).has_door(h.vault_door))
		assert_false((h as HeistLayout).twists.is_empty(), "at least one twist (AC4)")
	assert_eq(templates.size(), 5, "all five targets")
	assert_true(HeistLayout.from_dict({"rooms": ["a", "b"]}) == null, "too small")
	assert_true(HeistLayout.from_dict({"rooms": ["a", "b", "c"], "edges": [[0, 9]], "entries": [0], "vault": {"room": 2}}) == null, "bad edge")


func test_every_layout_places_with_real_doors() -> void:
	var raw = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/heist_layouts_many.json"))
	assert_true(raw is Array and raw.size() >= 90)
	var failed := []
	for d in raw:
		var h := HeistLayout.from_dict(d)
		assert_true(h != null)
		var b := HeistBuilding.new()
		if not b.place(h):
			failed.append("%s/%d" % [h.template, h.seed_value])
			b.free()
			continue
		# Every room has a place; no two rooms overlap; every graph door is a shared wall unit between its two rooms.
		assert_eq(b.cells.size(), h.rooms.size())
		for e in h.edges:
			var u: Array = b.door_units.get(HeistLayout.door_key(e[0], e[1]), [])
			assert_false(u.is_empty(), "door %s" % [e])
			assert_true(b.cells[e[0]].has_point(u[0]) or b.cells[e[1]].has_point(u[0]))
			assert_eq(b.room_at(b.cell_center(u[0])) + b.room_at(b.cell_center(u[0] + u[1])), e[0] + e[1])
		for ent in h.entries:
			assert_true(b.exits.has(ent))
			assert_eq(b.room_at(b.entry_outside(ent)), -1, "entry doors open to the outside")
		b.free()
	assert_eq(failed, [], "every generated layout fits")


func test_building_blocks_locked_doors_and_navigates_when_open() -> void:
	var h := HeistLayout.practice(0)
	var b := HeistBuilding.new()
	add_child(b)
	assert_true(b.build(h, true, false))
	assert_true(b.doors.get("vault") != null, "the vault door is steel until opened")
	await get_tree().physics_frame
	# The steel door stops bodies and bullets...
	var lock := b.lock_pos("vault")
	var across := (b.room_center(h.vault_room) - lock).normalized()
	var space := b.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(lock - across * 1.5 + Vector3(0, 1, 0), lock + across * 1.5 + Vector3(0, 1, 0), 1)
	assert_false(space.intersect_ray(ray).is_empty(), "locked: the vault door blocks the doorway")
	b.open_door("vault")
	if h.staff_door != "":
		b.open_door("staff")
	await get_tree().physics_frame
	assert_true(space.intersect_ray(ray).is_empty(), "open: the doorway is clear")
	assert_true(b.is_open("vault"))
	# ...while the navigation map always knows the doorways, so bots walk up to a door, open it and go through.
	var map_rid := b.get_world_3d().navigation_map
	var start := b.entry_outside(h.entries[0])
	var vault := b.room_center(h.vault_room)
	var path := PackedVector3Array()
	# The navigation map takes the region in on a side thread. Without a screen 60 frames can pass in 1 ms, before that
	# thread is done, so wait by the clock, not by frames.
	var give_up := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < give_up:
		path = NavigationServer3D.map_get_path(map_rid, start, vault, true)
		if not path.is_empty():
			break
		await get_tree().physics_frame
	assert_true(path.size() > 0 and path[path.size() - 1].distance_to(vault) < 1.0, "the street to the vault")
	assert_true(b.is_indoors(vault + Vector3(0, 1, 0)))
	assert_false(b.is_indoors(start))
	b.queue_free()


## D-1593: every room of every layout is furnished, the same way each time, with its doorways and its middle clear.
func test_rooms_are_furnished_and_walkable() -> void:
	for h: HeistLayout in HeistLayout.practice_layouts():
		for name in h.rooms:
			assert_true(HeistRooms.STYLES.has(name), "%s has a look of its own" % name)
		var b := HeistBuilding.new()
		if not b.place(h):
			b.free()
			continue
		for r in b.cells:
			var items := HeistRooms.plan(b, r)
			assert_true(items.size() >= 3, "%s is not empty" % h.rooms[r])
			assert_eq(str(items), str(HeistRooms.plan(b, r)), "%s is planned the same on every phone" % h.rooms[r])
			for it in items:
				if it.size[2] <= 0.0:
					continue
				var half := Vector3(it.size[0] * 0.5, 0, it.size[1] * 0.5)
				var inv: Transform3D = (it.xf as Transform3D).affine_inverse()
				for d in HeistRooms.doors_of(b, r):
					var p: Vector3 = inv * ((d.at as Vector3) - Vector3(d.dir.x, 0, d.dir.y) * 1.0)
					assert_true(absf(p.x) > half.x + 0.3 or absf(p.z) > half.z + 0.3, "%s keeps a doorway of %s clear" % [it.id, h.rooms[r]])
				var m := inv * b.room_center(r)
				assert_true(absf(m.x) > half.x + 0.8 or absf(m.z) > half.z + 0.8, "%s keeps the middle of %s clear" % [it.id, h.rooms[r]])
		b.free()
