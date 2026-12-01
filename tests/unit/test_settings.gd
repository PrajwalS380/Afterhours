extends "res://tests/test_case.gd"

const SettingsScript := preload("res://game/autoload/settings.gd")
const TEST_PATH := "user://test_settings.cfg"


func _fresh_settings():
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	var settings = SettingsScript.new()
	settings.load_from_disk(TEST_PATH)
	return settings


func test_defaults_used_when_no_file() -> void:
	var settings = _fresh_settings()
	assert_eq(settings.get_value("graphics", "quality_tier"), "auto")
	assert_eq(settings.get_value("controls", "gyro_enabled"), false)
	settings.free()


func test_unknown_key_returns_null() -> void:
	var settings = _fresh_settings()
	assert_eq(settings.get_value("nope", "missing"), null)
	settings.free()


func test_value_survives_reload() -> void:
	var settings = _fresh_settings()
	settings.set_value("graphics", "quality_tier", "low")
	settings.free()
	var reloaded = SettingsScript.new()
	reloaded.load_from_disk(TEST_PATH)
	assert_eq(reloaded.get_value("graphics", "quality_tier"), "low")
	reloaded.free()
