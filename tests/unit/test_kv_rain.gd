extends "res://tests/test_case.gd"
## K-14: where it's dry, where drops end, and the rain's own clock. What the shaders draw is checked by
## tests/tools/kv_rain_render.tscn -- --dry, which looks below every roof with a camera.

static var _plan: KvLanePlan
static var _sky: KvSky


func plan() -> KvLanePlan:
	if _plan == null:
		_plan = KvLanePlan.make()
		_sky = KvSky.of(_plan)
	return _plan


func _rain(level := KvRain.Level.LOW) -> KvRain:
	var r := KvRain.new()
	r.level = level
	r.setup(plan())
	(Engine.get_main_loop() as SceneTree).root.add_child(r)
	r.set_process(false)
	r.weather({"rain": 0.8, "wind": 3.0, "wind_dir": 90.0, "fog": 100.0, "quiet_minute": false})
	r._process(0.1)
	return r


func test_it_is_dry_below_everything_and_nowhere_else() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	plan()
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	var below := 0
	var open := 0
	for i in 6000:
		var p := Vector3(dice.randf_range(0, 119), 0, dice.randf_range(-17, 17))
		p.y = dice.randf_range(2.0, 17.0)
		var over := false
		for b: KvLanePlan.Block in _sky.stack(p.x, p.z):
			over = over or b.bottom(p.x, p.z) > p.y
		if over:
			below += 1
			assert_true(_sky.dry(p), "it rains below something at %s" % p)
			continue
		var near := false                                # nothing higher within 35 cm: here it must rain
		for d: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			for k in 9:                                 # every 4 cm, so thin walls and rails are found too
				var q := Vector2(p.x, p.z) + d * 0.04 * k
				for b: KvLanePlan.Block in _sky.stack(q.x, q.y):
					near = near or b.top(q.x, q.y) > p.y - 0.05
		if not near:
			open += 1
			assert_false(_sky.dry(p), "it should rain at %s" % p)
	assert_true(below > 300 and open > 1000, "%d points below, %d open" % [below, open])


func test_rooms_are_dry_and_the_lane_is_not() -> void:
	assert_true(_sky.dry(Vector3(18.9, 14.0, -3.3)), "your room, 3-A")
	assert_true(_sky.dry(Vector3(23.6, 14.0, -3.3)), "3-B")
	assert_true(_sky.dry(Vector3(30.0, 5.2, -4.0)), "Rukmini's shop")
	for x: float in [2.0, 25.0, 45.0, 85.0, 110.0]:
		assert_false(_sky.dry(Vector3(x, plan().street(x) + 1.7, 0.1)), "lane at %.0f m" % x)
		assert_near(_sky.lands(x, 0.1), plan().street(floorf(x / 0.25) * 0.25 + 0.125), 0.03, "a drop ends on the street at %.0f m" % x)
	assert_true(_sky.dry(Vector3(62, plan().street(62) + 1.7, 1.2)), "below the awning")


func test_the_shader_asks_the_same_question() -> void:
	var code := FileAccess.get_file_as_string("res://game/kv/water/kv_rain.gdshaderinc")
	assert_true("const float CELL = %s;" % KvSky.CELL in code, "the size of a cell is the same in both")
	for f in ["falling", "ground", "drips", "runs", "glass"]:
		assert_true("kv_rain.gdshaderinc" in FileAccess.get_file_as_string("res://game/kv/water/kv_rain_%s.gdshader" % f), f)


func test_at_most_three_draws_on_low() -> void:
	var low := _rain()
	assert_true(low.draws() <= 3, "%d draws on Low" % low.draws())
	assert_false(low._meshes.has("glass"), "no drops on the camera on weak phones")
	low.weather({"rain": 0.0})
	low._process(0.1)
	assert_eq(low.draws(), 1, "after the rain only the drips")
	low._process(KvRain.DRIP_S * 0.5)
	assert_near(low.dripping, 0.5, 0.01, "half dry after two minutes")
	low._process(KvRain.DRIP_S * 0.6)
	assert_eq(low.draws(), 0, "nothing costs anything when all is dry")
	low.free()
	var high := _rain(KvRain.Level.HIGH)
	assert_true(high.draws() <= 5, "%d draws on High" % high.draws())
	high.free()


func test_at_317_the_rain_stands_still_and_then_falls_together() -> void:
	var r := _rain()
	r.weather({"quiet_minute": true})
	for i in 10:
		r._process(0.05)
	assert_eq(r.speed, 0.0)
	var was := r.clock
	var at := r._moved
	r._process(30.0)
	assert_eq(r.clock, was, "the rain's clock stands")
	assert_eq(r._moved, at, "every drop hangs where it was")
	r.weather({"quiet_minute": false})
	for i in 6:
		r._process(1.0 / 30.0)
	assert_near(at.y - r._moved.y, 0.5 * 9.8 * 0.2 * 0.2, 0.05, "they let go from rest, as things do (K-22)")
	for i in 30:
		r._process(1.0 / 30.0)
	assert_eq(r.speed, 1.0)
	assert_true(r._moved.y < at.y - 5.0, "all fall again")
	r.free()


func test_drips_hang_on_real_edges() -> void:
	var r := _rain()
	assert_true(r.edges.size() > 150, "%d edges" % r.edges.size())
	for i in r.edges.size():
		var e := r.edges[i]
		assert_true(r.deep[i] >= 0.8 and r.deep[i] < 20.0, "%.1f m to fall at %s" % [r.deep[i], e])
		assert_near(e.y - r.deep[i], _sky_floor(e), 0.02, "a drip ends on what lies below it")
	var curtains := r.runs.filter(func(q: Dictionary) -> bool: return q.curtain).size()
	for q in r.runs:
		if q.curtain:
			continue
		for k in 5:                                      # a wall stands behind running water all the way down
			var p: Vector3 = (q.a + q.b) * 0.5 + Vector3.DOWN * (q.down * (0.1 + 0.2 * k))
			var held := false
			for d: Vector2 in [Vector2(0.03, 0), Vector2(-0.03, 0), Vector2(0, 0.03), Vector2(0, -0.03)]:
				for b: KvLanePlan.Block in _sky.stack(p.x + d.x, p.z + d.y):
					held = held or (b.bottom(p.x + d.x, p.z + d.y) <= p.y + 0.03 and b.top(p.x + d.x, p.z + d.y) >= p.y - 0.03)
			assert_true(held, "water runs through the air at %s" % p)
	assert_true(r.runs.size() > 60, "%d strips of water" % r.runs.size())
	assert_true(curtains >= 2 and curtains <= 14, "%d broken gutters" % curtains)
	r.free()


func _sky_floor(e: Vector3) -> float:
	var y := KvSky.OPEN
	for b: KvLanePlan.Block in _sky.stack(e.x, e.z):
		y = maxf(y, b.top(e.x, e.z))
	return y


func test_fewer_drops_on_a_hot_phone_but_the_same_fog() -> void:
	var r := _rain()
	r.share = 0.4
	r._process(0.1)
	for m in r._all:
		assert_eq(m.get_shader_parameter("share"), 0.4)
		assert_eq(m.get_shader_parameter("fog_m"), 100.0)
	r.free()
