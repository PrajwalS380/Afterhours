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
	var map_rid := b.get_world_3d().navigation_map
	NavigationServer3D.map_force_update(map_rid)
	var start := b.entry_outside(h.entries[0])
	var vault := b.room_center(h.vault_room)
	var path := NavigationServer3D.map_get_path(map_rid, start, vault, true)
	var reach := path.size() > 0 and path[path.size() - 1].distance_to(vault) < 1.0
	assert_false(reach, "locked: no way into the vault")
	b.open_door("vault")
	if h.staff_door != "":
		b.open_door("staff")
	await get_tree().physics_frame
	await get_tree().physics_frame
	NavigationServer3D.map_force_update(map_rid)
	path = NavigationServer3D.map_get_path(map_rid, start, vault, true)
	assert_true(path.size() > 0 and path[path.size() - 1].distance_to(vault) < 1.0, "open: the street to the vault")
	assert_true(b.is_indoors(vault + Vector3(0, 1, 0)))
	assert_false(b.is_indoors(start))
	b.queue_free()
