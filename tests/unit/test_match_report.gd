extends "res://tests/test_case.gd"
## End-of-match report for Nakama (T-35): humans identified only by ticket, teamwork moments as events.

const PlayerScene := preload("res://game/actors/player.tscn")

var _world: Node3D


func _bodies() -> Array:
	if _world:
		_world.free()
	_world = Node3D.new()
	add_child(_world)
	var out := []
	for i in 4:   # teams 0 and 1, two each
		var b: PlayerBody = PlayerScene.instantiate()
		b.team = i / 2
		_world.add_child(b)
		b.global_position = Vector3(i * 5.0, 0, 0)
		out.append(b)
	return out


func test_only_ticket_holders_are_reported() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.setup(b, {b[0]: "t0", b[1]: "t1", b[2]: ""})   # b2 human without ticket, b3 bot
	assert_eq(r.tickets.size(), 2)
	r.on_revived(b[1], b[0])
	r.on_revived(b[3], b[2])   # no tickets → no event
	assert_eq(r.events, [{"type": "revive", "by": "t0", "for": "t1"}])
	var empty := MatchReport.new()
	empty.setup(b, {})
	assert_true(empty.build({"teams": []}, "m", "tok", {}, {}).is_empty(), "nothing to send without tickets")


func test_alive_and_near_partner_time() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.setup(b, {b[0]: "t0", b[1]: "t1"})
	for i in 30:
		r.tick(1.0 / 30.0)
	assert_near(r.alive_s[b[0]], 1.0, 0.01)
	assert_near(r.near_partner_s[b[0]], 1.0, 0.01, "5 m apart = near")
	b[1].global_position = Vector3(100, 0, 0)
	for i in 30:
		r.tick(1.0 / 30.0)
	assert_near(r.near_partner_s[b[0]], 1.0, 0.01, "100 m apart doesn't count")


func test_avenging_a_partner_is_a_trade() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.setup(b, {b[0]: "t0", b[1]: "t1", b[2]: "t2"})
	r.on_died(b[0], b[2])      # enemy b2 kills b0 …
	r.tick(2.0)
	r.on_died(b[2], b[1])      # … b0's partner b1 gets b2 two seconds later
	assert_eq(r.events, [{"type": "trade_kill", "by": "t1", "for": "t0"}])


func test_late_revenge_is_not_a_trade() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.setup(b, {b[0]: "t0", b[1]: "t1", b[2]: "t2"})
	r.on_died(b[0], b[2])
	r.tick(MatchReport.TRADE_WINDOW_S + 1.0)
	r.on_died(b[2], b[1])
	assert_eq(r.events, [])


func test_ping_followed_vault_and_rescue() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.setup(b, {b[0]: "t0", b[1]: "t1"})
	r.on_ping(b[0], Vector3(40, 0, 0))
	r.tick(1.0)
	assert_eq(r.events.size(), 0, "partner not there yet")
	b[1].global_position = Vector3(36, 0, 0)
	r.tick(1.0)
	r.on_vault_opened(0)
	r.on_rescued(b[1], b[0])
	assert_eq(r.events, [{"type": "ping_followed", "by": "t1", "for": "t0"}, {"type": "vault", "by": "t0", "for": "t1"},
		{"type": "rescue", "by": "t0", "for": "t1"}])


func test_report_matches_agent_b_format() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.setup(b, {b[0]: "t0", b[1]: "t1"})
	r.tick(3.0)
	b[0].extracted = true
	var results := {"time": 905.4, "teams": [{"team": 1, "place": 1}, {"team": 0, "place": 2}]}
	var stats := {b[0]: {"kills": 3, "downs": 4, "revives": 1}}
	var p := r.build(results, "lc-11-abcd", "tok", stats, {b[0]: 4200})
	assert_eq(p.match_id, "lc-11-abcd")
	assert_eq(p.token, "tok")
	assert_eq(p.duration_s, 905)
	assert_eq(p.players.size(), 2)
	var me: Dictionary = p.players.filter(func(x: Dictionary) -> bool: return x.ticket == "t0")[0]
	assert_eq(me, {"ticket": "t0", "team": 0, "placement": 2, "extracted": true, "eliminations": 3, "downs": 4,
		"revives": 1, "cash": 4200, "alive_s": 3, "near_partner_s": 3, "afk_s": 0, "left": false})
	assert_false(p.players.any(func(x: Dictionary) -> bool: return x.has("user_id")), "never a user id from the game server")
	_world.free()
	_world = null


func test_afk_and_leaver_fields() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.setup(b, {b[0]: "t0", b[1]: "t1"})
	for i in 60:
		r.tick(1.0 / 30.0)
		r.on_command(b[0], false, 1.0 / 30.0)   # idle
		r.on_command(b[1], i % 2 == 0, 1.0 / 30.0)
	assert_near(r.afk_s[b[0]], 2.0, 0.01)
	assert_near(r.afk_s[b[1]], 1.0, 0.01)
	r.on_left(b[1])
	b[0].extracted = true
	r.on_left(b[0])   # already out (extracted): never a leaver
	var p := r.build({"time": 2.0, "teams": []}, "m", "tok", {}, {})
	var by := {}
	for x in p.players:
		by[x.ticket] = x
	assert_eq(by.t0.afk_s, 2)
	assert_false(by.t0.left)
	assert_true(by.t1.left)
	_world.free()
	_world = null


func test_activity_check() -> void:
	var a := InputCommand.new()
	var prev := InputCommand.new()
	assert_false(ServerMatch.is_active(a, prev), "standing still, not looking around")
	a.yaw = 0.5
	assert_true(ServerMatch.is_active(a, prev), "turning counts")
	var m := InputCommand.new()
	m.move = Vector2(0, 1)
	assert_true(ServerMatch.is_active(m, null))


func test_clue_hunt_report_has_case_groups_and_secured_clues() -> void:
	var b := _bodies()
	var r := MatchReport.new()
	r.mode = "clue_hunt"
	r.case_id = "case_42"
	r.setup(b, {b[0]: "t0", b[1]: "t1", b[2]: "t2"}, {b[0]: "pair_ab", b[1]: "pair_ab"})   # b2: no group
	r.on_clue_secured(b[0], "c3")
	r.on_clue_secured(b[2], "c4")   # no group → never on anyone's board
	r.on_clue_secured(b[3], "c5")   # a bot → never
	assert_eq(r.events, [{"type": "clue_secured", "clue_id": "c3", "group_id": "pair_ab", "by": "t0"}])
	var p := r.build({"time": 900.0, "teams": []}, "lc-1-x", "tok", {}, {})
	assert_eq(p.mode, "clue_hunt")
	assert_eq(p.case_id, "case_42")
	var me: Dictionary = p.players.filter(func(x: Dictionary) -> bool: return x.ticket == "t0")[0]
	assert_eq(me.group_id, "pair_ab")
	assert_false(p.players.filter(func(x: Dictionary) -> bool: return x.ticket == "t2")[0].has("group_id"))
	var lc := MatchReport.new()
	lc.setup(b, {b[0]: "t0"})
	assert_false(lc.build({"teams": []}, "m", "tok", {}, {}).has("case_id"), "LAST CALL reports carry no case")
	_world.free()
	_world = null
