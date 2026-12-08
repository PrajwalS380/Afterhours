extends "res://tests/test_case.gd"
## The police academy and the police scene (DR-058 AC2, D-1095): each lesson done by its action, a violation is a
## lesson (counted, badge kept), the Police page locks practice calls until the academy is passed, the HUD lines.


func _hold_use(a: PoliceAcademy, frames: int) -> void:
	for i in frames:
		var c := InputCommand.new()
		c.tick = i + 1
		c.buttons = InputCommand.Flag.INTERACT
		a.recruit.apply_command(c, 1.0 / 30.0)
		await get_tree().physics_frame


func _walk_to(a: PoliceAcademy, to: Vector3, until: Callable, frames: int) -> void:
	for i in frames:
		if until.call():
			return
		var d := to - a.recruit.global_position
		var c := InputCommand.new()
		c.tick = 1000 + i
		c.yaw = atan2(-d.x, -d.z)
		c.move = Vector2(0, 1)
		a.recruit.apply_command(c, 1.0 / 30.0)
		await get_tree().physics_frame


func _beside(a: PoliceAcademy, s: PlayerBody) -> void:
	a.recruit.global_position = s.global_position + Vector3(1.0, 0, 0)   # test shortcut: the walk itself isn't tested here
	await get_tree().physics_frame


func test_academy_lessons_in_order_and_a_mistake_keeps_the_badge() -> void:
	var a := PoliceAcademy.new()
	a.with_environment = false
	add_child(a)
	a.setup()
	var passed := []
	a.passed.connect(func() -> void: passed.append(1))
	for i in 5:
		await get_tree().physics_frame
	assert_eq(a.lesson, "taser")
	assert_false(a.target.surrendered, "the first target stands, hands down, until it is tased")
	a.target.stun(PoliceAcademy.TASER.stun_s, a.recruit)
	assert_eq(a.lesson, "cuff", "a taser hit finishes the taser lesson")
	await _beside(a, a.target)
	await _hold_use(a, int(PoliceRules.CUFF_S * 30) + 6)
	assert_true(a.target.cuffed)
	assert_eq(a.lesson, "book")
	await _walk_to(a, PoliceAcademy.STATION, func() -> bool: return a.lesson != "book", 400)
	assert_eq(a.lesson, "rules", "walking the suspect to the van books them")
	assert_true(a.second != null and a.second.surrendered, "the second suspect has their hands up")
	a.second.stun(PoliceAcademy.TASER.stun_s, a.recruit)
	assert_eq(a.mistakes, 1, "tasing someone with their hands up is a mistake")
	assert_true(a.rules.violations.is_empty() and a.rules.badges_taken.is_empty(), "the academy keeps the badge")
	assert_eq(a.lesson, "rules", "and the lesson goes on")
	for i in int(5.5 * 30):
		await get_tree().physics_frame
	assert_true(a.second.surrendered, "a practice suspect puts their hands up again after the stun")
	await _beside(a, a.second)
	await _hold_use(a, int(PoliceRules.CUFF_S * 30) + 6)
	assert_eq(a.lesson, "done")
	assert_eq(passed, [1])
	a.queue_free()


func test_lesson_lines() -> void:
	assert_eq(PoliceAcademy.lesson_count("taser"), "Lesson 1 of 4")
	assert_eq(PoliceAcademy.lesson_count("rules"), "Lesson 4 of 4")
	assert_eq(PoliceAcademy.lesson_count("done"), "")
	for id in PoliceAcademy.LESSONS:
		assert_true(PoliceAcademy.lesson_text(id) != "", id)


func test_compass_and_result_cards() -> void:
	var S := preload("res://game/police/police_scene.gd")
	assert_eq(S.compass(Vector3.ZERO, Vector3(0, 0, -10)), "north")
	assert_eq(S.compass(Vector3.ZERO, Vector3(10, 0, 0)), "east")
	assert_eq(S.compass(Vector3.ZERO, Vector3(-10, 0, 10)), "south-west")
	assert_eq(S.compass(Vector3.ZERO, Vector3(0.2, 0, 0)), "here")
	var ok: Array[String] = S.call_result_lines({"reason": "booked", "seconds": 75, "violations": 0})
	assert_eq(ok[0], "Suspect booked. Good work, officer.")
	assert_eq(ok[1], "Time: 1:15")
	assert_eq(ok[2], "By the book: no violations.")
	var bad: Array[String] = S.call_result_lines({"reason": "escaped", "seconds": 30, "violations": 2})
	assert_eq(bad[0], "The suspect got away.")
	assert_eq(bad[2], "Violations on your record: 2")
	assert_eq(S.academy_result_lines(0, 130.0)[2], "Clean: no mistakes.")
	assert_true(S.academy_result_lines(2, 130.0)[2].begins_with("Mistakes: 2"))


