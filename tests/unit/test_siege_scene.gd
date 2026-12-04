extends "res://tests/test_case.gd"
## The playable siege (DR-021 part 4, D-1108): the planning page's caps and budget, what it hands the scene, the
## scene's HUD lines, and the scene itself starting with you on the chosen side.

const SiegeScene := preload("res://game/modes/siege/siege_scene.gd")
const PlayerScene := preload("res://game/actors/player.tscn")


func test_planning_checks_caps_and_budget() -> void:
	var s := SiegePlanningScreen.new()
	var started := [0]
	s.start_scene = func() -> void: started[0] += 1
	add_child(s)
	var start := s.find_child("Start", true, false) as Button
	assert_false(start.disabled, "the standard attack kit fits")
	for i in 5:
		s.change("breach_charge", 1)
	assert_eq(s.order.breach_charge, SiegeConfig.ITEMS.breach_charge.cap, "never past the cap")
	for i in 6:
		s.change("smoke", 1)
	s.change("ladder", 3)
	assert_eq(SiegeConfig.check_order("attack", s.order, SiegePlanningScreen.BUDGET.attack).ok, false, "over budget")
	await get_tree().process_frame
	assert_true((s.find_child("Start", true, false) as Button).disabled, "can't start over budget")
	s.start_siege()
	assert_eq(started[0], 0)
	s.change("smoke", -6)
	s.change("ladder", -3)
	s.side = "defend"
	s.order = SiegePlanningScreen.BOT_DEFEND.duplicate()
	s.crews = 2
	s.start_siege()
	assert_eq(started[0], 1)
	assert_eq(SiegeScene.side_next, "defend")
	assert_eq((SiegeScene.items_next.attack as Array).size(), 2, "a kit for each crew")
	assert_eq(SiegeScene.items_next.defend, SiegePlanningScreen.BOT_DEFEND)
	s.free()


func test_match_shape() -> void:
	assert_eq(SiegeScene.match_shape(60, 4), {"defenders": 20, "crews": [10, 10, 10, 10]})
	assert_eq(SiegeScene.match_shape(12, 10).crews.size(), 10)
	assert_eq(SiegeScene.match_shape(500, 2).defenders, SiegeConfig.MAX_PLAYERS / 3, "never past 60 players")


func test_hud_lines() -> void:
	var r := SiegeRules.new()
	r.set_physics_process(false)
	add_child(r)
	var me: PlayerBody = PlayerScene.instantiate()
	add_child(me)
	var d: PlayerBody = PlayerScene.instantiate()
	add_child(d)
	r.start([d] as Array[PlayerBody], [[me] as Array[PlayerBody]], ["Ash Crew"] as Array[String], {"attack": [{"breach_charge": 2}]})
	assert_true(SiegeScene.objective_line(r, me).contains("Blow a gate"), SiegeScene.objective_line(r, me))
	assert_true(SiegeScene.objective_line(r, d).contains("Hold the walls"))
	assert_true(SiegeScene.progress_line(r).contains("East gate 100%"))
	assert_eq(SiegeScene.hint_line(r, me), "Spawn protection (firing ends it)")
	me.shield_left = 0.0
	me.global_position = FortLayout.GATES.east_gate + Vector3(1, 0, 0)
	assert_eq(SiegeScene.hint_line(r, me), "Hold USE: plant a breach charge (2 left)")
	r.damage_prop("east_gate", INF)
	r.step(0.1)
	assert_true(SiegeScene.progress_line(r).begins_with("Courtyard taken"))
	r._enter_stage(2)
	me.global_position = FortLayout.TOWER + Vector3(0, FortLayout.TOWER_TOP_Y, 0)
	d.global_position = Vector3(0, 0, -60)
	r.step(1.0)
	assert_eq(SiegeScene.holder_line(r), "Ash Crew hold the tower: 1 s")
	var lines := SiegeScene.result_lines({"winner_team": me.team, "winner": "Ash Crew", "defended": false, "phase": "tower",
		"score": {1: 3, me.team: 20}, "kills": {}, "seconds": 125}, me.team, r)
	assert_eq(lines[0], "You won: Ash Crew.")
	assert_eq(lines[3], "Ash Crew: 20 points, 0 kills", "best score first")
	me.take_hit(500.0, "head", d)
	if me.is_downed():
		me.take_hit(500.0, "head", d)
	assert_true(SiegeScene.hint_line(r, me).begins_with("Back in"))
	r.free()
	me.free()
	d.free()


func test_the_scene_starts_with_you_on_your_side() -> void:
	SiegeScene.side_next = "defend"
	SiegeScene.crews_next = 1
	SiegeScene.players_next = 6
	SiegeScene.items_next = {}
	SiegeScene.seed_next = 3
	var sc: Node3D = (load("res://game/modes/siege/siege.tscn") as PackedScene).instantiate()
	add_child(sc)
	for i in 3:
		await get_tree().physics_frame
	assert_eq(sc.player.team, SiegeConfig.DEFENDER_TEAM)
	assert_eq(sc.player.display_name, "You")
	assert_false(sc.game.brain_of.has(sc.player), "you are not a bot")
	assert_eq(sc.game.bodies.size(), 6)
	assert_true((sc.objective as Label).text.contains("Phase 1"), sc.objective.text)
	assert_true(sc.find_child("Team10", true, false) != null, "the crew on the scoreboard")
	sc.free()
