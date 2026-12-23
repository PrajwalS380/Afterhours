extends "res://tests/test_case.gd"
## K-06 and K-09: 300 plots of all sizes with all twelve passes. It takes the longest, so it has a file of its own.

func test_many_plots_give_a_house_or_a_reason() -> void:
	var out: Array = []
	var code := OS.execute("python3", [ProjectSettings.globalize_path("res://tools/kv/house/test_house.py"), "Houses.test_many_plots"], out, true)
	assert_eq(code, 0, "".join(out).right(900))
