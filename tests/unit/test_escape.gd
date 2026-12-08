extends "res://tests/test_case.gd"
## Prison breakouts (DR-063 part 1, D-1119): each route's steps to the street, guards who see (cone, range, walls,
## blackout) and run you down, lockdown, the outside approaches, the bribe rules and the seeded twists.

const E := preload("res://game/modes/prison/escape_config.gd")
const EscapeScene := preload("res://game/modes/prison/escape_scene.gd")


func _match(route: String, approach := "blackout", seed_value := 4, bribe := "new_hire") -> EscapeMatch:
	var m := EscapeMatch.new()
	m.with_environment = false
	add_child(m)
	m.setup(seed_value, route, approach, bribe)
	return m


## Guards that won't see me (for route tests): far away, waiting.
func _quiet(m: EscapeMatch) -> void:
	for g in m.guards:
		m._g[g].bribed = true
		m._g[g].mode = "shift"
		m._g[g].wait = 9999.0


func _hold(m: EscapeMatch, seconds: float) -> void:
	var n := int(ceil(seconds * 30.0)) + 2
	for i in n:
		m.use_held(1.0 / 30.0)


func _at(m: EscapeMatch, spot: String) -> void:
	m._put(E.SPOTS[spot] + Vector3(0, 0.05, 0))
	await get_tree().physics_frame


func test_the_drain_tunnel_route_reaches_the_street() -> void:
	var m := _match("tunnel")
	_quiet(m)
	await _at(m, "grate")
	assert_eq(m.use_label(), "", "the grate needs the shim first")
	await _at(m, "parts_crate")
	assert_eq(m.use_label(), "HOLD")
	_hold(m, 3.0)
	assert_eq(m.items, ["shim"] as Array[String])
	await _at(m, "grate")
	_hold(m, 6.0)
	await get_tree().physics_frame
	assert_true(m.player.global_position.y < -4.0, "down in the drain")
	assert_false(EscapeMatch.is_free(m.player.global_position), "not free underground")
	var out := []
	m.ended.connect(func(r: String, how: String) -> void: out.append([r, how]))
	m._put(E.SPOTS.tunnel_end + Vector3(0, 0.05, -0.5))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(out, [["free", "tunnel"]])
	m.free()


func test_guards_see_with_a_cone_a_range_and_walls_and_run_you_down() -> void:
	var m := _match("tunnel", "breach", 4)
	var g := m.guards[0]
	m._g[g].mode = "shift"
	m._g[g].wait = 9999.0
	for other in m.guards.slice(1):
		m._g[other].bribed = true
	g.global_position = Vector3(-0.4, 0.05, -1.0)
	g.rotation.y = 0.0                       # facing −z, down the corridor
	m._put(Vector3(-0.4, 0.05, -5.0))
	await get_tree().physics_frame
	assert_true(m.sees(g), "in front, 4 m, nothing between")
	m._put(Vector3(-0.4, 0.05, 3.0))
	await get_tree().physics_frame
	assert_false(m.sees(g), "behind the guard")
	m._put(Vector3(-6.0, 0.05, -2.0))
	await get_tree().physics_frame
	assert_false(m.sees(g), "behind the cell block wall")
	m._put(E.SPOTS.bunk + Vector3(0, 0.05, 0))
	await get_tree().physics_frame
	assert_false(m.sees(g), "in my own cell I'm just a prisoner asleep")
	var out := []
	m.ended.connect(func(r: String, how: String) -> void: out.append([r, how]))
	m._put(Vector3(-0.4, 0.05, -5.0))
	for i in 46:
		await get_tree().physics_frame
	assert_true(m.lockdown, "seen long enough: the alarm and a lockdown")
	assert_eq(m._g[g].mode, "chase")
	assert_eq(m._gates.size(), 5, "the corridor doors and the yard door seal")
	assert_eq(m.guards.size(), 3 + E.REINFORCEMENTS + (1 if m.twists.has("dog_unit") else 0))
	for i in 90:
		await get_tree().physics_frame
		if not out.is_empty():
			break
	assert_eq(out, [["caught", "grabbed"]], "the guard runs me down")
	m.free()


