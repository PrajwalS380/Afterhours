extends "res://tests/test_case.gd"
## Siege of the Fort rules (DR-021, D-1105): phases by objective, the tower hold, spawn protection and the no-score
## radius, props with health (charges, repairs paused by hits, pulled ladders), field posts, item caps.

const PlayerScene := preload("res://game/actors/player.tscn")

var _texts: Array = []
var _ended: Array = []


func _setup(defenders := 2, crews := [2, 2], items := {}) -> Dictionary:
	_texts.clear()
	_ended.clear()
	var d: Array[PlayerBody] = []
	for i in defenders:
		d.append(_body("D%d" % i))
	var cs := []
	for c in crews.size():
		var list: Array[PlayerBody] = []
		for i in crews[c]:
			list.append(_body("A%d%d" % [c, i]))
		cs.append(list)
	var r := SiegeRules.new()
	r.set_physics_process(false)
	add_child(r)
	r.announced.connect(func(t: String, k: String) -> void: _texts.append([k, t]))
	r.match_ended.connect(func(res: Dictionary) -> void: _ended.append(res))
	var names: Array[String] = []
	for c in crews.size():
		names.append("Crew %d" % c)
	r.start(d, cs, names, items)
	return {"r": r, "d": d, "a": cs}


func _body(n: String) -> PlayerBody:
	var b: PlayerBody = PlayerScene.instantiate()
	b.display_name = n
	add_child(b)
	return b


func _done(s: Dictionary) -> void:
	var r: SiegeRules = s.r
	for b in r.bodies:
		b.queue_free()
	r.free()


func _run(r: SiegeRules, seconds: float) -> void:
	for i in int(round(seconds * 10.0)):
		r.step(0.1)


func _put(b: PlayerBody, at: Vector3) -> void:
	b.global_position = at


func test_teams_spawns_and_protection() -> void:
	var s := _setup()
	var r: SiegeRules = s.r
	assert_eq(r.teams(), [1, 10, 11])
	var a: PlayerBody = s.a[0][0]
	assert_eq(a.team, 10)
	assert_eq((s.a[1][0] as PlayerBody).team, 11, "attacking crews are separate teams (they fight each other)")
	assert_true(not FortLayout.inside_walls(a.global_position), "attackers start outside")
	assert_true(FortLayout.inside_walls((s.d[0] as PlayerBody).global_position), "defenders start inside")
	assert_near(a.shield_left, SiegeConfig.SPAWN_PROTECT_S, 0.01)
	a.take_hit(50.0, "torso", s.d[0])
	assert_eq(a.vitals.health, Vitals.MAX_HEALTH, "protected right after spawning")
	a.fired.emit(Vector3.ZERO, Vector3.FORWARD, "kestrel_ar")
	assert_eq(a.shield_left, 0.0, "firing ends protection")
	a.take_hit(10.0, "torso", s.d[0])
	assert_eq(a.vitals.health, Vitals.MAX_HEALTH - 10.0)
	var b: PlayerBody = s.a[0][1]
	_run(r, SiegeConfig.SPAWN_PROTECT_S + 0.2)
	assert_eq(b.shield_left, 0.0, "protection wears off")
	_done(s)


func test_kills_near_a_spawn_score_nothing_and_the_dead_respawn() -> void:
	var s := _setup()
	var r: SiegeRules = s.r
	var d: PlayerBody = s.d[0]
	var a: PlayerBody = s.a[0][0]
	a.shield_left = 0.0
	d.shield_left = 0.0
	a.died.emit(d)   # killed where it spawned
	assert_eq(r.kills[1], 0)
	assert_eq(r.camp_kills[1], 1, "a spawn kill counts as camping")
	var b: PlayerBody = s.a[0][1]
	_put(b, Vector3(0, 0.2, -10))
	b.died.emit(d)
	assert_eq(r.kills[1], 1)
	assert_eq(r.score[1], SiegeConfig.KILL_POINTS)
	var bot: PlayerBody = s.a[1][0]
	bot.is_bot = true
	_put(bot, Vector3(0, 0.2, -10))
	bot.died.emit(d)
	assert_eq(r.kills[1], 1, "bot kills score no war points")
	b.vitals.life = Vitals.Life.DEAD
	_run(r, SiegeConfig.RESPAWN_S + 0.2)
	assert_true(b.is_alive(), "back after the respawn time")
	assert_false(FortLayout.inside_walls(b.global_position))
	_done(s)


func test_charges_breach_a_gate_and_open_the_courtyard_phase() -> void:
	var s := _setup(2, [2], {"attack": [{"breach_charge": 3}]})
	var r: SiegeRules = s.r
	assert_eq(r.stage_id(), "walls")
	var a: PlayerBody = s.a[0][0]
	var gate: Vector3 = FortLayout.GATES.north_gate
	_put(a, gate + Vector3(0, 0.2, -1.5))
	a.interact_held = true
	assert_eq(r.use_target(a).kind, "plant")
	_run(r, SiegeConfig.CHARGE_PLANT_S + 0.1)
	assert_eq(r.charges_left[10], 2)
	a.interact_held = false
	_put(a, gate + Vector3(0, 0.2, -20))   # step back from the blast
	_run(r, SiegeConfig.CHARGE_FUSE_S + 0.1)
	assert_true(r.props.north_gate.hp < SiegeConfig.GATE_HP, "the charge hurt the gate")
	assert_true(r.is_up("north_gate"), "one charge isn't enough")
	for i in 2:
		_put(a, gate + Vector3(0, 0.2, -1.5))
		a.interact_held = true
		_run(r, SiegeConfig.CHARGE_PLANT_S + 0.1)
		a.interact_held = false
		_put(a, gate + Vector3(0, 0.2, -20))
		_run(r, SiegeConfig.CHARGE_FUSE_S + 0.1)
	assert_false(r.is_up("north_gate"), "three charges blow a gate")
	assert_eq(r.stage_id(), "courtyard")
	assert_eq(r.use_target(a), {}, "no charges left")
	_done(s)


