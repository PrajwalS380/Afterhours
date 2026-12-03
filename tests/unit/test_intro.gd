extends "res://tests/test_case.gd"
## L-10a first launch "3:17" (DR-001, DR-002 client, DR-003): seeded details, beats, choices, skip, short version.

const TEST_PATH := "user://test_intro.cfg"


func _fresh() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	IntroSeed.path = TEST_PATH


func _done() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	IntroSeed.path = IntroSeed.SAVE_PATH


func _intro() -> IntroScene:
	var s: IntroScene = load("res://game/scenes/intro/intro.tscn").instantiate()
	s.with_backend = false
	add_child(s)
	return s


func test_window_number_matches_the_servers_container_formula() -> void:
	# Server (tutorial.ts): container = "3-" + (10 + parseInt(first 8 hex, 16) % 90)
	assert_eq(IntroSeed.container_number("0000002a00000000"), "3-%d" % (10 + 42 % 90))
	assert_eq(IntroSeed.container_number("ffffffff00000000"), "3-%d" % (10 + 4294967295 % 90))
	assert_eq(IntroSeed.container_number("zz"), "3-10", "a bad seed never crashes")


func test_seeded_details_repeat_per_install_and_differ_between_installs() -> void:
	var a := IntroSeed.details("1234abcd00000000")
	assert_eq(a, IntroSeed.details("1234abcd00000000"), "replays are identical (AC9)")
	var differs := 0
	for s in ["0000000100000000", "00000aaa00000000", "7fff123400000000", "deadbeef00000000"]:
		if IntroSeed.details(s) != a:
			differs += 1
	assert_eq(differs, 4, "other installs see other details")
	var order: Array = a.blackout
	var sorted := order.duplicate()
	sorted.sort()
	assert_eq(sorted, range(IntroSeed.BLOCKS), "every block goes dark once")


func test_seed_is_made_once_and_the_servers_seed_wins() -> void:
	_fresh()
	var s := IntroSeed.local_seed()
	assert_eq(s.length(), 16)
	assert_eq(IntroSeed.local_seed(), s, "kept")
	IntroSeed.adopt_server_seed("ABCDEF0123456789")
	assert_eq(IntroSeed.local_seed(), "abcdef0123456789")
	IntroSeed.adopt_server_seed("not-a-seed")
	assert_eq(IntroSeed.local_seed(), "abcdef0123456789")
	_done()


func test_progress_finishes_at_the_title_or_a_skip() -> void:
	_fresh()
	assert_true(IntroSeed.should_play_full())
	IntroSeed.save_progress({"beat": "window", "answered": true, "noticed_number": true})
	assert_true(IntroSeed.should_play_full(), "a crash mid-intro plays it again")
	var p := IntroSeed.server_payload()
	assert_eq(p.beat, "window")
	assert_true(p.answered and p.noticed_number)
	assert_true(int(p.client_ts) > 0)
	IntroSeed.save_progress({"skipped_at": "call"})
	assert_false(IntroSeed.should_play_full(), "skipped = finished")
	var dev := IntroSeed.device_profile()
	assert_eq(dev.keys().size(), 6, "only the allowed fields (DR-002 AC2)")
	_done()


func test_call_answer_decline_and_silence() -> void:
	_fresh()
	var s := _intro()
	assert_true(s.full)
	assert_eq(s.beat, IntroScene.Beat.CALL, "the call is the very first screen (AC1)")
	s.answer()
	assert_eq(s.beat, IntroScene.Beat.VOICE)
	assert_true(s.caption.contains("3:17"), "captions on for the voice line")
	s.queue_free()
	_fresh()
	s = _intro()
	s.decline()
	assert_eq(s.beat, IntroScene.Beat.CALL, "it rings once more")
	s.decline()
	assert_eq(s.beat, IntroScene.Beat.WINDOW, "never ends the app (AC3)")
	assert_eq(s.caption, "Fine. Look outside anyway.")
	s.queue_free()
	_fresh()
	s = _intro()
	s.beat_t = 15.99
	s._process(0.02)
	assert_eq(s.beat, IntroScene.Beat.VOICE, "plays on as a film after 16 s (AC4)")
	assert_false(s.answered)
	s.queue_free()
	_done()