func test_a_blackout_halves_how_far_guards_see() -> void:
	var m := _match("tunnel", "blackout")
	var g := m.guards[0]
	m._g[g].mode = "shift"
	m._g[g].wait = 9999.0
	g.global_position = Vector3(-0.4, 0.05, 1.5)
	g.rotation.y = 0.0
	m._put(Vector3(-0.4, 0.05, -6.5))
	await get_tree().physics_frame
	assert_true(m.sees(g), "8 m with the lights on")
	m.t = E.BLACKOUT_AT
	await get_tree().physics_frame
	assert_true(m.blackout)
	assert_true(m.venue.blackout)
	assert_false(m.sees(g), "8 m in the dark: too far")
	m._put(Vector3(-0.4, 0.05, -2.0))
	await get_tree().physics_frame
	assert_true(m.sees(g), "close enough even in the dark")
	m.free()


func test_the_laundry_truck_takes_you_unless_the_prison_is_locked_down() -> void:
	for locked in [false, true]:
		var m := _match("laundry")
		_quiet(m)
		var out := []
		m.ended.connect(func(r: String, how: String) -> void: out.append([r, how]))
		await _at(m, "laundry")
		_hold(m, 2.0)
		assert_true(m.hidden)
		assert_false(m.player.visible)
		if locked:
			m._lockdown("test")
			for g in m.guards:
				m._g[g].mode = "shift"
				m._g[g].wait = 9999.0
		assert_eq(m.next_truck(), E.TRUCK_FIRST)
		m.t = E.TRUCK_FIRST - 0.01
		await get_tree().physics_frame
		await get_tree().physics_frame
		assert_eq(out, [["caught", "searched"]] if locked else [["free", "laundry"]])
		m.free()


func test_the_infirmary_with_the_ambulance_and_without() -> void:
	var m := _match("infirmary", "ambulance")
	_quiet(m)
	await _at(m, "bunk")
	_hold(m, 3.0)
	m.sick_t = E.SICK_ESCORT_S
	await get_tree().physics_frame
	assert_true(m.in_infirmary_t >= 0.0, "walked to the infirmary")
	assert_false(EscapeMatch.is_free(m.player.global_position))
	var out := []
	m.ended.connect(func(r: String, how: String) -> void: out.append([r, how]))
	m.t = E.AMBULANCE_AT
	m.in_infirmary_t = E.AMBULANCE_WHEEL_S
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(out, [["free", "infirmary"]], "the 'medics' wheel me out")
	m.free()
	m = _match("infirmary", "blackout")
	_quiet(m)
	await _at(m, "bunk")
	_hold(m, 3.0)
	await _at(m, "infirmary_window")
	assert_eq(m.use_label(), "", "the cutter comes first")
	await _at(m, "infirmary_cabinet")
	_hold(m, 3.0)
	await _at(m, "infirmary_window")
	_hold(m, 8.0)
	await get_tree().physics_frame
	assert_eq(m.result, "free", "out of the window")
	m.free()


func test_the_roof_route_needs_the_key_the_sheet_and_the_hatch() -> void:
	var m := _match("roof")
	_quiet(m)
	var hatch := m.venue.hatch
	await _at(m, "desk")
	_hold(m, 3.0)
	await _at(m, "bunk")
	_hold(m, 4.0)
	assert_eq(m.items, ["key", "sheet"] as Array[String])
	await _at(m, "hatch")
	_hold(m, 2.0)
	await get_tree().process_frame
	assert_false(is_instance_valid(hatch), "the hatch is open")
	m._put(E.SPOTS.roof_edge + Vector3(0, 0.3, 0))
	await get_tree().physics_frame
	assert_eq(m.use_label(), "HOLD", "on the roof at the edge")
	_hold(m, 5.0)
	await get_tree().physics_frame
	assert_eq(m.result, "free")
	m.free()


func test_the_breach_opens_the_fence_and_locks_the_prison_down() -> void:
	var m := _match("roof", "breach")
	_quiet(m)
	var fence := m.venue.breach_body
	var out := []
	m.ended.connect(func(r: String, how: String) -> void: out.append([r, how]))
	m.t = E.BREACH_AT
	await get_tree().physics_frame
	await get_tree().process_frame
	assert_true(m.lockdown)
	assert_false(is_instance_valid(fence))
	assert_eq(out, [], "still inside")
	m._put(Vector3(-13.5, 0.05, 18.0))
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_eq(out, [["free", "breach"]])
	m.free()


