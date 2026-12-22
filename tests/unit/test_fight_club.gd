extends "res://tests/test_case.gd"
## Fight clubs (DR-019 part 2, D-1115): the bracket seeded by rating with byes and placings, the venue rules (a hit
## outside the ring throws the attacker out and forfeits their bout), a fighter who leaves mid-bout, the warm-up
## pairs with the sparring coach, a strike into a guard bouncing off, the fight poses, the scene's HUD and the phone page.

const PlayerScene := preload("res://game/actors/player.tscn")
const SceneScript := preload("res://game/modes/fight_club/fight_club_scene.gd")
const DT := 1.0 / 30.0


class FakeFightApi:
	var asked := 0
	func fight_profile(_w: String) -> Dictionary:
		return {"ok": true, "data": {"rating": 1016, "nights": 2, "bouts": 5, "wins": 4, "titles": ["Iron Jaw"]}}
	func fight_night_play(_w: String) -> Dictionary:
		asked += 1
		if asked == 1:
			return {"ok": true, "data": {"queued": true, "message": "The venue is opening. One moment…"}}
		return {"ok": true, "data": {"match": {"host": "127.0.0.1", "port": 7777, "token": "tok", "mode": "fight_club"}}}


func _entries(n: int) -> Array:
	var out := []
	for i in n:
		out.append({"id": "f%d" % (i + 1), "rating": 2000.0 - i * 10.0})   # f1 is the best
	return out


func test_bracket_seeds_by_rating_so_the_best_meet_last() -> void:
	assert_eq(FightBracket.seed_order(16), [1, 16, 8, 9, 4, 13, 5, 12, 2, 15, 7, 10, 3, 14, 6, 11])
	var b := FightBracket.new()
	var e := _entries(16)
	e.shuffle()
	b.setup(e, 16)
	assert_eq(b.seeds[0], "f1")
	assert_eq(b.rounds.size(), 4)
	assert_eq([b.rounds[0][0].a, b.rounds[0][0].b], ["f1", "f16"])
	assert_eq([b.rounds[0][1].a, b.rounds[0][1].b], ["f8", "f9"])
	assert_eq(b.next_bout(), {"round": 0, "index": 0, "a": "f1", "b": "f16"})
	assert_eq(b.bouts_total(), 15)
	# Favourites win everything: 1 and 2 meet in the final.
	var guard := 0
	while not b.done() and guard < 20:
		var m := b.next_bout()
		b.report(m.round, m.index, m.a if b.seed_of(m.a) < b.seed_of(m.b) else m.b, "ko")
		guard += 1
	assert_eq(guard, 15)
	assert_eq([b.rounds[3][0].a, b.rounds[3][0].b], ["f1", "f2"])
	assert_eq(b.champion(), "f1")
	assert_eq([b.placing("f1"), b.placing("f2"), b.placing("f3"), b.placing("f5"), b.placing("f16")], [1, 2, 3, 5, 9])
	assert_eq(b.round_name(0), "Round of 16")
	assert_eq(b.round_name(3), "Final")


func test_short_brackets_give_the_top_seeds_byes() -> void:
	var b := FightBracket.new()
	b.setup(_entries(5), 8)
	assert_eq(b.size, 8)
	assert_eq(b.rounds[0][0].how, "bye", "seed 1 has nobody to fight")
	assert_eq(b.rounds[1][0].a, "f1")
	assert_eq(b.next_bout(), {"round": 0, "index": 1, "a": "f4", "b": "f5"}, "only 4 v 5 is fought in round one")
	assert_eq(b.bouts_total(), 4)
	var tiny := FightBracket.new()
	tiny.setup(_entries(3), 8)
	assert_eq(tiny.next_bout().a, "f2", "1 waits in the final while 2 and 3 fight")
	assert_eq(tiny.rounds[2][0].a, "f1")


func test_forfeit_sends_the_other_fighter_through() -> void:
	var b := FightBracket.new()
	b.setup(_entries(8), 8)
	b.forfeit("f8")
	assert_eq(b.rounds[0][0].winner, "f1")
	assert_eq(b.rounds[0][0].how, "forfeit")
	assert_eq(b.rounds[1][0].a, "f1")


func _match(n := 8) -> FightClubMatch:
	var m := FightClubMatch.new()
	m.with_environment = false
	add_child(m)
	m.setup(5, n, 8)
	return m


