extends "res://tests/test_case.gd"
## G1 look test (GFX-007): frame statistics and the temporary tier override.

const LookTest := preload("res://game/scenes/look_test/look_test.gd")


func test_summary_of_steady_frames() -> void:
	var frames := PackedFloat32Array()
	for i in 100:
		frames.append(16.6667)
	var r := LookTest.summarize(Graphics.Tier.MEDIUM, frames, 50)
	assert_near(r.avg_fps, 60.0, 0.1)
	assert_near(r.low_fps, 60.0, 0.1)
	assert_eq(r.draws, 50)


func test_one_percent_low_catches_stutter() -> void:
	var frames := PackedFloat32Array()
	for i in 198:
		frames.append(16.6667)
	frames.append(100.0)   # two big hitches in 200 frames
	frames.append(100.0)
	var r := LookTest.summarize(Graphics.Tier.LOW, frames, 0)
	assert_true(r.avg_fps > 55.0, "average hides the hitches (%.1f)" % r.avg_fps)
	assert_near(r.low_fps, 10.0, 0.1, "1 % low shows them")


func test_empty_run_is_safe() -> void:
	var r := LookTest.summarize(Graphics.Tier.HIGH, PackedFloat32Array(), 0)
	assert_eq(r.frames, 0)


func test_force_tier_does_not_change_the_saved_choice() -> void:
	var saved: Variant = Settings.get_value("graphics", "quality_tier")
	Graphics.force_tier(Graphics.Tier.HIGH)
	assert_eq(Graphics.tier, Graphics.Tier.HIGH)
	assert_eq(Settings.get_value("graphics", "quality_tier"), saved)
	Graphics.force_tier(Graphics.Tier.LOW)
	assert_eq(Graphics.tier, Graphics.Tier.LOW)
	Graphics.force_tier(-1)
	assert_eq(Graphics.tier_name(), Graphics.tier_name(Graphics.TIER_NAMES.get(str(saved), Graphics.detected)))
