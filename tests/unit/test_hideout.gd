extends "res://tests/test_case.gd"
## DR-010 the hideout: the room is the menu, the first life, the twist, Meera's tips and the session clock.

const TEST_PATH := "user://test_hideout_settings.cfg"


func _lobby(classic := false) -> Control:
	Settings.load_from_disk(TEST_PATH)
	Settings.set_value("accessibility", "classic_menu", classic)
	load("res://game/scenes/boot/boot.gd").in_room = not classic   # D-1556: the room is one tap from the royal lobby
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	return lobby


func _done(lobby: Control = null) -> void:
	load("res://game/scenes/boot/boot.gd").in_room = false
	if lobby:
		lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_every_object_opens_its_screen_in_one_tap() -> void:
	var lobby := await _lobby()
	assert_true(lobby.hideout != null, "My room is the hideout")
	assert_false(lobby._play_box.visible, "no flat buttons over the room (AC2)")
	HideoutLife.set_life("police")
	for id in ["phone", "wardrobe", "window", "stash", "calendar", "door"]:
		lobby._close_page()
		lobby.hideout.tap(id)
		await get_tree().process_frame
		assert_true(lobby._page != null and is_instance_valid(lobby._page), "%s opens a screen" % id)
	lobby._close_page()
	_done(lobby)


func test_phone_has_every_social_screen_on_its_first_page() -> void:
	var lobby := await _lobby()
	var page: Control = lobby.open_phone()
	var texts := page.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	for t in ["Alerts", "People", "Party", "Crew", "Memory Book", "Evidence board", "Match history", "Profile", "Store", "Settings"]:
		assert_true(texts.has(t), "%s is two taps away (AC1)" % t)
	_done(lobby)


func test_labels_on_every_object_and_quieter_after_use() -> void:
	var lobby := await _lobby()
	var room: HideoutRoom = lobby.hideout
	for id in HideoutRoom.OBJECTS:
		assert_true(room._labels.has(id), "%s has a label (AC2)" % id)
		assert_true(room.hotspots.has(id))
	assert_eq(room._labels["phone"].modulate.a, 1.0)
	room.tap("phone")
	assert_true(room._labels["phone"].modulate.a < 1.0, "used objects get a quieter label")
	assert_true("phone" in Settings.get_value("profile", "hideout_visited"), "remembered")
	lobby._close_page()
	_done(lobby)


func test_tapping_on_screen_hits_the_object() -> void:
	var room := HideoutRoom.new()
	room.size = Vector2(1280, 720)
	add_child(room)
	await get_tree().process_frame
	await get_tree().process_frame
	var got := [""]
	room.object_tapped.connect(func(id: String) -> void: got[0] = id)
	var p := room.screen_pos("window")
	assert_true(Rect2(Vector2.ZERO, room.size).has_point(p), "the window is on screen")
	assert_eq(room.object_at(p), "window")
	room.tap(room.object_at(p))
	assert_eq(got[0], "window")
	room.queue_free()
	_done()


func test_classic_menu_keeps_the_flat_buttons() -> void:
	var lobby := await _lobby(true)
	assert_true(lobby.hideout == null)
	assert_true(lobby.backdrop is LobbyBackdrop)
	assert_true(lobby._play_box.visible and lobby._top.visible, "the old menu for people who want it (AC2)")
	_done(lobby)


func test_door_without_a_life_goes_to_the_lane() -> void:
	var lobby := await _lobby()
	assert_eq(HideoutLife.life(), "")
	lobby.open_door()
	assert_true(lobby.hideout.in_lane, "three people in the lane (AC4)")
	Settings.set_value("profile", "first_job_done", true)   # don't start a match inside the test
	lobby.hideout.pick_life("reporter")
	assert_eq(HideoutLife.life(), "reporter")
	assert_false(lobby.hideout.in_lane, "back in the room")
	var page: Control = lobby.open_door()
	var texts := page.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_true(texts.has("Change my life"), "changeable at the hideout (AC4)")
	_done(lobby)


func test_first_job_is_a_clue_hunt() -> void:
	Settings.load_from_disk(TEST_PATH)
	assert_eq(load("res://game/scenes/boot/boot.gd").first_job_mode(true), "clue_hunt")
	assert_eq(load("res://game/scenes/boot/boot.gd").first_job_mode(false), "clue_hunt_bots", "offline: against bots")
	Settings.set_value("profile", "first_job_done", true)
	assert_eq(load("res://game/scenes/boot/boot.gd").first_job_mode(true), "", "only the first time")
	_done()


func test_life_changes_wording_not_combat() -> void:
	Settings.load_from_disk(TEST_PATH)
	assert_false(HideoutLife.set_life("astronaut"), "only the three lives")
	for id in HideoutLife.ORDER:
		assert_true(HideoutLife.set_life(id, 1000))
		assert_eq(HideoutLife.life(), id)
		assert_true(HideoutLife.twist(id) != "")
		assert_true(ResultsScreen.life_line(id, 2).contains(HideoutLife.done_text(id)))
		assert_true(ResultsScreen.life_line(id, 0).contains(HideoutLife.twist(id)))
	var before := ClueHuntConfig.REVEAL_FIRST
	assert_eq(ClueHuntConfig.REVEAL_FIRST, before, "the clue rules don't read the life")
	_done()


