extends "res://tests/test_case.gd"
## K-15: where water stands and runs in the first lane, how it grows and goes. The pictures: tests/tools/kv_wet_render.tscn.

const M2 := KvGroundWater.CELL * KvGroundWater.CELL * 4.0      ## of one point in _wet_points

static var _plan: KvLanePlan
static var _water: KvGroundWater


func plan() -> KvLanePlan:
	if _plan == null:
		_plan = KvLanePlan.make()
		_water = KvGroundWater.of(_plan)
	return _plan


func _wet(level := KvRain.Level.MIDDLE) -> KvWet:
	var w := KvWet.new()
	w.setup(plan(), [{"at": Vector3(30, 6, -1.2), "reach": 6.0, "light": Color.WHITE}], level)
	return w


func _after(minutes: float) -> KvWet:
	var w := _wet()
	w.weather({"rain": 1.0})
	for s in roundi(minutes * 60.0):
		w.step(1.0)
	return w


func test_the_drain_carries_what_lane_py_says() -> void:
	# lane.py: 60 mm/h on 120 x 40 m, nine tenths of it, through 35 x 30 cm by Manning
	var foot := KvGroundWater.drain(0.0, 1.0)
	assert_true(absf(foot.litres - 72.0) < 0.1, "72 litres a second at the harbour, not %.1f" % foot.litres)
	assert_true(foot.high < KvGroundWater.DRAIN.y * 0.7, "and room left: %.2f m" % foot.high)
	var last := INF
	for x in range(0, 103, 5):
		var d := KvGroundWater.drain(x, 1.0)
		assert_true(d.high <= last, "less water uphill, %d m" % x)
		last = d.high
	assert_true(KvGroundWater.drain(20.0, 0.3).high < KvGroundWater.drain(20.0, 1.0).high, "less rain, less water")


func test_water_stands_only_where_the_ground_is_low() -> void:
	plan()
	var wrong := 0
	var under := 0
	for k in _water.ground.size():
		if _water.when[k] == INF:
			continue
		under += 1
		if is_nan(_water.ground[k]) or _water.ground[k] >= _water.level[k]:
			wrong += 1
	assert_eq(wrong, 0, "every wet point lies below the edge of its hollow")
	assert_true(under > 5000, "%d points under water after ten minutes" % under)


func test_steps_and_rooms_stay_free_of_puddles() -> void:
	plan()
	var wet := 0
	for b in plan().blocks:
		if not b.name.ends_with("step") or b.name == "court step":
			continue
		var p := (b.lo + b.hi) * 0.5
		if _at(p.x, p.z) >= 0 and _water.when[_at(p.x, p.z)] < INF and absf(_water.ground[_at(p.x, p.z)] - b.hi.y) < 0.02:
			wet += 1
	assert_eq(wet, 0, "steps with a puddle on them")
	for h: Dictionary in plan().data.plots:
		var z: float = (-1.0 if h.side == "N" else 1.0) * (KvLanePlan.HALF + h.depth * 0.5)
		assert_true(is_nan(_water.ground[_at((h.x0 + h.x1) * 0.5, z)]) or _water.when[_at((h.x0 + h.x1) * 0.5, z)] == INF, "%s is dry inside" % h.id)


func _at(x: float, z: float) -> int:
	return _water._j(z) * _water.size.x + _water._i(x)


func test_the_picture_in_the_game_is_the_calculation() -> void:
	plan()
	var is_ := (load(KvWet.PICTURE) as Texture2D).get_image()
	var want := _water.picture()
	assert_eq(is_.get_size(), want.get_size(), "size")
	assert_eq(_water.from, KvWet.FROM, "corner")
	assert_true(is_.get_data() == want.get_data(), "run tests/tools/kv_water_make.tscn again")


