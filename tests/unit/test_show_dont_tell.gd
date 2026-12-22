extends "res://tests/test_case.gd"
## UX-009, D-1614/D-1615: pictures and light instead of sentences.


func test_every_cue_icon_exists() -> void:
	var rx := RegEx.create_from_string("_s(?:ay|catter)\\(.*\\[([a-z_\", ]+)\\]")
	for path: String in ["res://game/tutorial/lane_garage.gd", "res://game/tutorial/docks_night.gd"]:
		var n := 0
		for m: RegExMatch in rx.search_all(FileAccess.get_file_as_string(path)):
			for id: String in m.get_string(1).replace("\"", "").replace(" ", "").split(","):
				if id != "kind":                  # the throwable just handed over
					assert_true(HudIcons.has(id), "%s is drawn" % id)
			n += 1
		assert_true(n >= 8, "%s: the instructions are pictures" % path.get_file())


func test_a_cue_shows_then_goes() -> void:
	var c := Cue.on(self)
	c.show_icons(["car", "run"], 1.0, "Run", true)
	assert_eq(c.accessibility_name, "Run", "screen readers still get the word")
	c._process(0.5)
	assert_eq(c.icons.size(), 2)
	c._process(0.6)
	assert_true(c.icons.is_empty(), "gone by itself")
	assert_true(Cue.spot(0, 2, Vector2(1280, 720)).x < 640.0 and Cue.spot(1, 2, Vector2(1280, 720)).x > 640.0, "side by side")
	c.free()


func test_way_light_rests_while_you_walk_there_and_returns_when_you_stop() -> void:
	var w := WayLight.new()
	var me := Node3D.new()
	add_child(me)
	add_child(w)
	w.walker = me
	w.goal = Vector3(0, 0, -20)
	for i in 30:
		w._process(0.05)
	assert_true(w.power > 0.9, "a new goal shows at once")
	for i in 60:
		me.position.z -= 0.2                  # on the way
		w._process(0.05)
	assert_true(w.power < 0.4, "you know where you're going: it rests (%.2f)" % w.power)
	for i in 80:
		w._process(0.05)
	assert_true(w.power > 0.9, "stopped: it shows the way again")
	w.goal = Vector3.INF
	for i in 20:
		w._process(0.05)
	assert_false(w.visible, "busy: nothing on the ground")
	w.free()
	me.free()


func test_the_tutorial_points_somewhere_whenever_you_must_walk() -> void:
	var s: Node3D = load("res://game/tutorial/lane_garage.tscn").instantiate()
	s.with_backend = false
	add_child(s)
	for b: int in [s.Beat.LANE, s.Beat.LIGHT, s.Beat.VAULT, s.Beat.SHUTTER, s.Beat.ROAD, s.Beat.GARAGE, s.Beat.CLEAR]:
		s.stage = b
		assert_true(s.way_goal() != Vector3.INF, "stage %d" % b)
	s.stage = s.Beat.FIGHT
	assert_eq(s.way_goal(), Vector3.INF, "no arrows in a fight")
	s.free()


func test_every_mode_has_a_story_in_pictures_and_it_stops() -> void:
	for id: String in Cue.STORIES:
		assert_eq((Cue.STORIES[id] as Array).size(), 3, id)
		for icon: String in Cue.STORIES[id]:
			assert_true(HudIcons.has(icon), "%s: %s is drawn" % [id, icon])
	Settings.load_from_disk("user://test_story.cfg")
	for i in Cue.STORY_TIMES:
		assert_true(Cue.story_due("heist"), "time %d" % (i + 1))
	assert_false(Cue.story_due("heist"), "you know it by now")
	assert_true(Cue.story_due("siege"), "a new mode still shows its own")
	Settings.load_from_disk()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_story.cfg"))


func test_the_loading_screen_has_a_picture_for_its_mode() -> void:
	assert_eq(LoadingScreen.picture_id("res://game/modes/last_call/last_call.tscn"), "last_call")
	assert_eq(LoadingScreen.picture_id("res://game/modes/last_call/last_call.tscn", UiKit.t("CLUE HUNT")), "clue_hunt")
	assert_eq(LoadingScreen.picture_id("res://game/scenes/training/training_range.tscn"), "training")
	assert_eq(LoadingScreen.picture_id("res://game/modes/heist/heist.tscn"), "job")
	for t: Array in LoadingScreen.TIPS:
		assert_true(HudIcons.has(t[0][0]) and HudIcons.has(t[0][1]), str(t))
		assert_true((t[1] as String).split(" ").size() <= 5, "a tip is a glance: " + str(t[1]))
