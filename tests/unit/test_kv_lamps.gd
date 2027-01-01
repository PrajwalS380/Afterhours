extends "res://tests/test_case.gd"
## K-16: every lamp has a wire and a reason (chapters 47 and 49, contract 4).

var _lane: KvLane


func _open() -> void:
	await (Engine.get_main_loop() as SceneTree).process_frame
	KvHouse.level = "middle"
	_lane = KvLane.new()
	_lane.dressed = true
	(Engine.get_main_loop() as SceneTree).root.add_child(_lane)
	_lane.lights.set_process(false)


func _close() -> void:
	KvHouse.level = "middle"
	_lane.free()


func _run(eye: Vector3, seconds := 2.0) -> void:
	for i in int(seconds * 30.0):
		_lane.lights.step(1.0 / 30.0, eye)


func _eye(x: float) -> Vector3:
	return Vector3(x, _lane.plan.street(x) + 1.6, 0.0)


## Which lamps burn: id → true.
func _burning() -> Dictionary:
	var out := {}
	for l in _lane.lights.lamps + _lane.lights._house:
		if l.level > 0.01:
			out[l.id] = true
	return out


func _shown() -> Array:
	return (_lane.lights.lamps + _lane.lights._house).filter(func(l: Dictionary) -> bool: return l.has("node") and l.node.visible)


func test_every_line_of_the_table_has_a_lamp_a_reason_and_its_wire() -> void:
	await _open()
	var all := _lane.lights.lamps
	assert_eq(all.size(), _lane.plan.data.lamps.size() + KvLamps.MORE.size())
	for l in all:
		assert_true(l.reason != "", l.id + " has no reason")
		if l.n > _lane.plan.data.lamps.size():                 # Farid's fire is in no table and on no wire (K-20)
			assert_eq(l.meter, "")
			continue
		var row: Dictionary = _lane.plan.data.lamps[l.n - 1]
		assert_true(absf(l.at.x - row.x) < 3.6 or l.kind == "headlight", "%s hangs at %.1f, the table says %.1f" % [l.id, l.at.x, row.x])
		if l.n in KvLamps.TWINS or not l.real_one or l.kind in ["headlight"]:
			continue
		if l.meter != "":
			assert_true(_lane.lights.look.routes.has(l.n), l.id + " has no wire")
			var line: Array = _lane.lights.look.routes[l.n]
			var ends: float = minf(line[0].distance_to(_lane.lights.look.meter_at(l.meter)), line[-1].distance_to(_lane.lights.look.meter_at(l.meter)))
			assert_true(ends < 0.35, "%s: its wire ends %.2f m from %s" % [l.id, ends, l.meter])
	_close()


func test_cut_rukminis_meter_and_exactly_her_lamps_go_out() -> void:
	await _open()
	_run(_eye(28.0))
	_lane._light_house("N4")
	_run(_eye(28.0))
	var before := _burning()
	var hers := {}
	for l: Dictionary in _lane.plan.told.N4.lamps:
		hers[l.id] = true
	hers["lane/lamp/7"] = true
	_lane.lights.dim("house/N4", 0.0)
	_run(_eye(28.0), 0.1)                                     # the wire is dead after 80 ms
	var after := _burning()
	var gone := before.keys().filter(func(id: String) -> bool: return not after.has(id))
	assert_true(gone.size() >= 2, "only %s went out" % [gone])
	for id: String in gone:
		assert_true(hers.has(id), id + " isn't hers")
	for id: String in hers:
		assert_true(not after.has(id), id + " still burns")
	for o: Dictionary in _lane.lights._house:
		assert_true(not o.node.visible, o.id + " still gives light")
	for id: String in _lane.houses:
		assert_near(_lane.lights.power("house/" + id), 0.0 if id == "N4" else 1.0, 0.001)
	_lane.lights.dim("house/N4", 1.0)
	_run(_eye(28.0), 2.0)
	assert_eq(_burning().size(), before.size())
	_close()


func test_the_mark_of_each_meter_names_exactly_what_hangs_on_it() -> void:
	await _open()
	var seen := 0
	for m: Dictionary in _lane.plan.marks:
		if m.mark.kind != "power":
			continue
		seen += 1
		var on := {}
		for l in _lane.lights.lamps:
			if l.meter == m.mark.meter:
				on[l.id] = true
		if m.mark.meter.begins_with("house/"):
			for l: Dictionary in _lane.plan.told.get(m.mark.meter.trim_prefix("house/"), {"lamps": []}).lamps:
				on[l.id] = true
		for id: String in on:
			assert_true(id in m.mark.lamps, "%s says nothing of %s" % [m.mark.meter, id])
		for id: String in m.mark.lamps:
			assert_true(on.has(id), "%s claims %s" % [m.mark.meter, id])
	assert_true(seen >= 14, "%d meters" % seen)
	_close()


func test_each_of_the_three_lines_goes_out_alone() -> void:
	await _open()
	_run(_eye(46.0), 0.2)
	for line: String in ["line/city", "line/tram", "line/harbour"]:
		var before := _burning()
		_lane.lights.dim(line, 0.0)
		_run(_eye(46.0), 0.1)
		var after := _burning()
		var out := 0
		for l in _lane.lights.lamps:
			if l.meter == line:
				assert_true(not after.has(l.id), l.id + " still burns")
				out += 1
			else:
				assert_eq(after.has(l.id), before.has(l.id), "%s changed with %s" % [l.id, line])
		assert_true(out > 0, line + " feeds nothing")
		_lane.lights.dim(line, 1.0)
		_run(_eye(46.0), 0.1)
	_close()