func test_bribes_follow_the_rule_shown_before_paying() -> void:
	for kind in ["new_hire", "old_hand"]:
		var m := _match("tunnel", "bribe", 4, kind)
		var g := m.guards[1]
		assert_true(m._g[g].bribed)
		m._lockdown("test")
		assert_eq(m._g[g].mode, "chase" if kind == "old_hand" else "patrol", kind)
		m.free()
	for k in E.BRIBE_TYPES:
		assert_true(str(E.BRIBE_TYPES[k].rule).length() > 10, "AC7: every type has its rule in words")


func test_twists_come_from_the_seed() -> void:
	var seen := {}
	for s in range(1, 13):
		var m := _match("tunnel", "blackout", s)
		assert_between(m.twists.size(), 1, 2)
		for tw in m.twists:
			seen[tw] = true
		if m.twists.has("dog_unit"):
			assert_eq(m.guards.size(), 4, "the dog handler walks too")
		if m.twists.has("lockdown_drill"):
			_quiet(m)
			m.t = m._drill_at
			await get_tree().physics_frame
			assert_eq(m._gates.size(), 5)
			assert_false(m.lockdown, "a drill isn't an alarm")
			m.drill_left = 0.01
			await get_tree().physics_frame
			assert_eq(m._gates.size(), 0)
		m.free()
	assert_eq(seen.size(), 3, "every twist turns up across seeds")
	var a := _match("tunnel", "blackout", 9)
	var b := _match("tunnel", "blackout", 9)
	assert_eq(a.twists, b.twists, "same seed, same night")
	a.free()
	b.free()


func test_the_morning_count_ends_a_slow_night() -> void:
	var m := _match("tunnel")
	_quiet(m)
	var out := []
	m.ended.connect(func(r: String, how: String) -> void: out.append([r, how]))
	m.t = E.MATCH_S
	await get_tree().physics_frame
	assert_eq(out, [["caught", "morning"]])
	m.free()