func test_window_look_reveals_and_notices_the_number() -> void:
	_fresh()
	var s := _intro()
	s.goto(IntroScene.Beat.WINDOW)
	s.look(0.0, -0.9)
	s._tick_window(0.016)
	assert_true(s.suv_seen, "looking down shows the SUV (AC7)")
	s.look(0.0, 1.8)
	s._tick_window(0.016)
	assert_true(s.lightning, "looking up: lightning")
	var dir: Vector3 = s._frame_label.global_position - s._cam.global_position
	s.look(atan2(-dir.x, -dir.z) - s.yaw, atan2(dir.y, Vector2(dir.x, dir.z).length()) - s.pitch)
	s._tick_window(0.6)
	assert_false(s.noticed)
	s._tick_window(0.6)
	assert_true(s.noticed, "a 1 s look at the frame number is remembered (AC8)")
	assert_true(IntroSeed.progress().noticed_number)
	s.beat_t = 12.0
	s._process(0.0)
	assert_eq(s.beat, IntroScene.Beat.BLACKOUT, "both paths reach the blackout on time")
	s.queue_free()
	_done()


func test_blackout_goes_block_by_block_and_the_run_reaches_the_roof() -> void:
	_fresh()
	var s := _intro()
	s.goto(IntroScene.Beat.BLACKOUT)
	s.beat_t = IntroScene.block_dark_at(2) + 0.01
	s._tick_blackout()
	assert_eq(s.blocks_dark(), 3)
	s.beat_t = 7.9
	s._tick_blackout()
	assert_eq(s.blocks_dark(), IntroSeed.BLOCKS)
	s.goto(IntroScene.Beat.RUN)
	assert_true(s.player != null and s.controller != null, "the run uses the real player body and input (AC1)")
	s._tick_run(IntroScene.IDLE_GLOW_S + 0.1)
	assert_true(s._footprints[0].visible, "standing still shows the footprints (AC3)")
	assert_eq(IntroScene.next_waypoint(Vector3(0, IntroScene.ROOM_Y, 0)), Vector3(0, IntroScene.ROOM_Y, 2.6))
	s.player.global_position = Vector3(0, IntroScene.ROOF_Y + 0.1, IntroScene.ROOF_EDGE_Z + 0.2)
	s._tick_run(0.016)
	assert_eq(s.beat, IntroScene.Beat.REVEAL)
	s.beat_t = 8.0
	s._process(0.0)
	assert_eq(s.beat, IntroScene.Beat.TITLE)
	assert_false(IntroSeed.should_play_full(), "reaching the title finishes the intro (DR-003 AC7)")
	s.queue_free()
	_done()


func test_skip_lands_on_the_title_and_later_launches_are_short() -> void:
	_fresh()
	var s := _intro()
	assert_true(s._skip.visible, "Skip from the first second (AC14)")
	s.skip()
	assert_eq(s.beat, IntroScene.Beat.TITLE)
	assert_eq(IntroSeed.progress().skipped_at, "call")
	var enter := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "ENTER THE NIGHT")
	assert_eq(enter.size(), 1)
	assert_true((enter[0] as Button).is_visible_in_tree(), "button active at once (DR-003 AC10)")
	assert_true((enter[0] as Button).custom_minimum_size.y >= 56.0)
	s.queue_free()
	s = _intro()
	assert_false(s.full, "second launch: the short version (AC8)")
	assert_eq(s.beat, IntroScene.Beat.TITLE)
	assert_false(s._skip.visible)
	s.queue_free()
	IntroScene.replay = true
	s = _intro()
	assert_true(s.full, "Replay intro plays it all again (AC9)")
	assert_eq(s.info, IntroSeed.details(IntroSeed.local_seed()), "with the same seeded details")
	s.queue_free()
	_done()


func test_the_run_can_be_walked_from_the_window_to_the_roof() -> void:
	_fresh()
	var s := _intro()
	s.goto(IntroScene.Beat.RUN)
	s.controller.drive = false
	var p := s.player
	for i in 30 * 30:                                # at most 30 s of walking
		if s.beat != IntroScene.Beat.RUN:
			break
		var to := IntroScene.next_waypoint(p.global_position) - p.global_position
		var c := InputCommand.new()
		c.move = Vector2(0, 1)
		c.yaw = atan2(-to.x, -to.z)
		p.apply_command(c, 1.0 / 30.0)
		await get_tree().physics_frame
	assert_eq(s.beat, IntroScene.Beat.REVEAL, "walked to the roof edge: %s" % p.global_position)
	s.queue_free()
	_done()
