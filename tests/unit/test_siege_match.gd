extends "res://tests/test_case.gd"
## The siege's bot match (DR-021 part 3, D-1107): sides and teams, what attacking and defending bots want in each
## phase, the crews' truce until the tower, and the way round the corner to a far wall.


func _make() -> SiegeMatch:
	var m := SiegeMatch.new()
	m.with_environment = false
	add_child(m)
	m.setup(5, 2, [2, 2], {"defend": {"gate_plate": 1}, "attack": [{"breach_charge": 2}, {}]})
	m.rules.set_physics_process(false)
	return m


func test_sides_teams_and_truce() -> void:
	var m := _make()
	assert_eq(m.bodies.size(), 6)
	assert_eq(m.teams(), [1, 1, 10, 10, 11, 11])
	assert_eq(m.brains.size(), 6, "all bots")
	var a: PlayerBody = m.crews[0][0]
	assert_eq((m.brain_of[a] as BotBrain).truce, [11], "crews leave each other alone while the walls stand")
	assert_eq((m.brain_of[m.defenders[0]] as BotBrain).truce, [], "defenders fight everyone")
	m.rules._enter_stage(1)
	assert_eq((m.brain_of[a] as BotBrain).truce, [11], "and in the courtyard")
	m.rules._enter_stage(2)
	assert_eq((m.brain_of[a] as BotBrain).truce, [], "the tower is every crew for itself")
	m.free()


func test_attackers_blow_the_weakest_wall_then_go_in() -> void:
	var m := _make()
	assert_eq(m.standing_walls()[0], "east_gate", "the unplated gate is the weakest")
	var a: PlayerBody = m.crews[0][0]
	a.global_position = Vector3(45, 0, 2)
	var o := m.bot_objective(a)
	assert_true(o.get("interact", false), "a crew with charges plants at the gate")
	assert_near((o.pos as Vector3).x, FortLayout.HALF + 1.0, 0.01)
	var c: PlayerBody = m.crews[1][0]
	c.global_position = Vector3(45, 0, 4)
	assert_false(m.bot_objective(c).get("interact", false), "no charges: cover from further out")
	a.global_position = Vector3(0, 0, -50)
	assert_eq(m.bot_objective(a).pos, Vector3(40, 0, -40), "by the north wall: round the corner first")
	m.rules.live_charges.append({"pos": FortLayout.GATES.east_gate, "fuse": 3.0, "by": a, "team": a.team})
	a.global_position = Vector3(45, 0, 2)
	assert_true((m.bot_objective(a).pos as Vector3).x > FortLayout.HALF + 8.0, "a burning fuse: stand clear")
	m.rules.live_charges.clear()
	m.rules.damage_prop("east_gate", INF)
	m.rules.step(0.1)
	assert_eq(m.rules.stage_id(), "courtyard")
	assert_eq(m.openings(), ["east_gate"])
	o = m.bot_objective(a)
	assert_true(o.get("push", false), "the assault fights on the move")
	assert_near((o.pos as Vector3).x, FortLayout.HALF + 2.0, 0.01, "to the gap first")
	a.global_position = Vector3(FortLayout.HALF + 2.0, 0, 0)
	assert_true((m.bot_objective(a).pos as Vector3).x < FortLayout.HALF - 3.0, "then through it")
	a.global_position = Vector3(0, 0, 0)
	assert_true(FortLayout.in_courtyard(m.bot_objective(a).pos), "inside: take the courtyard")
	m.rules._enter_stage(2)
	assert_near((m.bot_objective(a).pos as Vector3).y, FortLayout.TOWER_TOP_Y, 0.01, "then the tower's top")
	m.free()


func test_defenders_man_the_walls_and_repair() -> void:
	var m := _make()
	var d: PlayerBody = m.defenders[0]
	var o := m.bot_objective(d)
	assert_near((o.pos as Vector3).y, FortLayout.WALK_Y, 0.01, "on the walkway")
	assert_true(FortLayout.on_battlements(o.pos), "over the gate")
	m.rules.damage_prop("north_gate", 500.0)
	o = m.bot_objective(d)
	assert_true(o.get("interact", false), "the first defender at a damaged gate repairs it")
	assert_true((o.pos as Vector3).z > -FortLayout.HALF + 1.5 and (o.pos as Vector3).y < 1.0, "from inside, on the ground")
	m.rules._enter_stage(1)
	assert_true(FortLayout.in_courtyard(m.bot_objective(d).pos), "phase 2: the courtyard")
	m.free()