func test_at_most_8_lamps_reach_8_metres() -> void:
	await _open()
	var all := KvLamps.crowd(_lane.plan)
	for x: int in all:
		assert_true(all[x] <= 8, "%d lamps between %d and %d m" % [all[x], x, x + 8])
	_close()


func test_never_more_real_lamps_than_the_phone_may_have() -> void:
	await _open()
	for level: String in KvLamps.SHARES:
		KvHouse.level = level
		var worst := 0
		for x in range(0, 120, 3):                            # a run up the lane, with houses that light up
			_lane.look_from(_eye(x))
			for i in 12:
				_lane.lights.step(1.0 / 30.0, _eye(x))
				worst = maxi(worst, _shown().size())
		assert_true(worst <= KvLamps.SHARES[level], "%s: %d real lamps" % [level, worst])
		assert_true(worst >= 3, "%s: only %d" % [level, worst])
	_close()


func test_a_face_gets_light_everywhere_but_where_it_shall_be_dark() -> void:
	await _open()
	for x in range(0, 120):
		var at := Vector3(x, _lane.plan.street(x) + 1.55, 0.0)
		var much := KvLamps.on_face(_lane.lights.lamps, at)
		if x > KvLamps.DARK.x + 1.0 and x < KvLamps.DARK.y - 1.0:
			assert_true(much < 0.06, "%d m is not dark: %.2f" % [x, much])
		elif x < KvLamps.DARK.x - 2.0 or x > KvLamps.DARK.y + 3.0:
			assert_true(much > 0.15, "%d m is too dark: %.2f" % [x, much])
	_close()


func test_what_others_write_into_a_lamp_reaches_its_glass_the_rain_and_the_fog() -> void:
	await _open()
	_run(_eye(46.0))
	var l: Dictionary = _lane.lights._by["lane/lamp/10"]
	var full: float = l.node.light_energy
	var bright: float = l.light.get_luminance()
	for i in 5:
		l.node.light_energy = full * 0.3
		_lane.lights.step(1.0 / 30.0, _eye(46.0))
	assert_near(l.shown, 0.3, 0.02)
	assert_true(l.light.get_luminance() < bright * 0.8, "the rain below it stays bright")
	l.node.light_energy = 0.0
	_lane.lights.step(1.0 / 30.0, _eye(46.0))
	assert_near(l.shown, 0.0, 0.001)
	l.node.light_energy = full
	_run(_eye(46.0), 0.2)
	assert_near(l.shown, 1.0, 0.02)
	_close()


func test_lamps_behave_like_what_they_are() -> void:
	await _open()
	_run(_eye(30.0), 0.2)
	_lane.lights.dim("lane/lamp/7", 0.0)
	_run(_eye(30.0), 0.3)
	_lane.lights.dim("lane/lamp/7", 1.0)
	var dark := 0
	var was := true
	for i in 45:                                              # a tube flashes three times before it stays
		_lane.lights.step(1.0 / 30.0, _eye(30.0))
		var on: bool = _lane.lights._by["lane/lamp/7"].shown > 0.3
		dark += 1 if was and not on else 0
		was = on
	assert_eq(dark, 3)
	assert_true(was, "the tube stays dark")
	_lane.lights.dim("lane/lamp/10", 0.0)
	_run(_eye(46.0), 0.2)
	_lane.lights.dim("lane/lamp/10", 1.0)
	_run(_eye(46.0), 10.0)
	assert_true(_lane.lights._by["lane/lamp/10"].shown < 0.2, "the street lamp is hot too soon")
	_run(_eye(46.0), 235.0)
	assert_near(_lane.lights._by["lane/lamp/10"].shown, 1.0, 0.02)
	_close()


func test_a_flicker_ends_and_everything_can_go_out() -> void:
	await _open()
	_lane.lights.flicker("lane/lamp/10", "restless", 2.0)
	var least := 1.0
	for i in 60:
		_lane.lights.step(1.0 / 30.0, _eye(46.0))
		least = minf(least, _lane.lights._by["lane/lamp/10"].shown)
	assert_true(least < 0.3, "it hardly flickers: %.2f" % least)
	_run(_eye(46.0), 0.3)
	assert_near(_lane.lights._by["lane/lamp/10"].shown, 1.0, 0.02)
	_lane.lights.all_off("kalapur")
	_run(_eye(46.0), 0.3)
	for l in _lane.lights.lamps:
		assert_true(l.level < 0.01 or l.meter == "", l.id + " still burns")
	assert_true(_lane.lights._by["lane/lamp/4"].level > 0.9, "the oil lamp needs no wire")
	_close()


func test_few_draws_for_the_lamps_and_for_what_they_paint() -> void:
	await _open()
	var look := _lane.lights.look
	assert_between(look.things.get_child_count(), 2, 10)      # a piece for each zone: what lies behind a house isn't drawn (K-64)
	assert_between(look.pools.get_child_count(), 2, 10)
	var n := KvZones.triangles(look.things)
	assert_true(n < 12000, "%d triangles of lamps" % n)
	assert_true(KvZones.triangles(look.pools) < 1500)
	print("  lamps: %d triangles, pools: %d" % [n, KvZones.triangles(look.pools)])
	_close()
