extends "res://tests/test_case.gd"
## SYS-C4 part 2 (D-1168): the weather's gameplay effects in matches.


func test_effects_table_matches_the_server() -> void:
	var ts := FileAccess.get_file_as_string("res://server/src/world/weather.ts")
	var re := RegEx.create_from_string("^\\s+(\\w+): \\{ visibility_m: ([\\d.]+), grip: ([\\d.]+), wind_ms: ([\\d.]+), cold_per_min: ([\\d.]+), rope_sway: ([\\d.]+) \\},")
	var seen := 0
	for line in ts.split("\n"):
		var m := re.search(line)
		if m == null:
			continue
		var t := m.get_string(1)
		assert_true(WeatherRules.EFFECTS.has(t), t)
		var e: Dictionary = WeatherRules.EFFECTS[t]
		assert_eq(float(e.visibility_m), float(m.get_string(2)), t)
		assert_eq(float(e.grip), float(m.get_string(3)), t)
		assert_eq(float(e.wind_ms), float(m.get_string(4)), t)
		assert_eq(float(e.cold_per_min), float(m.get_string(5)), t)
		assert_eq(float(e.rope_sway), float(m.get_string(6)), t)
		seen += 1
	assert_eq(seen, WeatherRules.EFFECTS.size(), "every type on both sides")


func test_road_grip_by_weather() -> void:
	assert_true(is_equal_approx(WeatherRules.road_grip("heavy_rain"), Vehicle.WET), "heavy rain keeps the tuned wet grip")
	assert_eq(WeatherRules.road_grip("clear"), 1.0)
	assert_true(WeatherRules.road_grip("snow") < Vehicle.WET)
	assert_true(WeatherRules.road_grip("whiteout") < WeatherRules.road_grip("snow"))
	WeatherRules.apply("snow")
	assert_eq(WeatherRules.current, "snow")
	assert_true(is_equal_approx(Vehicle.road_grip, WeatherRules.road_grip("snow")))
	WeatherRules.apply("lava")
	assert_eq(WeatherRules.current, WeatherRules.DEFAULT, "unknown types fall back")
	WeatherRules.reset()
	assert_true(is_equal_approx(Vehicle.road_grip, Vehicle.WET))


func test_bot_sight_ignores_graphics() -> void:
	assert_eq(WeatherRules.bot_sight(50.0, "heavy_rain"), 50.0, "the default match is unchanged")
	assert_eq(WeatherRules.bot_sight(50.0, "fog"), 40.0)
	assert_eq(WeatherRules.bot_sight(50.0, "whiteout"), 7.5)
	var tier: int = Graphics.tier
	var seen := []
	for t in [0, 2]:
		Graphics.tier = t
		seen.append(WeatherRules.bot_sight(50.0, "fog"))
	Graphics.tier = tier
	assert_eq(seen[0], seen[1], "the same on every phone (AC2)")


func test_a_car_stops_sooner_on_a_dry_road() -> void:
	var ground := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400, 1, 400)
	cs.shape = box
	ground.position = Vector3(0, -0.5, 0)
	ground.add_child(cs)
	add_child(ground)
	var brake := InputCommand.new()
	brake.move = Vector2(0, -1)
	var ticks := {}
	for w in ["clear", "snow"]:
		WeatherRules.apply(w)
		var v := Vehicle.create(load("res://game/data/vehicles/saranga.tres"), false)
		v.position = Vector3(0, 0.05, 0)
		add_child(v)
		v.set_physics_process(false)
		v.speed = 15.0
		var n := 0
		while v.speed > 0.3 and n < 600:
			v.drive(brake, 1.0 / 30.0)
			n += 1
		ticks[w] = n
		v.free()
	ground.free()
	WeatherRules.reset()
	assert_true(ticks.clear < ticks.snow, "dry road %d ticks < snow %d ticks" % [ticks.clear, ticks.snow])
