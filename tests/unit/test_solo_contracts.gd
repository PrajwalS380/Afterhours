extends "res://tests/test_case.gd"
## SP-004 Solo Contracts: time trial, stealth vault and sharpshooter; star ratings; weekly rotation; offline only.
## Everything is freed at once, not queued: the next test may start in the same frame, in the middle of this city.

const TEST_PATH := "user://test_contracts.cfg"


func _places() -> Dictionary:
	var map := HarbourMap.new()
	add_child(map)
	map.build(2026)
	var p := SoloContracts.places_of(map)
	map.free()
	return p


func test_weekly_rotation_is_the_same_on_every_phone_and_changes_each_week() -> void:
	var places := _places()
	var a := SoloContracts.weekly(100, places)
	var b := SoloContracts.weekly(100, places)
	var c := SoloContracts.weekly(101, places)
	assert_eq(a.map(func(x: Dictionary) -> String: return x.kind), SoloContracts.KINDS, "one of each kind")
	assert_eq(str(a[0].checkpoints), str(b[0].checkpoints), "same week, same route")
	assert_true(str(a[0].checkpoints) != str(c[0].checkpoints) or str(a[1].targets) != str(c[1].targets), "next week is different")
	assert_eq((a[0].checkpoints as Array).size(), SoloContracts.CHECKPOINTS)
	assert_eq((a[1].targets as Array).size(), SoloContracts.TARGETS)
	assert_eq((a[2].sentries as Array).size(), SoloContracts.SENTRIES)
	assert_eq(str(a[0].id), "w100_time_trial")
	for t in a[1].targets:
		var d := Vector2(t.pos.x - a[1].start.x, t.pos.z - a[1].start.z).length()
		assert_true(d >= 19.9 and d <= 70.1, "targets 20–70 m away")


func test_weeks_start_on_monday() -> void:
	var monday := 1764547200.0                 # Mon 1 Dec 2025 00:00 UTC
	assert_eq(SoloContracts.week_index(monday), SoloContracts.week_index(monday + 6 * 86400 + 86399))
	assert_eq(SoloContracts.week_index(monday) - 1, SoloContracts.week_index(monday - 1))


func test_star_ratings() -> void:
	var tt := {"kind": "time_trial", "par_s": 40.0, "limit_s": 100.0}
	assert_eq(SoloContracts.stars(tt, {"done": true, "time_s": 45.0}), 3)
	assert_eq(SoloContracts.stars(tt, {"done": true, "time_s": 60.0}), 2)
	assert_eq(SoloContracts.stars(tt, {"done": true, "time_s": 90.0}), 1)
	assert_eq(SoloContracts.stars(tt, {"done": false, "time_s": 10.0}), 0, "not finished = no stars")
	var ss := {"kind": "sharpshooter"}
	assert_eq(SoloContracts.stars(ss, {"done": true, "time_s": 20.0}), 3)
	assert_eq(SoloContracts.stars(ss, {"done": true, "time_s": 35.0}), 2)
	assert_eq(SoloContracts.stars(ss, {"done": true, "time_s": 55.0}), 1)
	var sv := {"kind": "stealth_vault"}
	assert_eq(SoloContracts.stars(sv, {"done": true, "time_s": 60.0, "seen": 0}), 3, "unseen = 3 stars")
	assert_eq(SoloContracts.stars(sv, {"done": true, "time_s": 60.0, "seen": 2}), 1)
	assert_eq(SoloContracts.stars_text(2), "★★☆")


func test_sentry_sight_cone() -> void:
	var s := Vector3.ZERO
	assert_true(SoloContracts.in_view(s, 0.0, Vector3(0, 0, -10)), "straight ahead")
	assert_false(SoloContracts.in_view(s, 0.0, Vector3(0, 0, 10)), "behind")
	assert_false(SoloContracts.in_view(s, 0.0, Vector3(0, 0, -25)), "too far")
	assert_true(SoloContracts.in_view(s, PI / 2, Vector3(10, 0, 0)), "facing +X")