func test_call_hud_lines_follow_the_chase() -> void:
	var S := preload("res://game/police/police_scene.gd")
	var g := PoliceCallMatch.new()
	g.with_environment = false
	g.officers_are_bots = false
	add_child(g)
	g.setup(5)
	var me: PlayerBody = g.officers[0]
	assert_eq(S.call_objective(g, me), "On patrol")
	assert_true(S.call_detail(g, me).begins_with("Radio is quiet"))
	g.call = {"pos": PoliceCallMatch.SHOP, "text": "x", "at": 1.0}
	assert_eq(S.call_objective(g, me), "Stop the suspect: taser or make them give up")
	assert_true(S.call_detail(g, me).begins_with("Suspect: "))
	g.suspect.set_surrender(true)
	assert_eq(S.call_objective(g, me), "Cuff the suspect: hold USE next to them")
	assert_true(S.call_detail(g, me).contains("hands up"))
	g.suspect.cuff(me)
	assert_eq(S.call_objective(g, me), "Walk the suspect to the van")
	assert_true(S.call_detail(g, me).begins_with("Van: "))
	g.queue_free()


func test_police_page_locks_calls_until_the_academy() -> void:
	var before = Settings.get_value("profile", "police_academy")
	Settings.set_value("profile", "police_academy", false)
	var opened := []
	var s := PoliceScreen.new()
	s.start = func(mode: String) -> void: opened.append(mode)
	add_child(s)
	await get_tree().process_frame
	var call_btn := s.find_child("Call", true, false) as Button
	assert_true(call_btn.disabled, "no calls before the academy")
	(s.find_child("Academy", true, false) as Button).pressed.emit()
	assert_eq(opened, ["academy"])
	s.queue_free()
	Settings.set_value("profile", "police_academy", true)
	s = PoliceScreen.new()
	s.start = func(mode: String) -> void: opened.append(mode)
	add_child(s)
	await get_tree().process_frame
	call_btn = s.find_child("Call", true, false) as Button
	assert_false(call_btn.disabled)
	call_btn.pressed.emit()
	assert_eq(opened, ["academy", "call"])
	s.queue_free()
	Settings.set_value("profile", "police_academy", before == true)


func test_the_police_scene_opens_in_both_modes() -> void:
	var S := preload("res://game/police/police_scene.gd")
	for mode in ["academy", "call"]:
		S.mode_next = mode
		var scene: Node3D = load("res://game/police/police.tscn").instantiate()
		add_child(scene)
		for i in 10:
			await get_tree().physics_frame
		assert_eq(scene.get("mode"), mode)
		assert_true((scene.get("objective") as Label).text != "", mode + ": the objective line is shown")
		scene.queue_free()
		await get_tree().process_frame


class FakeApi:
	var status := {"life_active": true, "academy": false, "on_duty": false, "rank": 1, "title": "Rookie", "tools": [],
		"can_go_on_duty": false, "why": "academy"}
	var sent: Array = []
	func police_status(_w: String) -> Dictionary:
		return {"ok": true, "data": status.duplicate()}
	func police_academy_pass(_w: String) -> Dictionary:
		sent.append("academy")
		status.academy = true
		status.can_go_on_duty = true
		status.why = ""
		return {"ok": true, "data": {"ok": true}}
	func police_duty_set(_w: String, on: bool) -> Dictionary:
		sent.append("duty:%s" % on)
		status.on_duty = on
		return {"ok": true, "data": {"ok": true, "on_duty": on}}
	func crime_scene_open(_w: String, id: String) -> Dictionary:
		sent.append("scene:" + id)
		return {"ok": true, "data": {"token": "tk", "weather": "rain", "items": [{"id": "h1", "type": "casing"}, {"id": "h2", "type": "print"}]}}
	func police_calls(_w: String) -> Dictionary:
		var now := Time.get_unix_time_from_system() * 1000.0
		return {"ok": true, "data": {"calls": [{"id": "h1", "kind": "heist", "district": "unknown", "at": now - 240000.0, "priority": 3, "from": "player", "scene": true},
			{"id": "n9", "kind": "fight", "district": "market", "at": now, "priority": 1, "from": "city"}], "on_duty_count": 1}}


