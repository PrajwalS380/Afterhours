extends "res://tests/test_case.gd"
## The home page: every section opens, nothing gives strength, the walk to My Story, and what is kept (D-1851, D-1852).


func _home() -> KvFireside:
	KvStory.news = {}
	KvHomeFace._shown_once = true
	var h := KvFireside.new()
	add_child(h)
	h.face.size = Vector2(1600, 720)
	return h


func _tap(f: KvHomeFace, at: Vector2, to := Vector2.INF) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at if down or not to.is_finite() else to
		if not down and to.is_finite():
			var m := InputEventMouseMotion.new()
			m.position = to
			m.relative = to - at
			f._gui_input(m)
		f._gui_input(e)


func test_every_section_opens_with_a_touch_and_closes_with_back() -> void:
	var h := _home()
	for i in KvHomeFace.AROUND.size():
		h.face._in = 1.0
		h.face.queue_redraw()
		for k in 3:
			await get_tree().process_frame
		h.face._hits.append([h.face.shelf(i), "page:" + KvHomeFace.AROUND[i]])
		_tap(h.face, h.face.shelf(i).get_center())
		assert_eq(h.face.page, KvHomeFace.AROUND[i])
		if h.chest:                          # the day's free chest: back shuts that first
			h.face.back()
			assert_true(h.chest == null, "the gift is shut")
		h.face.back()
		assert_eq(h.face.page, "")
	h.free()


func test_a_slide_to_the_right_opens_my_story_and_you_walk_over() -> void:
	var h := _home()
	var was := h._at.x
	_tap(h.face, Vector2(300, 300), Vector2(620, 310))
	assert_eq(h.face.page, "story")
	for i in 120:
		h._process(1.0 / 30.0)
	assert_near(h._at.x, KvFireside.STAND_STORY.x, 0.06, "from %.2f" % was)
	_tap(h.face, Vector2(900, 300), Vector2(600, 310))
	assert_eq(h.face.page, "")
	h.free()


func test_the_buttons_do_not_touch_each_other_on_any_screen() -> void:
	var h := _home()
	for s: Vector2 in [Vector2(1600, 720), Vector2(1280, 720), Vector2(960, 720), Vector2(1680, 720)]:
		h.face.size = s
		h.face._l = s.y * 0.055
		h.face._r = s.x - s.y * 0.055
		var all: Array[Rect2] = [h.face.night_card(), h.face.go_at()]
		for i in KvHomeFace.AROUND.size():
			all.append(h.face.shelf(i))
		for i in all.size():
			assert_true(Rect2(Vector2.ZERO, s).encloses(all[i]), "%d of %s" % [i, s])
			for j in i:
				assert_false(all[i].intersects(all[j]), "%d on %d of %s" % [i, j, s])
	h.free()


func test_a_name_is_only_letters_and_not_long() -> void:
	var s := KvStory.new()
	s.number = 4711
	s.name_yourself("  <b>Rani</b>\n%s  of the very long night ")
	assert_eq(s.called, "bRanibs of the")
	s.name_yourself("काल 7")
	assert_eq(s.called, "काल 7")
	s.name_yourself("  \t ")
	assert_true(s.shown().ends_with("4711"), s.shown())


func test_every_piece_and_sky_can_be_earned_and_has_a_word_and_a_picture() -> void:
	for k: String in KvWardrobe.PIECES:
		assert_true(KvTrail.lamp_of(k) >= 0, k)
		assert_true(KvTrail.word(k) != "", k)
		assert_true(ResourceLoader.exists(KvHomeFace.THINGS + k + ".webp"), k)
	for k: String in KvArms.KINDS:
		assert_true(ResourceLoader.exists(KvHomeFace.THINGS + "arm_" + k + ".webp"), k)
	for k: String in KvFireside.SKIES:
		assert_true(KvTrail.lamp_of(k) >= 0, k)
		assert_true(KvHomeFace.sky_word(k) != "", k)
		for part: String in ["sky", "land", "low", "env", "card"]:
			assert_true(ResourceLoader.exists("%s%s_%s.webp" % [KvCove.DIR, KvFireside.SKIES[k].file, part]), k + part)


func test_what_you_wear_at_home_is_kept() -> void:
	const F := "user://test_kv_home.cfg"
	DirAccess.remove_absolute(F)
	var s := KvStory.kept(F)
	s.who = "meera"
	s.wear.body = "wool"
	s.wear.head = "cape"                     # not a hat, and not yours
	s.carry = "shotgun"
	s.sky = "snow"
	s.save()
	var t := KvStory.kept(F)
	assert_eq(t.who, "meera")
	assert_eq(t.wear.body, "wool")
	assert_eq(t.wear.head, "")
	assert_eq(t.carry, "shotgun")
	assert_eq(t.sky, "storm", "a sky one hasn't earned is not kept")
	DirAccess.remove_absolute(F)


func test_everybody_begins_with_three_plain_sets_and_everything_else_has_a_way() -> void:
	var s := KvStory.new()
	assert_eq(KvFrames.many(s), 9)
	for set_: String in KvFrames.SETS:
		assert_true(KvFrames.word(set_) != "", set_)
		for kind: String in KvFrames.KINDS:
			assert_true(ResourceLoader.exists(KvFrames.file(kind, set_)), set_ + kind)
			if KvFrames.SETS[set_][0] != "free":
				assert_true(KvFrames.goal(kind, set_) != "", set_ + kind)
				assert_false(KvFrames.has(s, kind, set_), set_ + kind)
				assert_true(KvFrames.progress(s, kind, set_)[1] > 0)
	assert_false(KvFrames.has(s, "face", "no such"))


func test_a_milestone_gives_its_frame_once_and_for_good() -> void:
	const F := "user://test_kv_frames.cfg"
	DirAccess.remove_absolute(F)
	var s := KvStory.kept(F)
	s.frame.face = "gold"                    # not yours: not kept
	var l := {}
	for i in 2:
		l = s.night({"level": 1, "people": 12, "before": 6, "lasted": 1.0, "up": true, "beaten": 0})
	assert_true("frame_face_copper" in l.fresh, str(l.fresh))
	assert_false("frame_name_copper" in l.fresh)
	s.save()
	var t := KvStory.kept(F)
	assert_eq(t.frame.face, "driftwood")
	assert_true(KvFrames.has(t, "face", "copper"))
	assert_eq(KvFrames.give(t), [], "once")
	t.tide_embers = 3100
	assert_true("frame_name_lantern" in KvFrames.give(t))
	t.turn_tide(t.tide + 2)                  # a new season: the lamps are out, the frame stays
	assert_eq(t.tide_embers, 0)
	assert_true(KvFrames.has(t, "name", "lantern"))
	assert_false(KvFrames.has(t, "face", "moon"), "nobody has the Night Pass yet")
	DirAccess.remove_absolute(F)


func test_frames_can_be_put_on_only_when_they_are_yours() -> void:
	var h := _home()
	h.face.choose("frame:face:tin")
	assert_eq(h.story.frame.face, "tin")
	h.face.choose("frame:face:moon")
	assert_eq(h.story.frame.face, "tin")
	h.face.choose("frame:face:driftwood")
	h.free()
