extends "res://tests/test_case.gd"
## TERRITORY ZERO (FUT-007, D-1205): two teams of six; standing alone on a point takes it (faster with more
## teammates, frozen when contested); held points score; out players come back in waves at protected spawns.

const PlayerScene := preload("res://game/actors/player.tscn")
const C := preload("res://game/modes/territory/territory_config.gd")
const DT := 1.0 / 30.0


func _setup() -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var list: Array[PlayerBody] = []
	for i in 4:
		var p: PlayerBody = PlayerScene.instantiate()
		p.display_name = "P%d" % i
		p.team = i % 2
		root.add_child(p)
		p.set_physics_process(false)
		list.append(p)
	var r := TerritoryRules.new()
	root.add_child(r)
	r.set_physics_process(false)
	var said: Array[String] = []
	r.announced.connect(func(t: String, _k: String) -> void: said.append(t))
	r.start(list)
	return {"root": root, "rules": r, "bodies": list, "said": said}


func _step(r: TerritoryRules, seconds: float) -> void:
	for i in int(round(seconds / DT)):
		r.step(DT)


func _park(b: PlayerBody) -> void:
	b.global_position = Vector3(0, 0.1, 30.0 if b.team == 0 else -30.0)


func test_capture_score_and_contest() -> void:
	var s := _setup()
	var r: TerritoryRules = s.rules
	var a: PlayerBody = s.bodies[0]
	var a2: PlayerBody = s.bodies[2]
	var e: PlayerBody = s.bodies[1]
	for b in s.bodies:
		_park(b)
		b.shield_left = 0.0
	assert_eq(r.points.size(), 3)
	a.global_position = C.POINTS.A + Vector3(1, 0.1, 0)
	_step(r, C.CAPTURE_S * 0.5)
	assert_near(r.capture_of("A", 0), 0.5, 0.05, "AC1: one player takes a point in CAPTURE_S")
	assert_true(TerritoryScene.objective_line(r, a).begins_with("Taking A · Dry Dock"))
	assert_eq(TerritoryScene.point_tag(r, "A", 0), "A 50%")
	_step(r, C.CAPTURE_S * 0.5 + 0.2)
	assert_eq(int(r.points.A.owner), 0)
	assert_true(s.said.any(func(t: String) -> bool: return t.contains("Harbour Six took A")))
	var before := float(r.score[0])
	_step(r, 5.0)
	assert_near(float(r.score[0]) - before, 5.0 * C.SCORE_PER_S, 0.2, "AC2: a held point scores over time")
	assert_eq(float(r.score[1]), 0.0)
	# Contested: frozen.
	e.global_position = C.POINTS.A + Vector3(-1, 0.1, 0)
	_step(r, 2.0)
	assert_true(r.points.A.contested)
	assert_eq(int(r.points.A.owner), 0, "a contested point doesn't change hands")
	assert_true(TerritoryScene.point_tag(r, "A", 0).contains("⚔"))
	# Two teammates take B faster than one.
	a.global_position = C.POINTS.B + Vector3(1, 0.1, 0)
	a2.global_position = C.POINTS.B + Vector3(-1, 0.1, 0)
	_step(r, C.CAPTURE_S / (1.0 + C.CAPTURE_BOOST) + 0.2)
	assert_eq(int(r.points.B.owner), 0, "more teammates, faster")
	# The enemy alone on A turns it: first neutral, then theirs.
	a.global_position = Vector3(0, 0.1, 30)
	a2.global_position = Vector3(0, 0.1, 30)
	_step(r, C.CAPTURE_S + 0.2)
	assert_eq(int(r.points.A.owner), -1, "an enemy point goes neutral first")
	_step(r, C.CAPTURE_S + 0.2)
	assert_eq(int(r.points.A.owner), 1)
	s.root.queue_free()


