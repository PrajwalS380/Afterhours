extends "res://tests/test_case.gd"
## UX-005: the text-and-button size setting (never smaller than Normal, so touch targets stay ≥ 48 dp).

const SettingsScript := preload("res://game/autoload/settings.gd")
const TEST_PATH := "user://test_ui_scale.cfg"


func test_scale_values_are_safe() -> void:
	assert_eq(SettingsScript.ui_scale_of(1.3), 1.3)
	assert_eq(SettingsScript.ui_scale_of(1.15), 1.15)
	assert_eq(SettingsScript.ui_scale_of(0.5), 1.0, "unknown or too small → Normal")
	assert_eq(SettingsScript.ui_scale_of("big"), 1.0)
	assert_eq(SettingsScript.ui_scale_of(null), 1.0)
	for s in SettingsScript.UI_SCALES:
		assert_true(s >= 1.0, "never shrinks touch targets")


func test_panel_sets_and_applies_scale() -> void:
	var real_path: String = Settings._path
	var before := Settings.ui_scale_of(Settings.get_value("ui", "scale"))
	Settings.load_from_disk(TEST_PATH)
	var holder := Control.new()
	add_child(holder)
	var panel := SettingsPanel.new()
	holder.add_child(panel)
	var texts: Array = panel.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_true(texts.has("Normal") and texts.has("Large") and texts.has("Extra large"), "AC1")
	panel.set_ui_scale(1.3)
	assert_true(is_equal_approx(get_tree().root.content_scale_factor, 1.3), "applied at once")
	var reloaded = SettingsScript.new()
	reloaded.load_from_disk(TEST_PATH)
	assert_eq(reloaded.get_value("ui", "scale"), 1.3, "saved")
	reloaded.free()
	holder.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.load_from_disk(real_path)
	get_tree().root.content_scale_factor = before
