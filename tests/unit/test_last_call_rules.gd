extends "res://tests/test_case.gd"
## LAST CALL rules on the real Harbour map (LC-003/006/008/010).

const PlayerScene := preload("res://game/actors/player.tscn")

var _map: HarbourMap
var _bodies: Array[PlayerBody] = []
var _rules: LastCallRules


func _setup(seed_value := 5) -> void:
	if _map == null:
		_map = HarbourMap.new()
		add_child(_map)
		_map.build(2026)
	for b in _bodies:
		b.free()
	_bodies.clear()
	if _rules:
		_rules.free()
	for team in 2:
		for i in 2:
			var b: PlayerBody = PlayerScene.instantiate()
			b.team = team
			b.display_name = "T%d-%d" % [team, i]
			_map.add_child(b)
			b.global_position = HarbourMap.INSERTIONS[team] + Vector3(i * 2, 0, 0)
			_bodies.append(b)
	_rules = LastCallRules.new()
	add_child(_rules)
	_rules.set_physics_process(false)   # the test drives time itself
	_rules.start(seed_value, _bodies, _map)
	await get_tree().physics_frame


func _advance(seconds: float) -> void:
	var steps := int(seconds * 10.0)
	for i in steps:
		_rules.step(0.1)


func test_cut_order_skips_extraction_sectors_and_is_seeded() -> void:
	await _setup(5)
	var first := _rules.cut_order.duplicate()
	assert_eq(first.size(), LastCallConfig.POWER_CUT_TIMES.size())
	for id in first:
		assert_false(LastCallConfig.NEVER_CUT.has(id), "%s must never go dark" % id)
	await _setup(5)
	assert_eq(_rules.cut_order, first, "same seed → same order (client and server agree)")


func test_warning_then_cut_then_drain() -> void:
	await _setup()
	var said := []
	_rules.announced.connect(func(text: String, kind: String) -> void: said.append(kind))
	_advance(LastCallConfig.POWER_CUT_TIMES[0] - LastCallConfig.POWER_CUT_WARNING + 0.5)
	assert_true(said.has("warning"), "warned 60 s ahead")
	assert_true(_rules.cut_sectors.is_empty())
	_advance(LastCallConfig.POWER_CUT_WARNING)
	var sector: String = _rules.cut_order[0]
	assert_true(_rules.cut_sectors.has(sector))
	for l in _map.sector_lights[sector]:
		assert_false(l.visible, "lights are off in a dark sector")
	var b := _bodies[0]
	b.global_position = HarbourMap.sector_center(sector) + Vector3(0, 0, 5)
	var hp := b.vitals.health
	_advance(10.0)
	assert_near(b.vitals.health, hp - LastCallConfig.BLACKOUT_DRAIN * 10.0, 0.6, "darkness drains health")


func test_extraction_takes_a_seat_after_holding() -> void:
	await _setup()
	var boat: Vector3 = _map.extraction_points["boat"]
	var a := _bodies[0]
	a.global_position = boat
	_advance(100.0)
	assert_false(a.extracted, "closed window: nothing happens")
	_advance(LastCallConfig.EXTRACTIONS[0].open - 100.0 + 0.2)
	assert_true(_rules.open_now["boat_1"])
	_advance(LastCallConfig.EXTRACT_HOLD - 0.5)
	assert_false(a.extracted, "must hold for 5 s")
	_advance(0.8)
	assert_true(a.extracted)
	assert_eq(_rules.seats["boat_1"], 1)


func test_seats_run_out_and_downed_cannot_board() -> void:
	await _setup()
	var boat: Vector3 = _map.extraction_points["boat"]
	for b in _bodies:
		b.global_position = boat + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
	_bodies[3].take_hit(150.0, "torso", null)   # downed (teammate is standing)
	assert_true(_bodies[3].is_downed())
	_advance(LastCallConfig.EXTRACTIONS[0].open + LastCallConfig.EXTRACT_HOLD + 1.0)
	var out := _bodies.filter(func(b: PlayerBody) -> bool: return b.extracted).size()
	assert_eq(out, 2, "the boat has two seats")
	assert_false(_bodies[3].extracted, "downed players can't board")


func test_results_rank_by_cash_carried_out() -> void:
	await _setup()
	_bodies[0].inventory.cash = 500
	_bodies[2].inventory.cash = 4000      # rich, but never leaves
	var ended := [{}]
	_rules.match_ended.connect(func(r: Dictionary) -> void: ended[0] = r)
	_bodies[0].global_position = _map.extraction_points["boat"]
	_advance(LastCallConfig.EXTRACTIONS[0].open + LastCallConfig.EXTRACT_HOLD + 1.0)
	assert_true(_bodies[0].extracted)
	_advance(LastCallConfig.DURATION)
	var r: Dictionary = ended[0]
	assert_false(r.is_empty(), "match ended at 4:00 AM")
	assert_eq(r.teams[0].team, 0, "the team that got Cash out places first")
	assert_eq(r.teams[0].cash, 500)
	assert_eq(r.teams[1].cash, 0, "Cash that never left is worth nothing")
	var stranded: Array = r.teams[1].members.filter(func(m: Dictionary) -> bool: return m.status == "Lost at 4:00 AM")
	assert_eq(stranded.size(), 2)
	assert_true(int(r.teams[0].members[0].xp.total) >= LastCallConfig.XP.extracted)


func test_clock_runs_from_344_to_400() -> void:
	assert_eq(LastCallConfig.clock_text(0.0), "3:44 AM")
	assert_eq(LastCallConfig.clock_text(LastCallConfig.DURATION - 1.0), "3:59 AM")
	assert_eq(LastCallConfig.clock_text(LastCallConfig.DURATION), "4:00 AM")