func test_best_stars_are_kept_on_the_phone_only() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	assert_eq(SoloContracts.best("w1_sharpshooter", TEST_PATH), 0)
	assert_true(SoloContracts.record("w1_sharpshooter", 2, TEST_PATH))
	assert_false(SoloContracts.record("w1_sharpshooter", 1, TEST_PATH), "worse run doesn't replace")
	assert_eq(SoloContracts.best("w1_sharpshooter", TEST_PATH), 2)
	var rows := SoloContracts.menu(1, TEST_PATH)
	assert_eq(rows.size(), 3)
	assert_eq(int(rows[1].best), 2)
	DirAccess.remove_absolute(TEST_PATH)


func _run(kind: String) -> Node:
	DirAccess.remove_absolute(TEST_PATH)
	ContractRun.next_kind = kind
	ContractRun.next_week = 100
	ContractRun.save_path = TEST_PATH
	var run: Node = load("res://game/modes/contracts/contract_run.tscn").instantiate()
	run.with_ui = false
	add_child(run)
	await get_tree().physics_frame
	return run


func test_time_trial_run_finishes_with_stars() -> void:
	var run: Node = await _run("time_trial")
	assert_eq(str(run.contract.kind), "time_trial")
	for cp in run.contract.checkpoints:
		run.player.global_position = cp
		await get_tree().physics_frame
		await get_tree().physics_frame
	assert_true(run.finished, "all checkpoints passed")
	assert_true(run.result.done)
	assert_eq(int(run.result.stars), 3, "a fast run gets 3 stars")
	assert_eq(SoloContracts.best(str(run.contract.id), TEST_PATH), 3, "best saved")
	run.free()
	DirAccess.remove_absolute(TEST_PATH)


func test_sharpshooter_counts_downed_targets() -> void:
	var run: Node = await _run("sharpshooter")
	var dummies := run.find_children("*", "TargetDummy", true, false)
	assert_eq(dummies.size(), SoloContracts.TARGETS)
	for d in dummies:
		d.hit_taken.emit(100.0, "head", true)
	await get_tree().physics_frame
	assert_true(run.finished and run.result.done, "all targets down = done")
	run.free()
	DirAccess.remove_absolute(TEST_PATH)


func test_stealth_sentries_spot_you_and_the_terminal_needs_a_hold() -> void:
	var run: Node = await _run("stealth_vault")
	var s: Dictionary = run.sentries[0]
	run.elapsed = 0.0
	run._watch(0.0, s.pos + Vector3(0, 0, 0.0))      # standing on the sentry = seen
	assert_eq(run.seen, 1)
	run._watch(0.1, s.pos)
	assert_eq(run.seen, 1, "same sentry looks away for a moment")
	run.seen = 0
	for x in run.sentries:
		x.cooldown = 999.0                           # keep them quiet for the hold check
	run.player.global_position = run.contract.terminal
	run.hold = SoloContracts.VAULT_HOLD_S - 0.01
	await get_tree().physics_frame
	assert_false(run.finished, "not holding INTERACT = no win")
	run.hold = SoloContracts.VAULT_HOLD_S - 0.01
	run.controller.drive = false
	run.player.interact_held = true
	await get_tree().physics_frame
	assert_true(run.finished and run.result.done, "held at the terminal = done")
	assert_eq(int(run.result.stars), 3, "never seen = 3 stars")
	run.free()
	DirAccess.remove_absolute(TEST_PATH)


func test_lobby_lists_this_weeks_contracts() -> void:
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	var page: Control = lobby.open_contracts()
	var starts := page.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Start")
	assert_eq(starts.size(), 3, "three contracts this week")
	lobby.free()


func test_end_screen_shows_stars_and_says_nothing_is_earned() -> void:
	DirAccess.remove_absolute(TEST_PATH)
	ContractRun.next_kind = "sharpshooter"
	ContractRun.next_week = 100
	ContractRun.save_path = TEST_PATH
	var run: Node = load("res://game/modes/contracts/contract_run.tscn").instantiate()
	add_child(run)
	await get_tree().physics_frame
	assert_true(run.progress_text().begins_with("Targets 0 / 8"))
	run.elapsed = 20.0
	run._finish(true)
	var texts := run.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has(ContractRun.end_text(run.result)), "stars shown")
	assert_true(texts.any(func(t: String) -> bool: return t.contains("no rewards")), "no rewards")
	assert_false(run.touch.enabled, "controls off behind the result")
	run.free()
	DirAccess.remove_absolute(TEST_PATH)
