extends "res://tests/test_case.gd"
## K-17: fog in metres is a rule. That all settings see the same is measured in pictures: kv_fog_render.tscn -- --check.

const LAMPS := [{"at": Vector3(30, 6, -1.2), "reach": 6.0, "light": Color.WHITE}, {"at": Vector3(46, 6, -1.2), "reach": 12.0, "light": Color.WHITE}]


func _fog(env: Environment = null) -> KvFog:
	var f := KvFog.new()
	f.setup(LAMPS, env)
	return f


func after() -> void:
	var f := _fog()
	f.weather({"fog": KvFog.NIGHT_M, "rain": 0.0})
	f.free()


func test_at_the_given_distance_five_percent_are_left() -> void:
	var f := _fog()
	for m: float in [12.0, 40.0, 200.0, 2000.0]:
		f.weather({"fog": m})
		var eye := Vector3(0, KvFog.FOOT, 0)
		assert_true(absf(KvFog.left(eye, eye + Vector3(m, 0, 0)) - 0.05) < 0.0005, "%d m" % m)
		assert_true(KvFog.left(eye, eye + Vector3(m * 0.5, 0, 0)) > 0.2, "half the way: a lot more")
	f.free()
	after()


func test_thicker_near_the_water_thinner_on_the_roofs() -> void:
	var f := _fog()
	f.weather({"fog": 40.0})
	assert_true(KvFog.at_height(2.4) > 1.2, "at the harbour's edge")
	assert_true(KvFog.at_height(15.0) < 0.31, "on a roof: as in D-1724, 0.005 to 0.018")
	var low := Vector3(0, 4, 0)
	var high := Vector3(30, 16, 0)
	assert_true(absf(KvFog.left(low, high) - KvFog.left(high, low)) < 0.0001, "whoever sees is seen")
	var steps := 1.0                                     # the formula against 1,000 small steps
	for i in 1000:
		steps *= exp(-KvFog.thick * KvFog.at_height(lerpf(4.0, 16.0, (i + 0.5) / 1000.0)) * low.distance_to(high) / 1000.0)
	assert_true(absf(steps - KvFog.left(low, high)) < 0.0005, "added up exactly")
	f.free()
	after()


func test_shader_and_script_have_the_same_numbers() -> void:
	var text := FileAccess.get_file_as_string("res://game/kv/light/kv_fog.gdshaderinc")
	assert_true(text.contains("FOG_FOOT = %.1f;" % KvFog.FOOT) and text.contains("FOG_FALL = %.1f;" % KvFog.FALL), "height of the lane and how fast it thins")


func test_every_surface_hears_of_it_and_the_engine_too() -> void:
	var env := Environment.new()
	var f := _fog(env)
	f.weather({"fog": 30.0})
	for n: String in ["brick", "slab", "window_old"]:
		var m := KvSurfaces.material(n)
		assert_true(absf(float(m.get_shader_parameter("fog_thick")) - KvFog.LEFT / 30.0) < 0.0001, n)
	assert_true(env.fog_enabled and env.fog_light_color == KvFog.colour, "the same colour for all other things")
	var late := KvSurfaces.material("brick", false, true)
	assert_true(absf(float(late.get_shader_parameter("fog_thick")) - KvFog.LEFT / 30.0) < 0.0001, "also what's made later")
	f.free()
	after()


func test_lit_air_only_with_something_in_it() -> void:
	var f := _fog()
	f.weather({"fog": 1500.0, "rain": 0.0})
	assert_false(f.cones.visible, "a clear night has no cones")
	for w: Dictionary in [{"fog": 40.0, "rain": 0.0}, {"fog": 1500.0, "rain": 0.8}]:
		f.weather(w)
		assert_true(f.cones.visible, "fog %d, rain %.1f" % [w.fog, w.rain])
	f.weather({"fog": 1500.0, "rain": 0.0})
	f.smoke = 0.5
	f.weather({})
	assert_true(f.cones.visible, "smoke")
	assert_eq(f.cones.mesh.get_surface_count(), 1, "all lamps in one draw")
	f.free()
	after()


func test_wrong_weather_does_no_harm() -> void:
	var f := _fog()
	f.weather({"fog": 0.0})
	assert_true(absf(KvFog.thick - KvFog.LEFT / 12.0) < 0.0001, "12 m is the thickest there is (contract 3)")
	f.free()
	after()