func test_puddles_grow_and_then_dry_from_the_edges() -> void:
	var at := {}
	for m: float in [0.0, 3.0, 10.0]:
		var w := _after(m)
		at[m] = _wet_points(w)
		w.free()
	assert_eq(at[0.0].size(), 0, "nothing at the start")
	assert_true(at[3.0].size() * M2 > 50.0 and at[10.0].size() * M2 > 150.0, "%.0f m² after three minutes, %.0f after ten" % [at[3.0].size() * M2, at[10.0].size() * M2])
	var w := _after(10.0)
	w.weather({"rain": 0.0})
	for s in 1200:
		w.step(1.0)
	var later := _wet_points(w)
	assert_true(later.size() < at[10.0].size() and later.size() > 0, "smaller after twenty dry minutes, not gone")
	var new := 0
	for k: int in later:
		new += 0 if at[10.0].has(k) else 1
	assert_eq(new, 0, "drying makes no new puddle")
	for s in 1200:
		w.step(1.0)
	assert_eq(_wet_points(w).size(), 0, "gone after forty")
	assert_true(w.running == 0.0, "and the drain is empty")
	w.free()


func _wet_points(w: KvWet) -> Dictionary:
	var out := {}
	for j in range(0, _water.size.y, 2):
		for i in range(0, _water.size.x, 2):
			var p := _water.from + (Vector2(i, j) + Vector2(0.5, 0.5)) * KvGroundWater.CELL
			if absf(p.y - (KvLanePlan.HALF - 0.17)) > 0.2 and w.deep(Vector3(p.x, 0, p.y)) > 0.0:
				out[j * _water.size.x + i] = true
	return out


func test_the_quiet_minute_stops_the_water() -> void:
	var w := _after(3.0)
	w.weather({"quiet_minute": true})
	for s in 5:
		w.step(0.1)
	var was := [w.clock, w.filled, w.running]
	for s in 30:
		w.step(0.1)
	assert_eq([w.clock, w.filled, w.running], was, "clock, puddles and drain stand still")
	w.weather({"quiet_minute": false})
	for s in 5:
		w.step(0.1)
	assert_true(w.clock > was[0], "and go on")
	w.free()


func test_feet_know_how_deep_it_is() -> void:
	var w := _after(10.0)
	assert_true(w.deep(Vector3(5.0, 0, KvLanePlan.HALF - 0.15)) > 0.08, "in the drain")
	assert_eq(w.deep(Vector3(500, 0, 0)), 0.0, "outside")
	var most := 0.0
	for k: int in _wet_points(w):
		most = maxf(most, w.deep(Vector3(_water.from.x + (k % _water.size.x + 0.5) * KvGroundWater.CELL, 0, _water.from.y + (k / _water.size.x + 0.5) * KvGroundWater.CELL)))
	assert_true(most > 0.01 and most <= 0.05, "a puddle wets shoes, no more: %.3f m" % most)
	w.free()


func test_a_dressed_lane_gets_water_on_its_ground_only() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	var lane := KvLane.new()
	lane.solid = false
	lane.dressed = true
	(Engine.get_main_loop() as SceneTree).root.add_child(lane)
	var w := _wet(KvRain.Level.LOW)
	w.over(lane)
	var ground := 0
	for i: MeshInstance3D in lane.find_children("*", "MeshInstance3D", true, false):
		for n in i.mesh.get_surface_count():
			var m := i.mesh.surface_get_material(n) as ShaderMaterial
			var water: bool = m != null and m.shader.resource_path.contains("kv_surface_water")
			assert_eq(water, i.get_meta("group", "") == "ground", String(i.get_parent().name))
			ground += 1 if water else 0
	assert_true(ground > 0 and ground <= 40, "%d parts of ground" % ground)
	assert_eq(w.get_child_count(), 1, "the water itself is one draw: the drain (two allowed, chapter 46)")
	assert_eq(w._all[0].get_shader_parameter("walls"), false, "weak phones have no walls in the mirror")
	lane.free()
	w.free()
