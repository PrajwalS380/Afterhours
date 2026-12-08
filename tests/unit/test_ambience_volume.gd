extends "res://tests/test_case.gd"
## UX-002 AC3: city ambience has its own volume, saved, and it plays on its own bus (still through the street reverb).

const TEST_PATH := "user://test_ambience_volume.cfg"


func test_ambience_plays_on_its_own_bus_with_its_own_volume() -> void:
	var real_path: String = Settings._path
	Settings.load_from_disk(TEST_PATH)
	var city := CityAmbience.new()
	add_child(city)
	city.set_district("market")
	for layer in city.players:
		assert_eq(String((city.players[layer] as AudioStreamPlayer).bus), "Ambience", "%s on the ambience bus" % layer)
	var bus := Settings.ambience_bus()
	assert_eq(AudioServer.get_bus_send(bus), &"World", "still gets the street reverb")
	var panel := SettingsPanel.new()
	add_child(panel)
	var slider: HSlider = panel.find_child("Volume_ambience_volume", true, false)
	assert_true(slider != null, "a slider in Settings")
	slider.value = 0.5
	assert_near(float(Settings.get_value("audio", "ambience_volume")), 0.5, 0.001, "saved")
	assert_near(AudioServer.get_bus_volume_db(bus), linear_to_db(0.5), 0.01, "applied at once")
	slider.value = 0.0
	assert_true(AudioServer.get_bus_volume_db(bus) <= -79.0, "zero is silent")
	panel.free()
	city.free()
	Settings.load_from_disk(real_path)
	Settings.apply_audio()
	DirAccess.remove_absolute(TEST_PATH)
