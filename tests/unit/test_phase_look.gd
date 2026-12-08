extends "res://tests/test_case.gd"
## The city light follows the night clock (DR-049 AC3, D-1082).


func test_dusk_night_and_dawn_looks() -> void:
	assert_near(float(PhaseLook.look(0).dawn), 0.30, 0.001, "8 PM: afterglow")
	assert_near(float(PhaseLook.look(120).dawn), 0.0, 0.001, "10 PM: full night")
	assert_true(float(PhaseLook.look(330).glow) > float(PhaseLook.look(120).glow), "Peak hours glow warmer")
	assert_near(float(PhaseLook.look(480).dawn), 0.85, 0.001, "4 AM: blue dawn")
	assert_true(float(PhaseLook.look(480).ambient) > float(PhaseLook.look(240).ambient))


func test_no_jumps_anywhere_in_the_night() -> void:
	# AC3: smooth transitions. In a 2-hour night one city minute is 15 real seconds; no value may move more than a
	# small step per city minute, so every change takes well over 30 s.
	var prev := PhaseLook.look(0)
	var m := 0.25
	while m <= 480.0:
		var cur := PhaseLook.look(m)
		for k in cur:
			var d: float = (cur[k] as Color).r - (prev[k] as Color).r if cur[k] is Color else float(cur[k]) - float(prev[k])
			assert_true(absf(d) < 0.02, "jump in %s at minute %.2f: %.3f" % [k, m, d])
		prev = cur
		m += 0.25


func test_lamps_come_on_district_by_district() -> void:
	var on_at_10 := 0
	var cells := 0
	for x in range(-200, 200, 40):
		for z in range(-200, 200, 40):
			cells += 1
			assert_eq(PhaseLook.lamp_level(0, x, z), 0.0, "off at 8 PM sharp")
			assert_eq(PhaseLook.lamp_level(25, x, z), 1.0, "all on by 8:25 PM")
			assert_eq(PhaseLook.lamp_level(300, x, z), 1.0)
			assert_eq(PhaseLook.lamp_level(480, x, z), 0.0, "off at dawn")
			if PhaseLook.lamp_level(10, x, z) > 0.5:
				on_at_10 += 1
			assert_eq(PhaseLook.lamp_level(10, x, z), PhaseLook.lamp_level(10, x + 5, z + 5), "a district switches together")
	assert_true(on_at_10 > 0 and on_at_10 < cells, "at 8:10 PM some districts are lit and some aren't (%d/%d)" % [on_at_10, cells])


func test_apply_changes_environment_road_and_lamps() -> void:
	var root := Node3D.new()
	add_child(root)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_energy = 2.0
	we.environment.tonemap_exposure = 1.0
	root.add_child(we)
	var lamp := NightKit.street_lamp(root, Vector3(3, 0, 3))
	var road := NightKit.wet_road(0.5)
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	mi.material_override = road
	root.add_child(mi)
	var pl := PhaseLook.install(root)
	assert_eq(pl.road_materials.size(), 1, "finds the wet road")
	pl.apply(0.0)
	assert_near(we.environment.ambient_light_energy, 2.0 * 1.15, 0.001, "relative to the scene's own light")
	assert_false((lamp.light as OmniLight3D).visible, "lamp still off at 8 PM")
	pl.apply(200.0)
	assert_near(we.environment.ambient_light_energy, 2.0 * float(PhaseLook.look(200).ambient), 0.001)
	assert_true((lamp.light as OmniLight3D).visible)
	assert_near((lamp.light as OmniLight3D).light_energy, 2.2, 0.001, "full brightness at night")
	var g: Color = road.get_shader_parameter("sky_glow")
	pl.apply(480.0)
	assert_true((road.get_shader_parameter("sky_glow") as Color).b > g.b, "the wet road reflects the blue dawn")
	root.queue_free()


func test_nothing_changes_before_the_server_answers() -> void:
	var root := Node3D.new()
	add_child(root)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_energy = 1.7
	root.add_child(we)
	var pl := PhaseLook.install(root)
	pl.clock = NightClock.new()   # never synced
	pl._process(1.0)
	assert_near(we.environment.ambient_light_energy, 1.7, 0.0001)
	root.queue_free()
