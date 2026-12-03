extends "res://tests/test_case.gd"
## UX-002: layered city ambience per district (traffic, distant music, neon hum); quieter indoors.


func test_loops_exist_and_repeat() -> void:
	for s in [SoundBank.traffic_loop, SoundBank.music_loop, SoundBank.hum_loop]:
		assert_true(s != null)
		assert_eq((s as AudioStreamWAV).loop_mode, AudioStreamWAV.LOOP_FORWARD)
		assert_true((s as AudioStreamWAV).data.size() > 1000)


func test_each_district_has_its_own_mix() -> void:
	var c := CityAmbience.new()
	c.district = "market"
	add_child(c)
	assert_eq(c.players.keys().size(), 3, "traffic, music and hum")
	var market_music := c.volume_of("music")
	c.set_district("range")
	assert_false(c.players.has("music"), "no club music at the range")
	assert_true(c.players.has("traffic") and c.players.has("hum"))
	c.set_district("harbour")
	assert_true(c.volume_of("music") < market_music, "the market is louder than the harbour")
	c.set_district("nowhere")
	assert_eq(c.district, "harbour", "unknown → harbour")
	c.free()


func test_indoors_is_quieter() -> void:
	var audio := CombatAudio.new()
	add_child(audio)
	var c := CityAmbience.new()
	c.audio = audio
	add_child(c)
	var out := c.volume_of("traffic")
	audio.indoor = true
	assert_near(c.volume_of("traffic"), out + CityAmbience.INDOOR_DUCK_DB, 0.001)
	c.free()
	audio.free()


func test_scene_fx_installs_it() -> void:
	var root := Node3D.new()
	add_child(root)
	var fx := SceneFx.install(root, null, null, [], "range")
	assert_true(fx.city is CityAmbience)
	assert_eq((fx.city as CityAmbience).district, "range")
	root.free()
