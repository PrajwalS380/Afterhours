extends "res://tests/test_case.gd"
## Visual sound indicators (UX-003) and haptics settings (UX-006).

const TEST_PATH := "user://test_accessibility_settings.cfg"


func test_screen_angle() -> void:
	var at := Vector3.ZERO
	assert_near(SoundIndicators.screen_angle(at, 0.0, Vector3(0, 0, -10)), 0.0, 0.001, "ahead")
	assert_near(SoundIndicators.screen_angle(at, 0.0, Vector3(10, 0, 0)), PI / 2.0, 0.001, "to the right")
	assert_near(SoundIndicators.screen_angle(at, 0.0, Vector3(-10, 0, 0)), -PI / 2.0, 0.001, "to the left")
	assert_near(absf(SoundIndicators.screen_angle(at, 0.0, Vector3(0, 0, 10))), PI, 0.001, "behind")
	assert_near(SoundIndicators.screen_angle(at, PI / 2.0, Vector3(-10, 0, 0)), 0.0, 0.001, "turned left: now ahead")


func test_marks_only_when_turned_on_and_fade() -> void:
	Settings.load_from_disk(TEST_PATH)
	var s := SoundIndicators.new()
	add_child(s)
	EventBus.sound_heard.emit(Vector3(5, 0, 0), "gunshot", 0.8)
	assert_eq(s.marks.size(), 0, "off by default")
	Settings.set_value("audio", "sound_indicators", true)
	EventBus.sound_heard.emit(Vector3(5, 0, 0), "gunshot", 0.8)
	EventBus.sound_heard.emit(Vector3(0, 0, 5), "step", 0.3)
	assert_eq(s.marks.size(), 2)
	s.marks[0][0] -= 5.0   # an old one
	s._process(0.0)
	assert_eq(s.marks.size(), 1, "old marks fade out")
	s.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_haptics_respect_the_switch() -> void:
	Settings.load_from_disk(TEST_PATH)
	assert_true(bool(Settings.get_value("controls", "haptics")), "on by default")
	Settings.set_value("controls", "haptics", false)
	Haptics.buzz(50, 1.0)   # must not error with it off (and is a no-op on desktop either way)
	assert_false(bool(Settings.get_value("controls", "haptics")))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))
