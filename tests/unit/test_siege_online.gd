extends "res://tests/test_case.gd"
## The online siege (DR-021 part 6a, D-1110): who plays where from the city's line-up, bots only in the defenders'
## empty seats, interest management, the phone's checked mirror and resuming from a checkpoint.


func test_practice_seats_everyone_in_one_crew() -> void:
	var plan := ServerMatch.siege_seats(["a", "b"], {})
	assert_eq(plan.crews, [["#0", "#1"], []])
	assert_eq(plan.crew_bots, [2, 4])
	assert_eq(plan.guards, 8)


func test_line_up_decides_the_seats() -> void:
	var info := {"defend": [{"crew": "h", "members": ["d1", "d2", "d3"], "order": {"barricade": 3}}],
		"attack": [{"crew": "c1", "name": "Ravens", "members": ["a1", "a2"], "order": {"ladder": 2}},
			{"crew": "c2", "name": "Wolves", "members": ["w1"]}], "bots": false}
	var plan := ServerMatch.siege_seats(["a1", "d1", "x", "a2", ""], info)
	assert_eq(plan.defend, ["d1", "d2", "d3"], "every line-up member has a seat, here or not")
	assert_eq(plan.crews, [["a1", "a2"], ["w1"]])
	assert_eq(plan.crew_ids, ["c1", "c2"])
	assert_eq(plan.crew_names, ["Ravens", "Wolves"])
	assert_eq(plan.refused, [2, 4], "not in this week's line-up")
	assert_false(plan.bots_ok, "the holder said no bots")
	assert_eq(plan.crew_bots, [0, 0], "attacking crews never get bots")
	assert_eq(plan.guards, 0)
	assert_eq(plan.items.defend, {"barricade": 3})
	assert_eq(plan.items.attack, [{"ladder": 2}, {}])
	info.bots = true
	assert_true(ServerMatch.siege_seats([], info).bots_ok)
	info.defend = []
	var open_fort := ServerMatch.siege_seats(["a1"], info)
	assert_eq(open_fort.guards, 4, "an unheld Fort has its own guards")
	assert_true(open_fort.bots_ok)


func test_at_most_sixty_seats() -> void:
	var big := []
	for i in 70:
		big.append("m%d" % i)
	var plan := ServerMatch.siege_seats([], {"defend": [{"members": big.slice(0, 30)}], "attack": [{"crew": "c", "members": big.slice(30)}]})
	assert_eq((plan.defend as Array).size() + (plan.crews[0] as Array).size(), SiegeConfig.MAX_PLAYERS)


func test_parked_seat_waits_for_its_player() -> void:
	var m := SiegeMatch.new()
	m.with_environment = false
	m.people = [2] as Array[int]
	add_child(m)
	m.setup(5, 2, [2], {})
	m.rules.set_physics_process(false)
	var b: PlayerBody = m.bodies[2]
	m.rules.park(b)
	assert_true(b.is_out())
	for i in 400:
		m.rules.step(1.0 / 30.0)
	assert_true(b.is_out(), "never respawned while away")
	m.rules.arrive(b)
	assert_true(b.is_alive())
	assert_true(b.shield_left > 0.0, "spawn protection on arrival")
	m.add_brain(b)
	m.remove_brain(b)
	assert_false(m.brain_of.has(b))
	m.free()


func test_relevance_keeps_your_side_and_thins_the_far() -> void:
	var m := SiegeMatch.new()
	m.with_environment = false
	add_child(m)
	m.setup(5, 2, [2], {})
	m.rules.set_physics_process(false)
	var me: PlayerBody = m.crews[0][0]
	me.global_position = Vector3(0, 0, 300)
	m.crews[0][1].global_position = Vector3(0, 0, -300)
	m.defenders[0].global_position = Vector3(0, 0, 270)
	m.defenders[1].global_position = Vector3(0, 0, 100)   # 200 m: far
	var seat := m.bodies.find(me)
	var seen := 0
	for t in SiegeMatch.FAR_EVERY:
		var r := SiegeMatch.relevance(m.bodies, seat, t)
		assert_eq(r[m.bodies.find(m.crews[0][1])], 1, "your crew always")
		assert_eq(r[m.bodies.find(m.defenders[0])], 1, "near always")
		seen += r[m.bodies.find(m.defenders[1])]
	assert_eq(seen, 1, "far: once every few ticks")
	m.free()


func test_phone_mirror_checks_what_it_is_sent() -> void:
	var props := SiegeClientMatch.clean_props({"north_gate": {"kind": "gate", "pos": Vector3(0, 0, -40), "hp": 9e9, "max_hp": 2000},
		"bomb": {"kind": "nuke", "pos": Vector3.ZERO}, "far": {"kind": "wall", "pos": Vector3(9999, 0, 0)}, "x": "y"})
	assert_eq(props.keys(), ["north_gate"])
	assert_eq(props.north_gate.hp, 2000.0)
	var st := SiegeClientMatch.clean_stages([["walls", 20.0], ["moon", 5], ["tower", -3]])
	assert_eq(st.map(func(s: Dictionary) -> String: return s.id), ["walls", "tower"])
	assert_eq(st[1].max_s, 1.0)
	assert_eq(SiegeClientMatch.clean_stages(null).size(), SiegeConfig.STAGES.size())


func test_restore_carries_on_from_a_checkpoint() -> void:
	var m := SiegeMatch.new()
	m.with_environment = false
	add_child(m)
	m.setup(5, 2, [2], {})
	m.rules.set_physics_process(false)
	var r := m.rules
	r.restore({"phase": "courtyard", "stage_time": 42.0, "props": {"north_gate": 0, "west_wall": 300, "nope": 5},
		"tower_hold": {"10": 99999, "77": 5}})
	assert_eq(r.stage_id(), "courtyard")
	assert_eq(r.stage_time, 42.0)
	assert_false(r.is_up("north_gate"), "a gate saved at 0 stays breached")
	assert_eq(float(r.props.west_wall.hp), 300.0)
	assert_eq(r.tower_hold[10], SiegeConfig.TOWER_HOLD_S - 1.0, "never a win straight from a checkpoint")
	assert_false(r.tower_hold.has(77))
	m.free()
