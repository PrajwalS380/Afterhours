extends "res://tests/test_case.gd"
## ACC-007: intro on first launch, resume the tutorial at the last ticked step, replay it from Settings, and the
## first-online-match prompt after the bot match.

const TEST_PATH := "user://test_onboarding.cfg"


func _fresh() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.load_from_disk(TEST_PATH)


func _done() -> void:
	Settings.load_from_disk()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_intro_first_then_never_again() -> void:
	_fresh()
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	var intros := lobby.find_children("*", "IntroScreen", true, false)
	assert_eq(intros.size(), 1, "first launch: the intro comes first")
	(intros[0] as IntroScreen).finish()
	assert_true(bool(Settings.get_value("profile", "intro_seen")))
	lobby.free()
	lobby = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	assert_eq(lobby.find_children("*", "IntroScreen", true, false).size(), 0, "returning player: no intro")
	lobby.free()
	_done()


func test_tutorial_resumes_and_replays() -> void:
	_fresh()
	Settings.set_value("profile", "tutorial_step", 3)
	var g := TutorialGuide.new()
	add_child(g)
	assert_eq(g.step, 3, "edge case: quit mid-tutorial → resume at the last ticked step")
	g.free()
	TutorialGuide.prepare_replay()
	assert_eq(int(Settings.get_value("profile", "tutorial_step")), 0, "AC4: replay starts from step 1")
	var range_script = load("res://game/scenes/training/training_range.gd")
	assert_true(range_script.tutorial_next, "the Training Range opens with the tutorial")
	range_script.tutorial_next = false
	var holder := Control.new()
	add_child(holder)
	var panel := SettingsPanel.new()
	holder.add_child(panel)
	assert_true(panel.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Replay tutorial"),
		"AC4: in Settings")
	holder.free()
	_done()


func test_first_online_match_prompt() -> void:
	_fresh()
	assert_false(load("res://game/scenes/boot/boot.gd").wants_online_prompt(), "not before the tutorial")
	Settings.set_value("profile", "tutorial_done", true)
	Settings.set_value("profile", "intro_seen", true)
	assert_false(load("res://game/scenes/boot/boot.gd").wants_online_prompt(), "not before a bot match")
	Settings.set_value("profile", "bot_match_done", true)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	assert_true(lobby.online_prompt != null, "after the bot match: the first online match is offered")
	lobby.dismiss_online_prompt()
	assert_true(lobby.online_prompt == null)
	lobby.free()
	assert_false(load("res://game/scenes/boot/boot.gd").wants_online_prompt(), "Later: not asked again")
	Settings.set_value("profile", "online_prompt_off", false)
	Settings.set_value("profile", "online_played", true)
	assert_false(load("res://game/scenes/boot/boot.gd").wants_online_prompt(), "already played online")
	_done()
