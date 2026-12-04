extends "res://tests/test_case.gd"
## The heist on the game server (DR-055, D-1091): the phone gets a public layout (no guard rounds, camera cycles or
## twists) that builds the very same building, the server's state lands on the phone's mirror, the police are
## pooled bodies the alarm wakes, and the board books a server for the crew.

const HeistScene := preload("res://game/modes/heist/heist_scene.gd")


class FakeApi:
	var booked := []
	func heist_targets(_w: String) -> Dictionary:
		return {"ok": true, "data": {"targets": [
			{"target": "museum", "name": "City Museum", "security": 1, "ready": true, "vault": "combination", "entries": 2},
			{"target": "cargo_ship", "name": "Cargo ship", "security": 1, "ready": false, "cooldown_until": 9e12, "vault": "keycard", "entries": 1}]}}
	func heist_play(w: String, t: String) -> Dictionary:
		booked.append([w, t])
		return {"ok": true, "data": {"match": {"host": "127.0.0.1", "port": 7777, "token": "x"}}}
	func heist_scout_board(_w: String, _t: String) -> Dictionary:
		return {"ok": false, "error": "offline"}


func test_public_layout_hides_the_secrets_and_builds_the_same_building() -> void:
	for idx in [0, 1, 2, 3]:
		var h := HeistLayout.practice(idx)
		var d := h.public_dict()
		var p := HeistLayout.from_dict(JSON.parse_string(JSON.stringify(d)))
		assert_true(p != null, "the phone can read it back")
		assert_eq(p.guards, [], "no guard rounds")
		assert_eq(p.twists, [], "no twists (AC4)")
		assert_eq(p.cameras.size(), h.cameras.size(), "camera spots, for the props")
		for c in p.cameras:
			assert_eq([c.on, c.off, c.always], [1, 0, false], "no camera cycles")
		var a := HeistBuilding.new()
		var b := HeistBuilding.new()
		assert_true(a.place(h) and b.place(p))
		assert_eq(a.cells, b.cells, "same rooms in the same places")
		assert_eq(a.door_units, b.door_units)
		assert_eq(a.exits, b.exits)
		a.free()
		b.free()


func test_server_state_lands_on_the_phone_mirror_and_police_are_pooled() -> void:
	var g := HeistMatch.new()
	g.with_environment = false
	g.pooled = true
	g.humans = 2
	add_child(g)
	assert_true(g.setup(HeistLayout.practice(1), 5))
	var h := g.layout
	var police := g.bodies.filter(func(b: PlayerBody) -> bool: return b.get_meta("heist_kind") == "police")
	assert_eq(police.size(), 4, "a crew heist pools four officers")
	assert_eq(g.bodies.size(), 3 + h.guards.size() + 4, "crew, guards, then police: the body list never changes")
	assert_true(police.all(func(b: PlayerBody) -> bool: return b.extracted), "parked until the alarm")
	assert_false(g.crew[0].display_name.ends_with("(bot)"))
	assert_false(g.crew[1].display_name.ends_with("(bot)"), "two people in the crew")
	assert_true(g.crew[2].display_name.ends_with("(bot)"))
	g.rules.keys.vault = true
	g.rules.raise_alarm("test")
	g.rules.carrying[g.crew[1]] = true
	g.rules.progress[g.crew[0]] = {"id": "vault", "s": 0.5, "need": 1.0}
	g.building.open_door("vault")
	g.rules.spawn_police.call(4)
	assert_true(police.all(func(b: PlayerBody) -> bool: return not b.extracted), "the alarm wakes the pool")
	var ev := ServerMatch.heist_state(g)
	assert_false(ev.has("guards"))
	ev.merge({"type": "join", "seed": 5, "seat": 1, "names": g.bodies.map(func(b: PlayerBody) -> String: return b.display_name),
		"avatars": [], "teams": g.teams(), "kinds": g.kinds(), "tick": 0, "mode": "heist", "layout": h.public_dict(),
		"entry": g.building.getaway_entry, "police_after": 30.0}, true)
	var c := HeistClientMatch.new()
	c.with_environment = false
	add_child(c)
	c._on_join(ev)
	assert_true(c.joined_ok)
	assert_eq(c.bodies.size(), g.bodies.size())
	assert_eq(c.heist.crew.size(), 3)
	assert_true(c.heist.alarm)
	assert_true(c.heist.keys.vault)
	assert_true(c.building.is_open("vault"), "the open door is open on the phone too")
	assert_true(c.heist.carrying.has(c.me), "seat 1 carries a bag")
	assert_near(c.me.carry_slow, HeistConfig.BAG_SLOW, 0.001, "the same slow as the server, for prediction")
	assert_true(c.heist.progress.has(c.bodies[0]))
	assert_true(HeistScene.status_line(c.heist, c.me).begins_with("ALARM · police in"))
	assert_eq(HeistScene.objective_line(c.heist, c.me), "Get the bag to the getaway car")
	assert_eq(c.heist.layout.guards, [], "the phone never learns the rounds")
	c.apply_heist_state({"alarm": true, "police_came": true, "secured": 2, "open": ["nope", 3], "disguised": [99, -1, "x"],
		"progress": {"0": "bad"}, "keys": "odd"})
	assert_true(c.heist.police_came)
	assert_eq(c.heist.secured, 2)
	assert_eq(c.heist.disguised, {}, "odd seats are ignored")
	assert_false(c.heist.keys.vault)
	c.queue_free()
	g.queue_free()
	await get_tree().process_frame


func test_board_opens_the_plan_board_for_a_ready_target() -> void:
	var s := HeistTargetsScreen.new()
	s.api = FakeApi.new()
	s.world_id = "kalapur"
	s.now_ms = func() -> int: return 1000
	var made := []
	s.make_plan = func(id: String) -> HeistPlanScreen:
		made.append(id)
		var ps := HeistPlanScreen.new()
		ps.target = id
		return ps
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(s.find_child("Target_cargo_ship", true, false).find_child("Plan", true, false) == null, "a cooling target can't be planned")
	var plan: Button = s.find_child("Target_museum", true, false).find_child("Plan", true, false)
	assert_true(plan != null)
	s.plan_screen = null
	# The plan board asks the API for the board; this fake has none, so stop it before it renders.
	plan.pressed.emit()
	assert_eq(made, ["museum"])
	assert_true(s.plan_screen != null and s.plan_screen.world_id == "kalapur")
	s.queue_free()
	await get_tree().process_frame


func test_practice_board_has_no_real_play() -> void:
	var s := HeistTargetsScreen.new()
	s.world_id = ""
	var scouted := []
	s.start_scout = func(t: String) -> void: scouted.append(t)
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(s.find_child("Plan", true, false) == null, "no World: practice only")
	(s.find_child("Target_museum", true, false).find_child("Practice_scout", true, false) as Button).pressed.emit()
	assert_eq(scouted, ["museum"])
	s.queue_free()


func test_online_result_says_the_city_pays() -> void:
	var lines := HeistScene.result_lines({"reason": "escaped", "ok": true, "bags": 3, "bags_total": 4, "path": "quiet", "seconds": 400}, false)
	assert_true(lines.has("The city pays your crew's take. Check your crew's bank."))
	assert_false(lines.any(func(l: String) -> bool: return l.begins_with("Practice run")))
