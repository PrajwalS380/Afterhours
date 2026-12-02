extends "res://tests/test_case.gd"
## One language setting for the app text and the server's messages (UX-007 + Agent B's B-30).

const TEST_PATH := "user://test_language_settings.cfg"


func test_one_choice_drives_app_text() -> void:
	Settings.load_from_disk(TEST_PATH)
	var before := TranslationServer.get_locale()
	Settings.set_value("profile", "language", "hi")
	Settings.apply_language()
	assert_eq(TranslationServer.get_locale(), "hi")
	Settings.set_value("profile", "language", "hinglish")
	Settings.apply_language()
	assert_eq(TranslationServer.get_locale(), "en", "Hinglish: app text in English, server messages in Hinglish")
	Settings.sync_language_to_server()   # signed out: does nothing, no error
	TranslationServer.set_locale(before)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_profile_has_no_second_language_switch() -> void:
	var p := ProfileScreen.new()
	assert_false(p.has_method("set_language"), "the language lives in Settings only")
	p.free()
