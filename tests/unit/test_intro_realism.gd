extends "res://tests/test_case.gd"
## L-10b: the intro's realistic night (Realism Book Ch 9, 13, 15, 17), reduced motion, and the caller's voice.

const TEST_PATH := "user://test_intro_realism.cfg"


func _intro(reduced := false) -> IntroScene:
	DirAccess.remove_absolute(TEST_PATH)
	IntroSeed.path = TEST_PATH
	Settings.set_value("accessibility", "reduced_motion", reduced)
	var s: IntroScene = load("res://game/scenes/intro/intro.tscn").instantiate()
	s.with_backend = false
	add_child(s)
	return s


func _done(s: IntroScene) -> void:
	s.queue_free()
	Settings.set_value("accessibility", "reduced_motion", false)
	DirAccess.remove_absolute(TEST_PATH)
	IntroSeed.path = IntroSeed.SAVE_PATH


func test_fog_reach_is_one_number_per_weather_on_every_tier() -> void:
	assert_near(NightKit.fog_density(350.0), log(20.0) / 350.0, 0.00001, "5 % contrast at the visibility distance (Ch 17.3)")
	var low := NightKit.environment("heavy rain", Graphics.cut_profile(Graphics.Tier.LOW, 5))
	var high := NightKit.environment("heavy rain", Graphics.cut_profile(Graphics.Tier.HIGH, 0))
	assert_eq(low.fog_density, high.fog_density, "fairness: the same visibility on every tier (Ch 17.4)")
	assert_true(NightKit.environment("sea fog").fog_density > high.fog_density)


func test_environment_uses_agx_glow_and_no_desktop_only_effects_on_phones() -> void:
	var env := NightKit.environment("heavy rain", Graphics.cut_profile(Graphics.Tier.HIGH, 0))
	assert_eq(env.tonemap_mode, Environment.TONE_MAPPER_AGX, "Ch 9.2")
	assert_true(env.glow_enabled and env.glow_hdr_threshold >= 1.2, "Ch 9.6: only bright things bloom")
	assert_true(env.sky.sky_material is ShaderMaterial, "the monsoon sky shader")
	if not NightKit.forward_plus():
		assert_false(env.volumetric_fog_enabled, "Mobile renderer: halos and light cones instead")
		assert_false(env.ssr_enabled)
	var cut := NightKit.environment("heavy rain", Graphics.cut_profile(Graphics.Tier.HIGH, 2))
	assert_false(cut.volumetric_fog_enabled, "the fallback ladder's first cuts switch them off")


func test_halos_grow_with_humidity() -> void:
	assert_near(NightKit.halo_radius(0.0), 1.5, 0.001)
	assert_near(NightKit.halo_radius(1.0), 4.5, 0.001, "1.5 m × (1 + 2 × haze), Ch 17.5")
	assert_near(NightKit.halo_radius(5.0), 4.5, 0.001)


func test_road_gets_a_streak_for_every_light_that_is_on() -> void:
	var m := NightKit.wet_road()
	var lights: Array = []
	for i in 15:
		lights.append({"pos": Vector3(i, 7, 0), "color": NightKit.SODIUM, "energy": 0.0 if i == 0 else 1.0})
	NightKit.set_road_lights(m, lights)
	assert_eq(int(m.get_shader_parameter("light_count")), NightKit.MAX_ROAD_LIGHTS, "capped for the phone budget")
	var pos: PackedVector4Array = m.get_shader_parameter("light_pos")
	assert_eq(pos[0], Vector4(1, 7, 0, 1), "lights that are off make no streak")
	NightKit.set_road_lights(m, [])
	assert_eq(int(m.get_shader_parameter("light_count")), 0)


