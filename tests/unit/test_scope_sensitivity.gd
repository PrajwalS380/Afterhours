extends "res://tests/test_case.gd"
## CBT-011 AC2/AC3 and CBT-012 AC2/AC3: each scope has its own touch and gyro sensitivity; both gyro axes invert;
## extreme values clamp; Reset restores defaults.

const SettingsScript := preload("res://game/autoload/settings.gd")
const TEST_PATH := "user://test_scope_sens.cfg"
const PlayerScene := preload("res://game/actors/player.tscn")
const KESTREL := preload("res://game/data/weapons/kestrel_ar.tres")


func test_which_setting_is_read() -> void:
	assert_eq(LocalInput.sens_key(false, "optic_4x", false), "look_sensitivity", "not aiming → hip")
	assert_eq(LocalInput.sens_key(true, "", false), "ads_look_sensitivity", "iron sights")
	assert_eq(LocalInput.sens_key(true, "optic_reddot", false), "ads_sens_optic_reddot")
	assert_eq(LocalInput.sens_key(true, "optic_2x", false), "ads_sens_optic_2x")
	assert_eq(LocalInput.sens_key(true, "optic_4x", true), "gyro_sens_optic_4x")
	assert_eq(LocalInput.sens_key(true, "", true), "gyro_ads_sensitivity")
	assert_eq(LocalInput.sens_key(false, "", true), "gyro_sensitivity")
	for scope in LocalInput.SCOPES:
		for k in ["ads_sens_" + scope, "gyro_sens_" + scope]:
			assert_true(SettingsScript.DEFAULTS.controls.has(k), "default for " + k)
			assert_true(SettingsPanel.SLIDERS.any(func(r: Array) -> bool: return r[0] == k), "slider for " + k)


func test_optic_from_the_gun_in_hand() -> void:
	var world := Node3D.new()
	add_child(world)
	var b: PlayerBody = PlayerScene.instantiate()
	world.add_child(b)
	assert_eq(LocalInput.current_optic(b), "", "no gun")
	b.give_weapon(KESTREL)
	assert_eq(LocalInput.current_optic(b), "")
	b.current_weapon().attachments["optic"] = "optic_4x"
	assert_eq(LocalInput.current_optic(b), "optic_4x")
	b.current_weapon().attachments["optic"] = "something_else"
	assert_eq(LocalInput.current_optic(b), "", "unknown optics fall back to iron sights")
	world.free()


func test_gyro_axes_invert_and_clamp() -> void:
	var g := Vector3(1.0, 1.0, 0.0)
	assert_near(LocalInput.gyro_to_look(g, 0.1, 1.0, false, true).x, -0.1, 0.0001, "left/right inverted")
	assert_near(LocalInput.gyro_to_look(g, 0.1, 1.0, true, false).y, -0.1, 0.0001, "up/down inverted")
	assert_near(LocalInput.gyro_to_look(g, 0.1, 99.0, false).x, 0.1 * LocalInput.MAX_SENS, 0.0001)
	assert_near(LocalInput.gyro_to_look(g, 0.1, -3.0, false).x, 0.1 * LocalInput.MIN_SENS, 0.0001)


func test_saved_and_reset() -> void:
	var real_path: String = Settings._path
	Settings.load_from_disk(TEST_PATH)
	var holder := Control.new()
	add_child(holder)
	var panel := SettingsPanel.new()
	holder.add_child(panel)
	panel._sliders["ads_sens_optic_4x"].value = 1.25
	var reloaded = SettingsScript.new()
	reloaded.load_from_disk(TEST_PATH)
	assert_near(float(reloaded.get_value("controls", "ads_sens_optic_4x")), 1.25, 0.0001)
	reloaded.free()
	panel.reset_aim()
	assert_near(float(Settings.get_value("controls", "ads_sens_optic_4x")), 0.3, 0.0001)
	assert_near(panel._sliders["ads_sens_optic_4x"].value, 0.3, 0.0001)
	holder.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
	Settings.load_from_disk(real_path)