func test_everyone_spars_and_the_coach_makes_up_odd_numbers() -> void:
	var m := _match(7)
	assert_eq(m.pairs.size(), 4, "7 fighters + the coach = 4 pairs")
	var in_pairs := []
	for p in m.pairs:
		in_pairs.append(p[0])
		in_pairs.append(p[1])
	assert_true(in_pairs.has(m.coach))
	for b in m.fighters:
		assert_true(in_pairs.has(b), "nobody watches from the side")
		assert_true(FightClubVenue.in_warmup(b.global_position))
	for i in 100:   # 3 s in the ropes, then the first bout is called
		await get_tree().physics_frame
	assert_eq(m.state, "walkout")
	assert_true(FightClubVenue.in_cage(m.bout_a.global_position) and FightClubVenue.in_cage(m.bout_b.global_position))
	assert_eq(m.pairs.size(), 3, "5 left in the ropes + the coach")
	m.free()


func test_a_hit_outside_the_ring_throws_the_attacker_out() -> void:
	var m := _match()
	var a: PlayerBody = m.fighters[2]
	var v: PlayerBody = m.fighters[5]
	for b in [a, v]:
		(m.brain_of[b] as FightBrain).drive = false
	a.global_position = Vector3(6.5, 0.05, 1.0)     # by the bench, out of the ropes and the cage
	v.global_position = Vector3(6.5, 0.05, -0.2)
	a.rotation.y = 0.0                                # facing −z, at v
	await get_tree().physics_frame
	assert_false(m.legal(a, v))
	var c := InputCommand.new()
	c.buttons = InputCommand.Flag.FIRE
	a.apply_command(c, DT)
	for i in 8:
		a.apply_command(InputCommand.new(), DT)
	var id: String = m.id_of[a]
	assert_eq(m.removed.get(id, ""), "foul")
	assert_eq(int(m.record[id].heat), FightClubConfig.HEAT_FOUL)
	assert_false(a.is_in_group("players"))
	var lost := false
	for bm in m.bracket.rounds[0]:
		if (bm.a == id or bm.b == id) and bm.winner != id and bm.how == "forfeit":
			lost = true
	assert_true(lost, "their bout is forfeited")
	m.free()


func test_leaving_mid_bout_gives_the_bout_away_and_keeps_rewards() -> void:
	var m := _match()
	for i in 100:
		await get_tree().physics_frame
	var a := m.bout_a
	var b := m.bout_b
	m.drop(a)
	assert_eq(m.state, "result")
	assert_eq(m.bracket.rounds[0][0].winner, m.id_of[b])
	assert_eq(int(m.record[m.id_of[a]].fought), 1, "the bout still counts as fought (its XP stays)")
	assert_eq(m.counts.forfeits, 1)
	m.free()


func test_a_strike_into_a_guard_bounces_off() -> void:
	var a: PlayerBody = PlayerScene.instantiate()
	var b: PlayerBody = PlayerScene.instantiate()
	a.team = 0
	b.team = 1
	add_child(a)
	add_child(b)
	a.global_position = Vector3(0, 0.05, 0)
	b.global_position = Vector3(0, 0.05, -1.3)
	b.rotation.y = PI
	a.melee = MeleeState.new(a)
	b.melee = MeleeState.new(b)
	await get_tree().physics_frame
	var hit := InputCommand.new()
	hit.buttons = InputCommand.Flag.FIRE
	var guard := InputCommand.new()
	guard.buttons = InputCommand.Flag.ADS
	guard.yaw = PI
	a.apply_command(hit, DT)
	b.apply_command(guard, DT)
	for i in 5:
		a.apply_command(InputCommand.new(), DT)
		b.apply_command(guard, DT)
	assert_eq(b.melee.stats.block, 1)
	assert_eq(a.melee.phase, MeleeState.Phase.STAGGER, "the striker is open for a counter")
	assert_eq(a.melee_pose(), "stagger")
	assert_eq(b.melee_pose(), "block")
	a.free()
	b.free()


func test_fight_poses_follow_the_moves() -> void:
	var a: PlayerBody = PlayerScene.instantiate()
	add_child(a)
	assert_eq(a.melee_pose(), "", "not a fighter")
	a.melee = MeleeState.new(a)
	assert_eq(a.melee_pose(), "guard")
	a.melee.phase = MeleeState.Phase.WINDUP
	a.melee.move = "heavy"
	assert_eq(a.melee_pose(), "heavy_load")
	a.melee.phase = MeleeState.Phase.ACTIVE
	assert_eq(a.melee_pose(), "heavy_hit")
	a.melee.phase = MeleeState.Phase.KO
	assert_eq(a.melee_pose(), "ko")
	var h := StandInHuman.new()
	add_child(h)
	h.fight = "jab_hit"
	h.flinch(1.0, -1.0)
	h._process(0.1)
	assert_true(h._flinch < 1.0, "the jolt fades")
	h.free()
	a.free()


