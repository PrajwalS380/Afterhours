extends "res://tests/test_case.gd"
## Battery & heat (GFX-004): cooler menus, battery saver, frame caps.

const TEST_PATH := "user://test_battery_settings.cfg"


func test_frame_cap_rules() -> void:
	assert_eq(Graphics.fps_for(0, 60, false, false), 60, "tier default in a match")
	assert_eq(Graphics.fps_for(0, 60, true, false), 30, "menus run at 30")
	assert_eq(Graphics.fps_for(60, 60, false, true), 30, "battery saver wins over a 60 cap")
	assert_eq(Graphics.fps_for(30, 60, false, false), 30, "the player's own cap")
	assert_eq(Graphics.fps_for(0, 30, true, false), 30)


func test_battery_saver_forces_low_and_30fps() -> void:
	Settings.load_from_disk(TEST_PATH)
	Settings.set_value("graphics", "quality_tier", "high")
	Settings.set_value("graphics", "battery_saver", true)
	Graphics.refresh()
	assert_eq(Graphics.tier, Graphics.Tier.LOW)
	assert_eq(Engine.max_fps, 30)
	Settings.set_value("graphics", "battery_saver", false)
	Graphics.refresh()
	assert_eq(Graphics.tier, Graphics.Tier.HIGH, "off again → the chosen tier comes back")
	Settings.set_value("graphics", "quality_tier", "auto")
	Graphics.refresh()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_menu_mode_lowers_resolution() -> void:
	Graphics.menu_mode = true
	Graphics.refresh()
	var menu_scale := get_viewport().scaling_3d_scale
	Graphics.menu_mode = false
	Graphics.refresh()
	assert_true(menu_scale < get_viewport().scaling_3d_scale, "menus render at a lower resolution")