func test_the_breakout_scene_shows_the_clock_the_checklist_and_holding_use_works() -> void:
	EscapeScene.route_next = "tunnel"
	EscapeScene.approach_next = "blackout"
	EscapeScene.seed_next = 5
	var s: Node = load("res://game/modes/prison/escape.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var m: EscapeMatch = s.game
	_quiet(m)
	assert_true(s.time_label.text.contains("12:00") or s.time_label.text.contains("11:5"), s.time_label.text)
	assert_true(s.checklist.text.contains("▸ " + E.ROUTES.tunnel.steps[0].text), s.checklist.text)
	assert_eq(s.world_id, "", "practice: nothing is sent")
	s.controller.body = null
	m._put(E.SPOTS.parts_crate + Vector3(0, 0.05, 0))
	Input.action_press("ah_interact")
	for i in 100:
		await get_tree().physics_frame
	Input.action_release("ah_interact")
	assert_eq(m.items, ["shim"] as Array[String], "holding USE at the crate")
	await get_tree().process_frame
	assert_true(s.checklist.text.contains("✓ "))
	m._free("tunnel")
	await get_tree().process_frame
	var res: Node = s.find_child("Results", true, false)
	assert_true(res != null)
	assert_true(s.find_child("Keep", true, false) == null, "practice keeps no moment")
	var lines := EscapeScene.summary_lines(m, "caught", "grabbed", false)
	assert_true(lines[1].contains("+10"), lines[1])
	s.queue_free()
	await get_tree().process_frame


func test_the_state_line_says_what_the_prison_is_doing() -> void:
	var m := _match("laundry", "blackout")
	_quiet(m)
	assert_true(EscapeScene.state_line(m).contains("150"), "the next truck")
	m.blackout = true
	assert_true(EscapeScene.state_line(m).contains("half"))
	m._lockdown("test")
	assert_true(EscapeScene.state_line(m).begins_with("LOCKDOWN"))
	m.free()


func test_the_prison_page_plans_a_breakout_with_the_bribe_rule_shown_first() -> void:
	var p := PrisonScreen.new()
	p.world_id = ""
	var opened := []
	p.start_escape = func() -> void: opened.append(true)
	add_child(p)
	await get_tree().process_frame
	assert_true(p.find_child("BribeRule", true, false) == null)
	p.choose("route", "roof")
	p.choose("approach", "bribe")
	p.choose("bribe", "old_hand")
	var rule: Label = p.find_child("BribeRule", true, false)
	assert_true(rule != null and rule.text.contains("reports") and rule.text.contains("1500"), rule.text if rule else "")
	(p.find_child("Breakout", true, false) as Button).pressed.emit()
	assert_eq(opened.size(), 1)
	assert_eq([EscapeScene.route_next, EscapeScene.approach_next, EscapeScene.bribe_next, EscapeScene.world_next], ["roof", "bribe", "old_hand", ""])
	EscapeScene.route_next = "tunnel"
	EscapeScene.approach_next = "blackout"
	EscapeScene.bribe_next = "new_hire"
	p.queue_free()


class FakeEscapeApi:
	var calls: Array = []
	var cooldown := 0
	func sentence_get(_w: String) -> Dictionary:
		return {"ok": true, "data": {"in_jail": true, "minutes": 20, "remaining_s": 900, "fine_to_skip": 1500}}
	func escape_plan(_w: String) -> Dictionary:
		calls.append("plan")
		return {"ok": true, "data": {"in_jail": true, "cooldown_s": cooldown, "security": 1, "routes": [
			{"id": "tunnel", "open": true, "sealed_s": 0}, {"id": "laundry", "open": false, "sealed_s": 0},
			{"id": "infirmary", "open": true, "sealed_s": 50000}, {"id": "roof", "open": true, "sealed_s": 0}]}}
	func escape_start(_w: String, route: String, approach: String, bribe: String) -> Dictionary:
		calls.append("start %s %s %s" % [route, approach, bribe])
		return {"ok": true, "data": {"escape_id": "e1", "seed": 77, "routes_open": ["tunnel", "infirmary", "roof"]}}
	func escape_finish(_w: String, id: String, result: String, how: String) -> Dictionary:
		calls.append("finish %s %s %s" % [id, result, how])
		return {"ok": true, "data": {"result": "caught", "minutes": 30, "remaining_s": 1500}}


func test_a_real_breakout_is_planned_with_the_city_and_reported_back() -> void:
	var p := PrisonScreen.new()
	var fake := FakeEscapeApi.new()
	p.api = fake
	p.world_id = "kalapur"
	var opened := []
	p.start_escape = func() -> void: opened.append(true)
	add_child(p)
	for i in 4:
		await get_tree().process_frame
	assert_eq(fake.calls, ["plan"])
	p.choose("route", "laundry")
	assert_eq((p.find_child("RouteInfo", true, false) as Label).text, "This prison has no such way out.")
	assert_true(p.find_child("BreakoutReal", true, false) == null)
	p.choose("route", "infirmary")
	assert_true((p.find_child("RouteInfo", true, false) as Label).text.begins_with("Sealed"))
	p.choose("route", "roof")
	assert_true(p.find_child("BreakoutReal", true, false) != null, "an open route: the real button")
	p.break_out()
	await get_tree().process_frame
	assert_eq(fake.calls[1], "start roof blackout ")
	assert_eq(opened.size(), 1)
	assert_eq([EscapeScene.world_next, EscapeScene.escape_id_next, EscapeScene.seed_next], ["kalapur", "e1", 77])
	fake.cooldown = 1500
	p.escape_info = fake.escape_plan("").data
	p._show_plan()
	assert_true((p.find_child("RouteInfo", true, false) as Label).text.contains("25 min"))
	p.queue_free()
	# The night itself: the result goes to the city, and its answer is shown.
	var s: Node = load("res://game/modes/prison/escape.tscn").instantiate()
	s.api = fake
	add_child(s)
	await get_tree().process_frame
	assert_false(s.practice)
	s.game._caught("test", "grabbed")
	for i in 3:
		await get_tree().process_frame
	assert_eq(fake.calls.back(), "finish e1 caught grabbed")
	assert_eq((s.find_child("CityLine", true, false) as Label).text, "Your sentence is now 30 minutes.")
	assert_true(EscapeScene.city_line({"result": "free", "stars": 4, "manhunt_s": 1800}).contains("30 minutes"))
	s.queue_free()
	await get_tree().process_frame