func test_waves_and_protected_spawns() -> void:
	var s := _setup()
	var r: TerritoryRules = s.rules
	var a: PlayerBody = s.bodies[0]
	assert_true(C.spawn_zone(0).has_point(a.global_position), "everyone starts in their spawn")
	assert_true(a.shield_left > 0.0, "AC: protected after spawning")
	assert_true(TerritoryScene.objective_line(r, a).begins_with("Spawn protection"))
	_step(r, C.SPAWN_SHIELD_S + 0.1)
	assert_eq(a.shield_left, 0.0)
	# Walking into the enemy spawn hurts.
	a.global_position = C.spawn_center(1) + Vector3(0, 0.1, 0)
	var hp := a.vitals.health
	_step(r, 1.0)
	assert_true(a.vitals.health < hp, "an enemy in your spawn takes damage")
	assert_eq(TerritoryScene.objective_line(r, a), "You're in their spawn: get out!")
	_park(a)
	# Out → back on the next wave, at the spawn.
	r.time = r.next_wave - 1.0
	a._die(null)
	assert_true(a.is_dead())
	assert_true(TerritoryScene.objective_line(r, a).begins_with("Back in the next wave"))
	_step(r, 1.2)
	assert_true(a.is_dead(), "AC3: too soon after going out: waits for the wave after")
	_step(r, C.WAVE_S)
	assert_false(a.is_dead(), "back on the next wave")
	assert_true(C.spawn_zone(0).has_point(a.global_position))
	assert_true(a.shield_left > 0.0)
	s.root.queue_free()


func test_first_to_the_score_wins_and_the_results() -> void:
	var s := _setup()
	var r: TerritoryRules = s.rules
	var ended := [{}]
	r.match_ended.connect(func(res: Dictionary) -> void: ended[0] = res)
	r.score = [float(C.WIN_SCORE) - 0.5, 10.0]
	r.points.C.owner = 0
	_step(r, 1.0)
	assert_false(r.running)
	assert_eq(ended[0].get("reason"), "score")
	assert_eq(ended[0].get("winner_team"), 0)
	var lines := TerritoryScene.result_lines(ended[0], 0, 3, 1)
	assert_true(lines[0].begins_with("Your team wins"))
	assert_true(TerritoryScene.result_lines(ended[0], 1, 0, 2)[0].begins_with("Harbour Six win"))
	assert_true(TerritoryScene.score_line(r).begins_with("Harbour Six %d" % C.WIN_SCORE))
	s.root.queue_free()


func test_the_clock_ends_it() -> void:
	var s := _setup()
	var r: TerritoryRules = s.rules
	var ended := [{}]
	r.match_ended.connect(func(res: Dictionary) -> void: ended[0] = res)
	r.time = C.MATCH_S - 0.01
	r.score = [12.0, 30.0]
	_step(r, 0.1)
	assert_eq(ended[0].get("reason"), "time")
	assert_eq(ended[0].get("winner_team"), 1)
	s.root.queue_free()


func test_bots_split_over_the_points() -> void:
	var s := _setup()
	var r: TerritoryRules = s.rules
	var picks := {}
	for seat in 6:
		var id := TerritoryMatch.target_for(r, 0, seat)
		picks[id] = int(picks.get(id, 0)) + 1
	assert_eq(picks.get("B", 0), 4, "two of every three go for the middle first")
	assert_eq(picks.size(), 3, "the rest flank to A and C")
	r.points.A.owner = 0
	r.points.B.owner = 0
	r.points.C.owner = 0
	assert_eq(TerritoryMatch.target_for(r, 0, 4), "B", "all held: guard your seat's point")
	s.root.queue_free()


func test_six_against_six_with_bots() -> void:
	var g := TerritoryMatch.new()
	g.player_is_bot = true
	g.with_environment = false
	add_child(g)
	g.setup(5)
	assert_eq(g.bodies.size(), 12, "AC1: two teams of six")
	assert_eq(g.bodies.filter(func(b: PlayerBody) -> bool: return b.team == 0).size(), 6)
	for i in 30 * 25:
		await get_tree().physics_frame
	var owned := g.rules.points.values().filter(func(p: Dictionary) -> bool: return int(p.owner) >= 0).size()
	assert_true(owned >= 1, "bots take points (%d held after 25 s)" % owned)
	assert_true(g.rules.score[0] + g.rules.score[1] > 0.0)
	g.queue_free()