func test_street_lamp_turns_fully_off() -> void:
	var root := Node3D.new()
	add_child(root)
	var lamp := NightKit.street_lamp(root, Vector3.ZERO)
	assert_true(lamp.light.visible and lamp.halo.visible and lamp.shaft.visible)
	NightKit.lamp_on(lamp, false)
	assert_false(lamp.light.visible or lamp.halo.visible or lamp.shaft.visible, "light, halo and lit rain all go")
	assert_eq(float(lamp.energy), 0.0)
	assert_eq((lamp.head as StandardMaterial3D).emission_energy_multiplier, 0.0)
	root.queue_free()


func test_blackout_takes_lamps_neon_and_skyline_with_the_blocks() -> void:
	var s := _intro()
	assert_eq(s.lamps_on(), s._lamps.size())
	assert_true(s._lamps.size() >= 6)
	s.goto(IntroScene.Beat.BLACKOUT)
	s.beat_t = 7.9
	s._tick_blackout()
	assert_eq(s.blocks_dark(), IntroSeed.BLOCKS)
	assert_eq(s.lamps_on(), 0, "every street lamp belongs to a block that lost power")
	assert_false(s._neon.visible)
	assert_eq(float(s._skyline.get_shader_parameter("lit_energy")), 0.0)
	s._update_road()
	assert_eq(int(s._road.get_shader_parameter("light_count")), 3, "only the SUV's two headlights and the clock tower remain")
	_done(s)


func test_window_has_rain_on_glass_and_no_rain_falls_indoors() -> void:
	var s := _intro()
	assert_eq(s._glass.shader, NightKit.GLASS)
	var pm := s._rain_fx.process_material as ParticleProcessMaterial
	assert_eq(pm.collision_mode, ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT)
	var inside := false
	for c in s.get_children():
		if c is GPUParticlesCollisionBox3D:
			var box := c as GPUParticlesCollisionBox3D
			if AABB(box.global_position - box.size / 2.0, box.size).has_point(IntroScene.EYE):
				inside = true
	assert_true(inside, "the room is inside a rain blocker (Ch 15.2 indoor occlusion)")
	_done(s)


func test_reduced_motion_cuts_instead_of_swinging_and_softens_lightning() -> void:
	assert_false(bool(Settings.DEFAULTS.accessibility.reduced_motion), "off unless the player turns it on")
	var s := _intro(true)
	assert_true(s.reduced)
	s.strike()
	assert_near(s._flash_v, 0.35, 0.001, "gentle brightening, no bright flash")
	s.goto(IntroScene.Beat.RUN)
	var yaw: float = s.controller.yaw
	s._tick_run(IntroScene.IDLE_GUIDE_S + 0.1)
	s._tick_run(0.5)
	assert_near(s.controller.yaw, yaw, 0.0001, "the camera never turns by itself")
	assert_eq(s.caption, "Follow the footprints.")
	s.goto(IntroScene.Beat.REVEAL)
	s.beat_t = 0.0
	s._tick_reveal()
	var wide := Vector3(0, 60, 70)
	assert_true(s._cam.global_position.distance_to(wide) < 0.01, "a cut to the wide shot")
	_done(s)
	var n := _intro(false)
	n.strike()
	assert_near(n._flash_v, 1.0, 0.001)
	n.goto(IntroScene.Beat.REVEAL)
	n.beat_t = 0.0
	n._tick_reveal()
	assert_true(n._cam.global_position.distance_to(Vector3(0, 60, 70)) > 1.0, "normally the camera swings out")
	_done(n)


func test_voice_lines_are_optional_and_go_through_a_phone_filter() -> void:
	assert_eq(VoiceLines.path_for("no_such_line"), "")
	assert_true(VoiceLines.stream("no_such_line") == null, "without a recording the captions carry the scene")
	var bus := VoiceLines.phone_bus()
	var i := AudioServer.get_bus_index(bus)
	assert_true(i >= 0)
	assert_eq(AudioServer.get_bus_effect_count(i), 3)
	var count := AudioServer.bus_count
	VoiceLines.phone_bus()
	assert_eq(AudioServer.bus_count, count, "made once")
