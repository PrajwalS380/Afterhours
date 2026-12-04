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
	func police_calls(_w: String) -> Dictionary:
		var now := Time.get_unix_time_from_system() * 1000.0
		return {"ok": true, "data": {"calls": [{"id": "h1", "kind": "heist", "district": "unknown", "at": now - 240000.0, "priority": 3, "from": "player"},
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
	s.queue_free()
	Settings.set_value("profile", "police_academy", before == true)


func test_officer_lines() -> void:
	var l := PoliceScreen.officer_lines({"rank": 2, "title": "Regular", "academy": true, "why": "life"})
	assert_eq(l[0], "Rank 2: Regular")
	assert_eq(l[1], "Academy: passed")
	assert_eq(l[2], "Make police your active life to go on duty.")
	assert_eq(PoliceScreen.officer_lines({"on_duty": true, "academy": true})[2], "On duty: the radio is on.")
