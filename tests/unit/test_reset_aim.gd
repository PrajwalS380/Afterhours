extends "res://tests/test_case.gd"
## CBT-012 edge case: "Reset aim to defaults" puts every aim slider back, saves it and moves the sliders.

const TEST_PATH := "user://test_reset_aim.cfg"


func test_reset_puts_every_aim_slider_back() -> void:
	var real_path: String = Settings._path
	Settings.load_from_disk(TEST_PATH)
	for s in SettingsPanel.SLIDERS:
		Settings.set_value("controls", s[0], float(s[3]))   # everything at its maximum
	var panel := SettingsPanel.new()
	add_child(panel)
	var reset: Button = panel.find_child("ResetAim", true, false)
	assert_true(reset != null, "the button is there")
	reset.pressed.emit()
	for s in SettingsPanel.SLIDERS:
		var key: String = s[0]
		var want: float = Settings.DEFAULTS.controls[key]
		assert_near(float(Settings.get_value("controls", key)), want, 0.001, "%s saved back to default" % key)
		assert_near((panel._sliders[key] as HSlider).value, want, 0.001, "%s slider moved" % key)
	assert_eq(Settings.get_value("controls", "gyro_mode"), Settings.DEFAULTS.controls.gyro_mode, "gyro mode is not an aim slider: left alone")
	panel.free()
	Settings.load_from_disk(real_path)
	DirAccess.remove_absolute(TEST_PATH)