func test_repairs_pause_when_hit_and_ladders_can_be_pulled() -> void:
	var s := _setup(2, [2], {"defend": {"barricade": 2}, "attack": [{"ladder": 1}]})
	var r: SiegeRules = s.r
	var d: PlayerBody = s.d[0]
	r.damage_prop("barricade_0", 300.0)
	_put(d, r.props.barricade_0.pos + Vector3(1, 0.2, 0))
	d.interact_held = true
	r.step(0.1)
	assert_eq(r.actions[d].kind, "repair")
	d.damaged.emit(5.0, null)
	var hp: float = r.props.barricade_0.hp
	_run(r, 1.0)
	assert_eq(r.props.barricade_0.hp, hp, "a hit pauses the repair")
	_run(r, 6.0)
	assert_eq(r.props.barricade_0.hp, r.props.barricade_0.max_hp)
	r.damage_prop("barricade_0", INF)
	assert_false(r.is_up("barricade_0"))
	_run(r, SiegeConfig.BUILD_S + 0.2)
	assert_true(r.is_up("barricade_0"), "a barricade can be rebuilt (at half strength)")
	_put(d, r.props.ladder_0.pos + Vector3(0, 0.2, 1))
	_run(r, 3.2)
	assert_false(r.is_up("ladder_0"), "defenders push ladders down")
	d.interact_held = false
	_done(s)


func test_foothold_courtyard_and_the_tower() -> void:
	var s := _setup(1, [2, 1])
	var r: SiegeRules = s.r
	var d: PlayerBody = s.d[0]
	var a: PlayerBody = s.a[0][0]
	var a2: PlayerBody = s.a[0][1]
	var rival: PlayerBody = s.a[1][0]
	_put(d, Vector3(0, 0.2, 26))
	_put(a, Vector3(-14, FortLayout.WALK_Y + 0.1, -29))
	_run(r, SiegeConfig.WALLS_FOOTHOLD_S + 0.2)
	assert_eq(r.stage_id(), "courtyard", "a foothold on the walls ends phase 1")
	_put(a, FortLayout.COURTYARD + Vector3(0, 0.2, 0))
	_put(a2, FortLayout.COURTYARD + Vector3(2, 0.2, 0))
	_put(d, FortLayout.COURTYARD + Vector3(-2, 0.2, 0))
	_run(r, SiegeConfig.COURTYARD_HOLD_S + 0.2)
	assert_eq(r.stage_id(), "tower")
	var top := FortLayout.TOWER + Vector3(0, FortLayout.TOWER_TOP_Y + 0.1, 0)
	_put(a, top)
	_put(rival, top + Vector3(1, 0, 0))
	_put(d, Vector3(0, 0.2, 0))
	_put(a2, Vector3(0, 0.2, 0))
	_run(r, 5.0)
	assert_eq(r.tower_holder, -1, "two crews on top: contested, nobody gathers time")
	_put(rival, Vector3(0, 0.2, -10))
	_run(r, SiegeConfig.TOWER_HOLD_S + 0.5)
	assert_eq(_ended.size(), 1)
	assert_eq(_ended[0].winner_team, 10, "the crew alone on top for 3 minutes wins")
	assert_false(_ended[0].defended)
	_done(s)


func test_the_fort_holds_when_time_runs_out() -> void:
	var s := _setup()
	var r: SiegeRules = s.r
	_run(r, float(SiegeConfig.STAGES[0].max_s) + 0.2)
	assert_eq(_ended.size(), 1)
	assert_true(_ended[0].defended)
	_done(s)


func test_field_posts_speed_revives() -> void:
	var s := _setup(2, [1], {"defend": {"field_post": 1}})
	var r: SiegeRules = s.r
	var d: PlayerBody = s.d[0]
	_put(d, r.props.field_post_d.pos + Vector3(1, 0.2, 0))
	d.vitals.life = Vitals.Life.DOWNED
	d.vitals.revive_progress = 0.1
	r.step(1.0)
	assert_near(d.vitals.revive_progress, 0.1 + (SiegeConfig.FIELD_POST_REVIVE - 1.0), 0.01)
	_done(s)


func test_item_caps_and_budget() -> void:
	assert_true(SiegeConfig.check_order("defend", {"barricade": 4, "field_post": 1}, 100000).ok)
	var bad := SiegeConfig.check_order("defend", {"barricade": 13, "ladder": 1}, 100000)
	assert_false(bad.ok)
	assert_eq(bad.problems.size(), 2)
	assert_false(SiegeConfig.check_order("attack", {"breach_charge": 3}, 1000).ok, "over budget")
	assert_eq(SiegeConfig.check_order("attack", {"ladder": 2, "smoke": 1}, 5000).cost, 2800)
