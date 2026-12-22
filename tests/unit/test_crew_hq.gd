extends "res://tests/test_case.gd"
## DR-013 crew HQ (Stage A cut): the garage is the crew's menu; five stations; levels look different.

const TEST_PATH := "user://test_crew_hq_settings.cfg"
const CREW := {"id": "c1", "name": "Night Owls", "emblem": "emblem_2", "members": [{"id": "a"}, {"id": "b"}, {"id": "c"}]}


func _hq(lvl := 1) -> CrewHQ:
	var hq := CrewHQ.new()
	hq.level = lvl
	hq.crew_name = "Night Owls"
	add_child(hq)
	hq.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hq.size = Vector2(1280, 720)                  # a 16:9 phone (the headless window is square)
	await get_tree().process_frame
	return hq


func test_every_station_is_labelled_and_on_screen_at_every_level() -> void:
	Settings.load_from_disk(TEST_PATH)
	for lvl in [1, 2, 3, 4]:
		var hq := await _hq(lvl)
		for id in CrewHQ.STATIONS:
			assert_true(hq._labels.has(id), "%s has a label (level %d)" % [id, lvl])
			var p := hq.screen_pos(id)
			assert_true(Rect2(Vector2.ZERO, hq.size).has_point(p), "%s is on screen at level %d (%s in %s)" % [id, lvl, p, hq.size])
			assert_eq(hq.object_at(p), id, "tapping %s hits it" % id)
		hq.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_upgrade_levels_change_the_place() -> void:
	Settings.load_from_disk(TEST_PATH)
	assert_true(CrewHQ.size_for(2).x > CrewHQ.size_for(1).x and CrewHQ.size_for(4).x > CrewHQ.size_for(2).x, "bigger (AC5)")
	var a := await _hq(1)
	var b := await _hq(2)
	assert_eq(a.lockers, 2)
	assert_eq(b.lockers, 4, "more lockers")
	assert_true(a._bulbs[0].light_color != b._bulbs[0].light_color, "bare bulbs → LED work lights")
	assert_eq(a.level_name(), "Garage")
	assert_eq(b.level_name(), "Warehouse")
	a.free()
	b.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_hq_remembers_its_own_visited_labels() -> void:
	Settings.load_from_disk(TEST_PATH)
	var hq := await _hq()
	hq.tap("armoury")
	assert_true("armoury" in Settings.get_value("profile", "hq_visited"))
	assert_false("armoury" in Settings.get_value("profile", "hideout_visited"), "not mixed with the hideout")
	hq.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func _lobby() -> Control:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	return lobby


func test_stations_open_their_screens_over_the_hq() -> void:
	var lobby := await _lobby()
	var page: Control = lobby.show_crew_hq(CREW)
	await get_tree().process_frame
	assert_true(lobby.crew_hq.crew_name == "Night Owls")
	assert_eq(lobby.crew_hq.emblem, 1, "emblem_2 → colour 1")
	var title := page.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(title.any(func(t: String) -> bool: return t.contains("Night Owls · Garage · 3 members")))
	var expect := {"planning": PlanningTableScreen, "evidence": EvidenceBoardScreen}
	for id in expect:
		var before := lobby.get_child_count()
		lobby.crew_hq.tap(id)
		await get_tree().process_frame
		var top: Node = lobby.get_child(lobby.get_child_count() - 1)
		assert_true(lobby.get_child_count() == before + 1 and is_instance_of(top, expect[id]), "%s opens its screen" % id)
		assert_true(is_instance_valid(page), "the HQ stays underneath")
		top.free()
	for id in ["armoury", "trophies"]:
		lobby.crew_hq.tap(id)
		await get_tree().process_frame
		var info: Node = lobby.get_child(lobby.get_child_count() - 1)
		var texts := info.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		assert_true(texts.any(func(t: String) -> bool: return t.contains("real money") or t.contains("Nothing is bought")),
			"%s says nothing is sold for real money (AC4)" % id)
		info.free()
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_door_has_the_hq_and_no_crew_goes_to_the_crew_page() -> void:
	var lobby := await _lobby()
	HideoutLife.set_life("police")
	var door: Control = lobby.open_door()
	var hq_button: Button = door.find_child("Go_crew_hq", true, false)
	assert_true(hq_button != null, "door → Crew HQ: two taps from the hideout (AC1)")
	assert_true(hq_button.disabled, "offline: the HQ needs the server")
	await lobby.open_crew_hq()
	assert_true(lobby._page is CrewScreen, "no crew yet: found or join one")
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


## D-1587: the den is one merged look at every level, inside the room, and the floor is dry.
func test_the_den_fits_every_level() -> void:
	for level in [1, 2, 3, 4]:
		var r := CrewHQ.size_for(level)
		var k := PartKit.new(false)
		CrewDen.build(k, r, level, Color(0.2, 0.5, 0.8))
		var box := k.mesh().get_aabb()
		assert_true(box.position.x > -r.x * 0.5 and box.end.x < r.x * 0.5, "level %d: between the side walls" % level)
		assert_true(box.position.z > -r.z * 0.5 and box.end.z < r.z * 0.5 and box.end.y < r.y + 0.1, "level %d: under the roof" % level)
		assert_true(k.mesh().get_surface_count() <= 5, "level %d: a few draw calls" % level)
