extends "res://tests/test_case.gd"
## Guards decisions that must not change by accident.

const BuildInfo := preload("res://game/core/build_info.gd")


func _android_preset() -> Dictionary:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg must load")
	for section in cfg.get_sections():
		if section.ends_with(".options"):
			continue
		if cfg.get_value(section, "platform", "") == "Android":
			var options := {}
			for key in cfg.get_section_keys(section + ".options"):
				options[key] = cfg.get_value(section + ".options", key)
			return options
	failures.append("no Android export preset found")
	return {}


func test_dev_app_id_d22() -> void:
	assert_eq(_android_preset().get("package/unique_name"), "com.afterhoursgame.app.dev")


func test_arm64_only_d26() -> void:
	var preset := _android_preset()
	assert_eq(preset.get("architectures/arm64-v8a"), true)
	assert_eq(preset.get("architectures/armeabi-v7a"), false)
	assert_eq(preset.get("architectures/x86"), false)
	assert_eq(preset.get("architectures/x86_64"), false)


func test_internet_permission() -> void:
	assert_eq(_android_preset().get("permissions/internet"), true)


func test_build_info_present() -> void:
	assert_false(BuildInfo.VERSION.is_empty())
	assert_true(BuildInfo.BUILD_NUMBER >= 0)


func test_main_scene_is_boot() -> void:
	assert_eq(ProjectSettings.get_setting("application/run/main_scene"), "res://game/scenes/boot/boot.tscn")