func test_scene_hud_and_results() -> void:
	SceneScript.size_next = 8
	SceneScript.seed_next = 3
	var s: Node3D = load("res://game/modes/fight_club/fight_club.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	var m: FightClubMatch = s.game
	assert_eq(m.fighters.size(), 8)
	assert_eq(s.player.display_name, "You")
	var names: Array = m.bodies.map(func(b: PlayerBody) -> String: return b.display_name)
	assert_eq(SceneScript.bout_line_for(m.view(), names), "Warming up")
	assert_true(SceneScript.where_line_for(m.view(), 0).begins_with("Warm-up ropes"))
	assert_true(SceneScript.opponent_of(m.view(), 0) >= 0, "a sparring partner")
	assert_eq(SceneScript.bracket_lines(m.view(), names, 0).size(), 4, "four first-round bouts")
	for i in 100:
		await get_tree().physics_frame
	assert_true(SceneScript.bout_line_for(m.view(), names).begins_with("Quarter-final · "))
	var v := FightClubClientMatch.clean_view(JSON.parse_string(JSON.stringify(m.view())), m.bodies.size())
	assert_eq(SceneScript.bout_line_for(v, names), SceneScript.bout_line_for(m.view(), names), "a phone reads the same night")
	assert_eq(FightClubClientMatch.clean_view({"state": "hack", "a": 99, "pairs": [[0, 42]], "out": {"3": "boom"}}, 9),
		{"state": "idle", "t": 0.0, "round": 0, "rounds": 3, "bout_round": -1, "a": -1, "b": -1, "pairs": [], "bracket": [],
			"out": {}, "placing": {}, "hp": []}, "odd values are dropped")
	var lines := SceneScript.result_lines({"champion": "Razor Lal", "size": 8, "purse": 2000, "bouts": 7, "kos": 5, "decisions": 2},
		{"placing": 2, "won": 2, "fought": 3, "kos": 1, "purse": 500, "xp": 125, "heat": 6, "titles": ["Quick Hands"]})
	assert_eq(lines[0], "Razor Lal won the bracket of 8.")
	assert_eq(lines[1], "You reached the final.")
	assert_true(lines.has("Titles: Quick Hands"))
	assert_true(lines.has("Purse share: 500 (from the organiser's purse of 2000)"))
	s.free()


func test_phone_page_opens_the_night() -> void:
	var p := FightClubScreen.new()
	var opened := []
	p.start_scene = func() -> void: opened.append(true)
	add_child(p)
	assert_true(FightClubScreen.rules_lines().any(func(l: String) -> bool: return l.contains("No betting")))
	var sizes := p.find_child("Size", true, false) as HBoxContainer
	(sizes.get_child(1) as Button).pressed.emit()
	(p.find_child("Start", true, false) as Button).pressed.emit()
	assert_eq(opened, [true])
	assert_eq(SceneScript.size_next, 16)
	SceneScript.size_next = 8
	p.free()


func test_city_fight_night_books_the_server_and_opens_it_online() -> void:
	var p := FightClubScreen.new()
	p.world_id = "kalapur"
	p.api = FakeFightApi.new()
	var opened := []
	var joined := []
	p.start_scene = func() -> void: opened.append(SceneScript.online_next)
	p.join_match = func(info: Dictionary) -> String:
		joined.append(info.token)
		return ""
	add_child(p)
	await get_tree().process_frame
	assert_eq((p.find_child("Record", true, false) as Label).text, "Rating 1016 · 2 nights · 4 bouts won of 5\nTitles: Iron Jaw")
	(p.find_child("City", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(opened, [], "the venue is still opening")
	assert_true((p.find_child("Message", true, false) as Label).text.begins_with("The venue is opening"))
	await get_tree().create_timer(2.2).timeout
	assert_eq(joined, ["tok"])
	assert_eq(opened, [true], "the scene opens online")
	(p.find_child("Start", true, false) as Button).pressed.emit()
	assert_eq(opened, [true, false], "practice stays offline")
	SceneScript.online_next = false
	p.free()


## D-1581: the gym's kit stands clear of the cage, the sparring spots and the way to the stairs.
func test_the_gym_kit_leaves_the_fighters_room() -> void:
	for bag: Vector3 in FightClubVenue.BAGS:
		assert_true(not FightClubVenue.in_cage(bag) and not FightClubVenue.in_warmup(bag), "a bag hangs outside both rings")
		for i in 8:
			assert_true(bag.distance_to(FightClubVenue.spar_spot(i)) > 1.5, "sparring spot %d is free" % i)
		assert_true(absf(bag.x) < FightClubVenue.ROOM_X and absf(bag.x) - 0.2 - FightClubVenue.C.WARMUP_HALF.x > 1.2, "you can walk past the bag")
