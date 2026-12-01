extends "res://tests/test_case.gd"
## Main lobby (Step 2.8): rooftop backdrop with my avatar, Play + mode select, More panel.

const TEST_PATH := "user://test_lobby_settings.cfg"


func _lobby() -> Control:
	Settings.load_from_disk(TEST_PATH)
	var lobby: Control = load("res://game/scenes/boot/boot.tscn").instantiate()
	add_child(lobby)
	await get_tree().process_frame
	return lobby


func _done(lobby: Control) -> void:
	lobby.free()
	Settings.load_from_disk()
	DirAccess.remove_absolute(TEST_PATH)


func test_mode_is_remembered() -> void:
	var lobby := await _lobby()
	assert_eq(lobby._mode_label.text, "LAST CALL · vs bots", "default works without a server")
	lobby.set_mode("training")
	assert_eq(lobby._mode_label.text, "Training Range")
	assert_eq(Settings.get_value("profile", "mode"), "training")
	_done(lobby)


func test_mode_select_lists_every_mode() -> void:
	var lobby := await _lobby()
	var page: Control = lobby.open_mode_select()
	var texts := page.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	for m in lobby.MODES:
		assert_true(texts.any(func(t: String) -> bool: return t.begins_with(m[1])), m[1])
	_done(lobby)


func test_more_panel_has_dev_tools() -> void:
	var lobby := await _lobby()
	var page: Control = lobby.open_more()
	var texts := page.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_true(texts.has("Connect to dev server"))
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("G1 tests")))
	_done(lobby)


func test_backdrop_shows_my_look() -> void:
	var lobby := await _lobby()
	var code := AvatarRecipe.presets()[4].to_code()
	lobby.backdrop.show_avatar(code)
	await get_tree().process_frame
	assert_eq(lobby.backdrop.person.skin, AvatarRecipe.SKIN[AvatarRecipe.presets()[4].skin])
	_done(lobby)
