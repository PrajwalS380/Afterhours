extends "res://tests/test_case.gd"
## Weathered building walls (D-1262): no visible repeat, damp, streaks, patches and cracks.


func test_building_walls_weather_but_the_ground_does_not() -> void:
	var d := DocksDressing.new()
	var wall := d.surface("concrete_wall_008", 0.3, {"weathering": 1.0})
	assert_true(wall != null, "the wall surface is there")
	if wall == null:
		return
	assert_eq(float(wall.get_shader_parameter("weathering")), 1.0, "walls weather")
	var ground := d.surface("cracked_concrete", 0.3, {"puddles": 0.4})
	assert_eq(float(ground.get_shader_parameter("weathering")), 0.0, "the ground and containers don't")
	var code := (wall.shader as Shader).code
	for part in ["damp", "salt", "streak", "patch", "crack", "lean2"]:   # lean2 = two turned samples, so nothing repeats
		assert_true(code.contains(part), "the wall shader has its %s" % part)