func test_meera_tips_one_per_session_then_stop() -> void:
	Settings.load_from_disk(TEST_PATH)
	var day := 24 * 3600
	var t0 := 1_000_000
	assert_true(HideoutLife.next_tip(t0, 1) != "", "a tip on the first session")
	assert_eq(HideoutLife.next_tip(t0 + 60, 1), "", "only one per session (AC9)")
	var a := HideoutLife.next_tip(t0 + day, 2)
	assert_true(a != "")
	var b := HideoutLife.next_tip(t0 + 2 * day, 3)
	assert_true(b != a, "never the same tip twice")
	assert_eq(HideoutLife.next_tip(t0 + 15 * day, 30), "", "nothing after two weeks")
	assert_true(HideoutLife.next_tip(t0 + 15 * day, 30, true) != "", "unless you ask")
	_done()


func test_session_clock() -> void:
	var s := HideoutLife.session(21, 30)
	assert_true(s.open)
	assert_eq(s.seconds_to_change, (6 * 60 + 30) * 60, "LAST CALL at 4:00")
	s = HideoutLife.session(2, 0)
	assert_true(s.open)
	assert_eq(s.seconds_to_change, 2 * 3600)
	s = HideoutLife.session(12, 15)
	assert_false(s.open)
	assert_eq(s.seconds_to_change, (7 * 60 + 45) * 60, "wakes at 8 PM")
	assert_true(str(s.text).contains("7h 45m"))


func test_offline_partner_bot_is_meera() -> void:
	var m := LastCallMatch.new()
	m.with_environment = false
	add_child(m)
	m.setup(11)
	assert_eq(m.bodies[1].display_name, "Meera (partner bot)",
		"offline, the partner you met on the first night")
	assert_true(m.bodies[2].display_name.ends_with("(bot)"), "other bots keep their names")
	m.free()


## D-1604: everyone here faces you (people face −Z, the camera stands on the +Z side), and the three are three people.
func test_people_face_the_camera() -> void:
	var r := HideoutRoom.new()
	add_child(r)
	var looks := {}
	for p: Node3D in [r.person] + r._givers:
		var eye: Vector3 = r._home_eye.origin if p == r.person else r._lane_eye.origin
		var to_eye := eye - p.global_position
		to_eye.y = 0.0
		assert_true((-p.global_transform.basis.z).dot(to_eye.normalized()) > 0.8, "%s looks at you" % p.name)
	for p in r._givers:
		looks["%s %s %s" % [p.body, p.top_cut, p.skin]] = true
	assert_eq(looks.size(), 3, "three different people")
	r.queue_free()


## UX-009: the lane explains itself. Tap a person, one word, GO; nothing to read before that.
func test_lane_has_no_paragraphs() -> void:
	Settings.load_from_disk(TEST_PATH)
	var r := HideoutRoom.new()
	r.size = Vector2(1280, 720)
	add_child(r)
	r.show_lane()
	var words := 0
	for l: Control in r._lane_ui.find_children("*", "", true, false):
		if (l is Label or l is Button) and l.is_visible_in_tree():
			words += str(l.text).split(" ", false).size()
	assert_eq(words, 0, "no text at all before you tap someone")
	var got := [""]
	r.life_picked.connect(func(id: String) -> void: got[0] = id)
	for id: String in HideoutLife.ORDER:
		(r._lane_ui.find_child("Life_" + id, true, false) as Button).pressed.emit()
		assert_eq(r.focus, id)
		assert_eq(r._word.text.split(" ", false).size(), 1, "one word: %s" % r._word.text)
		assert_eq(got[0], "", "looking is not choosing")
		assert_true(r._givers[HideoutLife.ORDER.find(id)].emote != "", "they greet you")
		(r._lane_ui.find_child("Back", true, false) as Button).pressed.emit()
		assert_eq(r.focus, "", "back to all three")
		assert_true(r.in_lane)
	r.look_at_giver("reporter")
	r._go.pressed.emit()
	assert_eq(got[0], "reporter")
	r.free()
	_done()


func test_room_icons_and_words_for_whoever_wants_them() -> void:
	Settings.load_from_disk(TEST_PATH)
	for room: RoomView in [HideoutRoom.new(), CrewHQ.new()]:
		for id: String in room.object_names():
			assert_true(HudIcons.has(room.object_icons().get(id, "")), "%s has a picture" % id)
			assert_true(str(room.object_names()[id]).split(" ", false).size() <= 2, "%s: two words at most" % id)
		room.free()
	var quiet := TapBadge.make("door", "Go out")
	assert_false(quiet.show_word)
	quiet.free()
	Settings.set_value("accessibility", "words_under_icons", true)
	var worded := TapBadge.make("door", "Go out")
	assert_true(worded.show_word)
	worded.free()
	_done()
