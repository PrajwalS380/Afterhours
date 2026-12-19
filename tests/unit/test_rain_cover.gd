extends "res://tests/test_case.gd"
## No rain and dry floors under roofs (D-1237).


func test_roofs_cover_what_is_under_them_and_nothing_else() -> void:
	RainCover.build([{"c": Vector3(10, 0, 20), "w": 8.0, "d": 6.0, "top": 6.0},
		{"c": Vector3(-30, 0, 0), "w": 4.0, "d": 4.0, "top": 3.0}])
	assert_near(RainCover.top_at(Vector3(10, 0, 20)), 6.0, 0.3, "the roof's height is stored")
	assert_true(RainCover.covered(Vector3(11, 0.1, 21)), "the ground floor is under cover")
	assert_true(RainCover.covered(Vector3(11, 3.0, 21)), "so is the floor above")
	assert_false(RainCover.covered(Vector3(11, 6.0, 21)), "the roof itself gets rained on")
	assert_false(RainCover.covered(Vector3(15, 0.1, 20)), "1 m outside the wall is open sky")
	assert_false(RainCover.covered(Vector3(0, 0.1, 0)), "between buildings is open sky")
	assert_true(RainCover.covered(Vector3(-30, 1.0, 1.5)), "the second building too")
	assert_false(RainCover.covered(Vector3(500, 0.0, 500)), "off the map is open sky")
	RainCover.clear()
	assert_false(RainCover.covered(Vector3(11, 0.1, 21)), "cleared: nothing covered (other scenes)")


func test_the_shaders_use_the_cover() -> void:
	for path in ["res://game/art/shaders/wet_road.gdshader", "res://game/art/shaders/rain_streak.gdshader"]:
		var code := (load(path) as Shader).code
		assert_true(code.contains("rain_cover.gdshaderinc") and code.contains("rain_covered("), "%s checks the cover" % path)
	assert_true(ProjectSettings.has_setting("shader_globals/rain_cover"), "the cover map is a shared shader value")