func test_police_page_online_reports_the_academy_and_goes_on_duty() -> void:
	var before = Settings.get_value("profile", "police_academy")
	Settings.set_value("profile", "police_academy", true)
	var fake := FakeApi.new()
	var s := PoliceScreen.new()
	s.api = fake
	s.world_id = "kalapur"
	add_child(s)
	for i in 4:
		await get_tree().process_frame
	assert_eq(fake.sent, ["academy"], "an academy passed on this phone is reported to the city")
	var duty := s.find_child("Duty", true, false) as Button
	assert_false(duty.disabled)
	duty.pressed.emit()
	for i in 4:
		await get_tree().process_frame
	assert_eq(fake.sent, ["academy", "duty:true"])
	var radio := s.find_child("Radio", true, false)
	assert_true(radio != null, "on duty: the radio")
	var text := ""
	for l in radio.find_children("*", "Label", true, false):
		text += (l as Label).text + "\n"
	assert_true(text.contains("URGENT · Heist alarm · somewhere in the city · 4 min ago"), text)
	assert_true(text.contains("Fight · Market · just now"), text)
	var opened := []
	s.start = func(mode: String) -> void: opened.append(mode)
	(s.find_child("Scene_h1", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(opened, ["scene"])
	var S := preload("res://game/police/police_scene.gd")
	assert_eq(S.scene_token_next, "tk")
	assert_eq(S.scene_items_next.size(), 2)
	S.scene_token_next = ""
	S.scene_items_next = []
	S.scene_world_next = ""
	s.queue_free()
	Settings.set_value("profile", "police_academy", before == true)


func test_officer_lines() -> void:
	var l := PoliceScreen.officer_lines({"rank": 2, "title": "Regular", "academy": true, "why": "life"})
	assert_eq(l[0], "Rank 2: Regular")
	assert_eq(l[1], "Academy: passed")
	assert_eq(l[2], "Make police your active life to go on duty.")
	assert_eq(PoliceScreen.officer_lines({"on_duty": true, "academy": true})[2], "On duty: the radio is on.")


func _scene(list: Array) -> CrimeSceneRules:
	var g := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	c.shape = box
	g.add_child(c)
	add_child(g)
	g.position = Vector3(0, -0.5, 0)
	var o: PlayerBody = preload("res://game/actors/player.tscn").instantiate()
	add_child(o)
	o.global_position = Vector3(0, 0.1, 0)
	o.give_weapon(preload("res://game/data/weapons/volt_taser.tres"))
	var r := CrimeSceneRules.new()
	add_child(r)
	r.set_physics_process(false)
	r.setup(o, list)
	return r


func _step(r: CrimeSceneRules, cmd: InputCommand, n: int) -> void:
	for i in n:
		cmd.tick += 1
		r.officer.apply_command(cmd, 1.0 / 30.0)
		r.tick(1.0 / 30.0)
		await get_tree().physics_frame


func test_crime_scene_photo_gloves_bag_and_trampling() -> void:
	var r := _scene([{"id": "a", "type": "casing", "pos": Vector3(0, 0, -2)}, {"id": "b", "type": "print", "pos": Vector3(3, 0, 0)},
		{"id": "bad", "type": "x", "pos": Vector3.ZERO}, {"id": "c", "type": "camera", "pos": "nope"}])
	assert_eq(r.items.size(), 2, "only known types with a position")
	var log := []
	r.contaminated.connect(func(id: String, why: String) -> void: log.append(id + ":" + why))
	await get_tree().physics_frame
	# photograph "a": aim down at it from 2 m
	var aim := InputCommand.new()
	aim.buttons = InputCommand.Flag.ADS
	var to := Vector3(0, 0.1, -2) - r.officer.eye_position()
	aim.yaw = atan2(-to.x, -to.z)
	aim.pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await _step(r, aim, int(CrimeSceneRules.PHOTO_S * 30) + 10)
	assert_true(r.item("a").photo, "aimed at from close by: photographed")
	# gloves on, then bag "a" from beside it
	r.set_gloves(true)
	r.officer.global_position = Vector3(0, 0.1, -1.2)
	var use := InputCommand.new()
	use.buttons = InputCommand.Flag.INTERACT
	use.tick = 500
	await _step(r, use, int(CrimeSceneRules.BAG_S.casing * 30) + 6)
	assert_true(r.item("a").bagged)
	assert_eq(CrimeSceneRules.care(r.item("a")), 1.0, "gloves and a photo: full care")
	# sprint across "b", then bag it with gloves off and no photo
	r.set_gloves(false)
	r.officer.global_position = Vector3(1.5, 0.1, 0)
	var run := InputCommand.new()
	run.buttons = InputCommand.Flag.SPRINT
	run.move = Vector2(0, 1)
	run.yaw = -PI / 2.0
	run.tick = 800
	await _step(r, run, 25)
	assert_true(log.has("b:trampled"), str(log))
	r.officer.global_position = Vector3(3, 0.1, 0.8)
	use.tick = 1000
	await _step(r, use, int(CrimeSceneRules.BAG_S.print * 30) + 6)
	assert_true(r.done())
	assert_near(CrimeSceneRules.care(r.item("b")), 1.0 - 0.3 - 0.1 - 0.15, 0.001)
	var rep: Array = r.report()
	assert_eq(rep.size(), 2)
	var S := preload("res://game/police/police_scene.gd")
	var lines: Array[String] = S.scene_result_lines(r, false, {})
	assert_eq(lines[0], "Evidence bagged: 2 of 2")
	assert_eq(lines[1], "Handled with care: 73%")
	assert_true(lines.has("Bagged without gloves: 1"))
	assert_true(lines.has("Run over before bagging: 1"))
	assert_eq(lines[lines.size() - 1], "Practice scene: nothing goes to a case file.")
	assert_eq(S.scene_result_lines(r, true, {"filed": 2})[lines.size() - 1], "Sent to the case file: 2 items.")
	r.officer.queue_free()


func test_practice_scene_places_items_apart_and_opens() -> void:
	var a := CrimeScene.practice_items(7)
	assert_eq(a, CrimeScene.practice_items(7), "the same seed, the same scene")
	assert_true(a.size() >= 5 and a.size() <= 7)
	for i in a.size():
		for j in range(i + 1, a.size()):
			assert_true((a[i].pos as Vector3).distance_to(a[j].pos) >= 1.0, "items are spread out")
	var S := preload("res://game/police/police_scene.gd")
	S.mode_next = "scene"
	var scene: Node3D = load("res://game/police/police.tscn").instantiate()
	add_child(scene)
	for i in 10:
		await get_tree().physics_frame
	assert_true((scene.get("objective") as Label).text.begins_with("Photograph and bag the evidence: 0 of "))
	var gl := scene.find_child("Gloves", true, false) as Button
	assert_eq(gl.text, "GLOVES: OFF")
	gl.pressed.emit()
	assert_eq(gl.text, "GLOVES: ON")
	scene.queue_free()
	await get_tree().process_frame


func test_police_state_round_trip_onto_the_phone() -> void:
	var g := PoliceCallMatch.new()
	g.with_environment = false
	g.human_seats = 2
	add_child(g)
	g.setup(3)
	assert_eq(g.brain_of.size(), 1, "two people: only the suspect is a bot")
	assert_eq(g.kinds(), ["police", "police", "suspect"])
	g.call = {"pos": PoliceCallMatch.SHOP, "text": "Robbery at the terminal kiosk. Suspect on foot.", "at": 6.0}
	g.stage = "flee"
	g.rules.progress[g.officers[1]] = {"suspect": g.suspect, "s": 1.2}
	var ev: Dictionary = preload("res://game/net/server_match.gd").police_state(g)
	ev.merge({"type": "join", "seat": 1, "seed": 3, "names": ["A", "B", "Suspect"], "avatars": ["", "", ""], "teams": g.teams(),
		"kinds": g.kinds(), "tick": 10, "mode": "police"}, true)
	var c := PoliceClientMatch.new()
	c.with_environment = false
	add_child(c)
	c._on_join(ev)
	assert_true(c.joined_ok)
	assert_eq(c.suspect, c.bodies[2])
	assert_eq(c.stage, "flee")
	assert_eq(str(c.call.text), "Robbery at the terminal kiosk. Suspect on foot.")
	assert_near(float(c.police.progress[c.me].s), 1.2, 0.001)
	var S := preload("res://game/police/police_scene.gd")
	assert_true(S.call_detail(c, c.me).contains("Cuffing 60%"), S.call_detail(c, c.me))
	c.apply_police_state({"stage": "nonsense", "progress": {"x": 1, 9: 1}, "call": ""})
	assert_eq(c.stage, "flee", "unknown stages are ignored")
	assert_true(c.police.progress.is_empty(), "odd seats are ignored")
	assert_eq(S.call_objective(c, c.me), "On patrol")
	g.hand_to_bot(g.officers[0])
	assert_eq(g.brain_of.size(), 2, "a person who left gets a bot partner")
	c.queue_free()
	g.queue_free()
