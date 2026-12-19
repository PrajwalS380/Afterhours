extends "res://tests/test_case.gd"
## D-1355: the player's Brightness scales each scene's own exposure; 50 leaves the scene as authored.


func test_factor_range() -> void:
	assert_true(absf(Graphics.brightness_factor(50) - 1.0) < 0.001, "50 = as designed")
	assert_true(Graphics.brightness_factor(0) < 0.6 and Graphics.brightness_factor(0) > 0.55, "0 darkens ~0.8 stops")
	assert_true(Graphics.brightness_factor(100) > 1.7 and Graphics.brightness_factor(100) < 1.8, "100 brightens ~0.8 stops")
	assert_true(Graphics.brightness_factor(250) == Graphics.brightness_factor(100), "clamped")


func test_scene_light_follows_setting() -> void:
	var before := int(Settings.get_value("graphics", "brightness"))
	Settings.set_value("graphics", "brightness", 75)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.tonemap_exposure = 1.2
	add_child(we)
	await get_tree().process_frame
	var want := 1.2 * Graphics.brightness_factor(75)
	assert_true(absf(we.environment.tonemap_exposure - want) < 0.001, "a new scene light is scaled from its own value")
	Graphics.set_brightness(25)
	want = 1.2 * Graphics.brightness_factor(25)
	assert_true(absf(we.environment.tonemap_exposure - want) < 0.001, "changing it rescales from the authored value, not the last one")
	Graphics.set_brightness(before)
	assert_true(absf(we.environment.tonemap_exposure - 1.2 * Graphics.brightness_factor(before)) < 0.001)
	we.queue_free()