func test_online_seats_keep_room_teams_together() -> void:
	var seats := ServerMatch.territory_seats(["red", "red", "blue", "", "red"])
	assert_eq(seats, [0, 1, 6, 7, 2], "a room team sits together; a stranger goes to the smaller team")
	var many := []
	for i in 13:
		many.append("")
	var full := ServerMatch.territory_seats(many)
	assert_eq(full.filter(func(x: int) -> bool: return x >= 0).size(), 12)
	assert_eq(full[12], -1, "no thirteenth seat")
	var big := []
	for i in 8:
		big.append("one")
	assert_eq(ServerMatch.territory_seats(big).slice(6), [6, 7], "a team over six spills to the other side")


func test_phone_mirror_follows_the_server() -> void:
	var g := TerritoryMatch.new()
	g.player_is_bot = true
	g.with_environment = false
	add_child(g)
	g.setup(3)
	g.rules.set_physics_process(false)
	for b in g.bodies:
		b.set_physics_process(false)
	g.rules.points.B.owner = 1
	g.rules.points.B.prog = -1.0
	g.rules.score = [12.0, 40.0]
	var ev := TerritoryMatch.state_event(g.rules)
	ev.merge({"type": "join", "seed": 3, "seat": 7, "names": g.bodies.map(func(b: PlayerBody) -> String: return b.display_name),
		"avatars": [], "teams": g.teams(), "tick": 10, "mode": "territory"}, true)
	var c := TerritoryClientMatch.new()
	c.with_environment = false
	add_child(c)
	c._on_join(ev)
	assert_true(c.joined_ok)
	assert_eq(c.me.team, 1)
	assert_eq(c.bodies.size(), 12)
	assert_eq(int(c.territory.points.B.owner), 1)
	assert_eq(int(c.territory.score[1]), 40)
	assert_eq(TerritoryScene.point_tag(c.territory, "B", 1), "B")
	var changed := [[]]
	c.points_changed.connect(func(ids: Array) -> void: changed[0] = ids)
	g.rules.points.A.owner = 1
	c._on_event(1, TerritoryMatch.state_event(g.rules))
	assert_eq(changed[0], ["A"])
	c._on_event(1, {"type": "territory", "score": [1e9, -5], "points": {"A": [7, 99, true], "Z": [1, 0, false]}})
	assert_eq(float(c.territory.score[0]), float(TerritoryConfig.WIN_SCORE), "odd values are clamped")
	assert_eq(int(c.territory.points.A.owner), 1)
	assert_false(c.territory.points.has("Z"))
	c.queue_free()
	g.queue_free()


## D-1589: the port round the yard stays outside its edge, and nothing painted stands up off the ground.
func test_the_port_view_is_outside_the_yard() -> void:
	const PV := preload("res://game/art/props/port_view.gd")
	const CFG := preload("res://game/modes/territory/territory_config.gd")
	var k := PartKit.new(false)
	PV.ship(k)
	assert_true(k.mesh().get_aabb().end.z + PV.SHIP_Z < -(CFG.HALF_Z + 4.0), "the ship lies behind the north stacks")
	var k2 := PartKit.new(false)
	PV.quay_crane(k2)
	assert_true(k2.mesh().get_aabb().end.z + PV.CRANE_Z < -(CFG.HALF_Z + 4.0), "and so do the quay cranes")
	var p := PV.paint(TerritoryMap.STACKS)
	var box := p.mesh.get_aabb()
	assert_true(box.size.y < 0.05 and box.end.x <= CFG.HALF_X and box.end.z <= CFG.HALF_Z, "flat paint, inside the yard")
	p.free()
