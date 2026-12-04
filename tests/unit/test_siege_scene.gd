extends "res://tests/test_case.gd"
## The playable siege (DR-021 part 4, D-1108): the planning page's caps and budget, what it hands the scene, the
## scene's HUD lines, and the scene itself starting with you on the chosen side.

const SiegeScene := preload("res://game/modes/siege/siege_scene.gd")
const PlayerScene := preload("res://game/actors/player.tscn")


class FakeApi:
	var calls := []
	var state := "prep"
	func siege_board(_w: String) -> Dictionary:
		return {"ok": true, "data": {"state": state, "starts_at": 1000 + (3600 * 5 + 60) * 1000,
			"holder": {"name": "Crew B", "colour": "#e6194b", "mine": false}, "attackers": [{"name": "Ash Crew", "size": 6, "mine": true},
			{"name": "Night Owls", "size": 4}], "allies": [], "max_crews": 10, "bots": false,
			"my": {"side": "attack", "officer": true, "leader": true, "order": {"breach_charge": 2}, "cost": 5000, "bank": 20000}}}
	func siege_action(action: String, _w: String) -> Dictionary:
		calls.append(action)
		return {"ok": true, "data": {"ok": true}}
	func siege_order(_w: String, order: Dictionary) -> Dictionary:
		calls.append(["order", order])
		return {"ok": true, "data": {"ok": true, "charged": 800}}
	var play_replies := []
	func siege_play(_w: String) -> Dictionary:
		calls.append("play")
		return play_replies.pop_front()
	func siege_bots(_w: String, on: bool) -> Dictionary:
		calls.append(["bots", on])
		return {"ok": false, "error": "Only the Fort's holder can choose that, before the siege."}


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


func test_this_weeks_siege_on_the_phone() -> void:
	var s := SiegePlanningScreen.new()
	var fake := FakeApi.new()
	s.api = fake
	s.world_id = "kalapur"
	s.now_ms = func() -> int: return 1000
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var card := s.find_child("Week", true, false)
	assert_true(card != null, "the weekly card")
	assert_eq((card.find_child("State", true, false) as Label).text, "Preparation day · siege in 0 d 5 h")
	assert_eq((card.find_child("Attackers", true, false) as Label).text, "Attacking (2 of 10): Ash Crew (6), Night Owls (4)")
	assert_eq((card.find_child("Flag", true, false) as ColorRect).color, Color("#e6194b"), "the holder's flag")
	assert_eq(s.side, "attack", "your crew's side")
	assert_eq(s.order, {"breach_charge": 2}, "and its order so far")
	s.change("smoke", 1)
	(card.find_child("PlaceOrder", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(fake.calls[0], ["order", {"breach_charge": 2, "smoke": 1}])
	assert_eq((s.find_child("WeekMessage", true, false) as Label).text, "Order placed: 800 paid from the crew bank.")
	fake.state = "signup"
	await s.refresh_week()
	assert_true(s.find_child("Leave", true, false) != null, "signed up: can leave before the preparation day")
	(s.find_child("Leave", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(fake.calls[1], "siege_withdraw")
	assert_eq(SiegePlanningScreen.week_state_text({"state": "live"}, 0), "The siege is on now")
	s.free()


func test_join_the_live_siege() -> void:
	var s := SiegePlanningScreen.new()
	var fake := FakeApi.new()
	fake.state = "live"
	fake.play_replies = [{"ok": true, "data": {"queued": true}},
		{"ok": true, "data": {"match": {"host": "h", "port": 1, "token": "t", "cert": "", "ticket": "u.s", "mode": "siege"}}}]
	s.api = fake
	s.world_id = "kalapur"
	s.now_ms = func() -> int: return 1000
	var joined := []
	var started := [0]
	s.join_match = func(info: Dictionary) -> String:
		joined.append(info.token)
		return ""
	s.start_scene = func() -> void: started[0] += 1
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var b := s.find_child("JoinSiege", true, false) as Button
	assert_true(b != null, "live and my crew is in it: join now")
	assert_true(s.find_child("PlaceOrder", true, false) == null, "no more orders once it's on")
	await s.join_siege()
	assert_eq(fake.calls, ["play", "play"], "asks again while the server is found")
	assert_eq(joined, ["t"])
	assert_eq(started[0], 1)
	assert_true(SiegeScene.online_next, "the scene opens online")
	SiegeScene.online_next = false
	fake.play_replies = [{"ok": false, "error": "Your crew isn't in this week's siege."}]
	await s.join_siege()
	assert_eq((s.find_child("WeekMessage", true, false) as Label).text, "Your crew isn't in this week's siege.")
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
