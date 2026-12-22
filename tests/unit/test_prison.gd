extends "res://tests/test_case.gd"
## The prison (DR-061 part 1, D-1117): workshop jobs that cut time (never past 30 %), library lessons, tokens,
## guard searches and solitary, yard fights and contacts, the gate, the scene's panels and the phone page.

const C := preload("res://game/modes/prison/prison_config.gd")
const SceneScript := preload("res://game/modes/prison/prison_scene.gd")


class FakeApi:
	var paid := false
	func sentence_get(_w: String) -> Dictionary:
		return {"ok": true, "data": {"in_jail": not paid, "minutes": 20, "remaining_s": 754, "fine_to_skip": 1500}}
	func fine_pay(_w: String) -> Dictionary:
		paid = true
		return {"ok": true, "data": {"ok": true, "paid": 1500}}
	func escape_plan(_w: String) -> Dictionary:
		return {"ok": false, "error": "offline"}


## Builds every unit of the job in hand, the right part each time.
func _build_all(d: PrisonDay) -> String:
	var r := ""
	while not d.job.is_empty() and d.job.state == "build":
		r = d.pick(d.job_wants())
	return r


func test_a_workshop_job_cuts_time_but_never_past_30_percent() -> void:
	var d := PrisonDay.new()
	d.setup(5, 20)
	assert_eq(d.work_off_left(), 6, "30 % of 20 minutes")
	assert_true(d.start_job("radio"))
	assert_false(d.start_job("fan"), "one job at a time")
	var first := d.job_wants()
	var wrong := "dial" if first != "dial" else "board"
	assert_eq(d.pick(wrong), "wrong")
	assert_eq(d.job.step, 0, "a wrong part starts the unit again")
	d.tick(20.0)
	assert_eq(_build_all(d), "inspect", "built fast: the foreman checks until the job's minimum time")
	assert_eq(d.tokens, 2)
	d.tick(C.JOB_MIN_S)
	assert_true(d.job.is_empty())
	assert_eq(d.tokens, 2 + C.JOB_TOKENS)
	assert_eq(d.worked_off_min, 3)
	assert_near(d.left_s, 20 * 60.0 - 80.0 - 180.0, 0.01)
	for i in 2:
		d.start_job("fan")
		d.tick(C.JOB_MIN_S)
		_build_all(d)
	assert_eq(d.worked_off_min, 6, "the 30 % cap")
	assert_eq(d.stats.jobs, 3)
	assert_eq(d.stats.minutes_off, 6)


func test_too_many_mistakes_or_too_slow_loses_the_job() -> void:
	var d := PrisonDay.new()
	d.setup(9, 20)
	d.start_job("fan")
	var wrong := "blade" if d.job_wants() != "blade" else "motor"
	for i in C.MISTAKE_LIMIT:
		assert_eq(d.pick(wrong), "wrong")
	assert_eq(d.pick(wrong), "sent_back")
	assert_true(d.job.is_empty())
	d.start_job("fan")
	d.tick(C.JOB_MAX_S + 1.0)
	assert_true(d.job.is_empty(), "walked off: the job is taken back")
	assert_eq(d.worked_off_min, 0)


func test_lessons_need_reading_and_right_answers() -> void:
	var d := PrisonDay.new()
	d.setup(3, 20)
	assert_true(d.start_lesson("law_basics"))
	assert_eq(d.lesson_next(), "page")
	assert_eq(d.lesson_next(), "page")
	assert_eq(d.lesson_next(), "quiz")
	assert_eq(d.lesson_answer(0), "wrong", "a warrant needs evidence")
	assert_eq(d.lesson.page, 0, "read it again")
	for i in 3:
		d.lesson_next()
	assert_eq(d.lesson_answer(2), "right")
	assert_eq(d.lesson_answer(0), "wait", "answered too fast: read it properly")
	d.tick(C.LESSON_MIN_S)
	assert_eq(d.lesson_answer(0), "learned")
	assert_eq(d.skills, ["law_basics"] as Array[String])
	assert_false(d.start_lesson("law_basics"), "learned already")
	for id in C.LESSONS:
		assert_eq(PrisonDay.lesson_pages(id).size(), 3)
		assert_eq(PrisonDay.lesson_quiz(id).size(), 2)


func test_tokens_buy_goods_and_searches_find_contraband() -> void:
	var d := PrisonDay.new()
	d.setup(1, 20)
	assert_false(d.buy("shim"), "6 tokens; I have 2")
	assert_true(d.buy("tea"))
	assert_false(d.has_contraband(), "tea is allowed")
	assert_eq(d.search(), [], "nothing to find")
	d.tokens = 10
	assert_true(d.buy("phone_card"))
	assert_true(d.has_contraband())
	var found := []
	for i in 20:
		found = d.search()
		if not found.is_empty():
			break
	assert_eq(found, ["phone_card"])
	assert_false(d.has_contraband())
	assert_true(d.in_solitary())
	assert_near(d.left_s, 20 * 60.0 + C.SOLITARY_MINUTES * 60.0, 0.01)
	assert_false(d.start_job("radio"), "no work from solitary")
	d.tick(C.SOLITARY_S)
	assert_false(d.in_solitary())
	assert_true(d.drink_tea())
	assert_false(d.drink_tea())


func test_respect_opens_three_contacts() -> void:
	var d := PrisonDay.new()
	d.setup(2, 20)
	d.yard_result(true)
	assert_eq(d.respect, 10)
	d.yard_result(false)
	assert_eq(d.respect, 7)
	for i in 6:
		d.yard_result(true)
	assert_eq(d.contacts, ["bhola", "tara", "ledger"] as Array[String], "AC7: three contacts")
	assert_eq(PrisonDay.contact("tara").name, "Tara Kale")
	assert_eq(d.stats.wins, 7)


func test_a_prisoner_bot_works_and_walks_out_on_time() -> void:
	# The story's bot check: a 10-minute sentence, a job each time the workshop can still cut time, then the gate.
	var d := PrisonDay.new()
	d.setup(4, 10)
	var t := 0.0
	while not d.can_leave() and t < 3600.0:
		if d.job.is_empty() and d.work_off_left() > 0:
			d.start_job("lock")
		if not d.job.is_empty() and d.job.state == "build" and d.job.t > 30.0:
			_build_all(d)
		d.tick(1.0)
		t += 1.0
	assert_true(d.can_leave())
	assert_eq(d.worked_off_min, 3)
	assert_true(t <= 10 * 60.0 - 3 * 60.0 + 1.0, "the work came off the clock: %.0f s" % t)


func _game() -> PrisonMatch:
	var g := PrisonMatch.new()
	g.with_environment = false
	add_child(g)
	g.setup(7, 20)
	return g


func test_the_yard_ring_fight_and_hits_outside_it() -> void:
	var g := _game()
	assert_eq(g.guards.size(), 3)
	assert_true(g.inmates.size() >= 8)
	assert_true(g.bodies.all(func(b: PlayerBody) -> bool: return b.current_weapon() == null), "AC4: no weapons inside")
	var guard_at := g.guards[0].global_position
	g.player.global_position = C.STATIONS.yard + Vector3(0, 0.05, -1.0)
	for i in 30:
		await get_tree().physics_frame
	assert_true(g.bout, "stepping into the ring starts a fight")
	assert_true(g.guards[0].global_position.distance_to(guard_at) > 0.5, "the guards walk their rounds")
	g.challenger.melee.knocked_out.emit(g.player)
	assert_eq(g.day.respect, C.RESPECT_WIN)
	for i in int(C.YARD_KO_RESET_S * 30) + 5:
		await get_tree().physics_frame
	assert_false(g.bout)
	# A punch at an inmate in the corridor: the guards take me to solitary.
	g.player.global_position = Vector3(0, 0.05, -2.0)
	g.player.melee.landed.emit(g.inmates[0], "light", false, 5.0)
	assert_true(g.day.in_solitary())
	await get_tree().physics_frame
	assert_true(g.player.global_position.distance_to(PrisonVenue.SOLITARY) < 2.0)
	assert_eq(g.station(), "", "no places from solitary")
	g.day.solitary_left = 0.01
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_true(g.player.global_position.distance_to(PrisonVenue.SOLITARY) > 5.0, "back to the block")
	g.free()


func test_the_gate_opens_only_when_time_is_served() -> void:
	var g := _game()
	var out := []
	g.walked_out.connect(func() -> void: out.append(true))
	g.player.global_position = C.STATIONS.gate + Vector3(0, 0.05, 0)
	await get_tree().physics_frame
	assert_eq(g.station(), "gate")
	assert_false(g.walk_out())
	g.day.left_s = 0.0
	assert_true(g.walk_out())
	assert_eq(out, [true])
	assert_false(g.walk_out(), "once")
	for id in C.STATIONS:
		assert_eq(PrisonVenue.station_at(C.STATIONS[id]), id)
	g.free()


func test_scene_panels_work_the_places() -> void:
	SceneScript.seed_next = 3
	var s: Node3D = load("res://game/modes/prison/prison.tscn").instantiate()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(s.practice, "practice")
	assert_true((s.time_label as Label).text.begins_with("Time left 1"), (s.time_label as Label).text)
	var p: PlayerBody = s.player
	p.global_position = C.STATIONS.workshop + Vector3(0, 0.05, 0)
	await get_tree().physics_frame
	await get_tree().process_frame
	assert_eq(SceneScript.use_label(s.game.station(), false), "WORK")
	s.use()
	var job := s.find_child("Job_radio", true, false) as Button
	assert_true(job != null, "the workshop panel lists the jobs")
	job.pressed.emit()
	var d: PrisonDay = s.game.day
	var part := s.find_child("Part_" + d.job_wants(), true, false) as Button
	part.pressed.emit()
	assert_eq(d.job.step, 1, "a part button puts the part in")
	assert_true(SceneScript.live_line(d).begins_with("Unit 1 of 6"), SceneScript.live_line(d))
	p.global_position = C.STATIONS.yard + Vector3(0, 0.05, 2.0)
	await get_tree().physics_frame
	await get_tree().process_frame
	assert_true(s.panel == null, "walking away closes the panel")
	d.tokens = 4
	assert_true(d.buy("phone_card"), "buy %d %s" % [d.tokens, d.in_solitary()])
	assert_true(SceneScript.stats_line(d).contains("carrying contraband"), SceneScript.stats_line(d))
	d.stats.jobs = 2
	d.stats.minutes_off = 6
	d.contacts.append("bhola")
	var lines := SceneScript.summary_lines(d, true)
	assert_true(lines.has("Jobs done: 2 (6 minutes off)"), str(lines))
	assert_true(lines.has("Contacts with work for you: Bhola"), str(lines))
	assert_eq(lines[-1], "A practice stay: nothing is saved.")
	s.free()


func test_phone_page_serves_the_city_sentence_or_pays_the_fine() -> void:
	var page := PrisonScreen.new()
	page.world_id = "kalapur"
	page.api = FakeApi.new()
	var opened := []
	page.start_scene = func() -> void: opened.append([SceneScript.minutes_next, SceneScript.left_next])
	add_child(page)
	await get_tree().process_frame
	assert_eq((page.find_child("Status", true, false) as Label).text, "20-minute sentence: 12:34 left. It counts down even while you're away.")
	(page.find_child("Serve", true, false) as Button).pressed.emit()
	assert_eq(opened, [[20, 754.0]])
	(page.find_child("Fine", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq((page.find_child("Status", true, false) as Label).text, "No sentence. You're free.")
	assert_true(page.find_child("Practice", true, false) != null)
	SceneScript.minutes_next = 0
	SceneScript.left_next = -1.0
	page.free()


class FakePrisonApi:
	var calls: Array = []
	var finish_fails := 1
	func prison_state(_w: String) -> Dictionary:
		calls.append("state")
		return {"ok": true, "data": {"in_jail": true, "minutes": 30, "remaining_s": 1500, "work_off_left_min": 6, "tokens": 5,
			"respect": 20, "contacts": ["bhola"], "skills": ["law_basics"], "carrying": {"tea": 1}}}
	func prison_job_start(_w: String, kind: String) -> Dictionary:
		calls.append("job_start " + kind)
		return {"ok": true, "data": {"job_id": "j1"}}
	func prison_job_finish(_w: String, id: String) -> Dictionary:
		calls.append("job_finish " + id)
		if finish_fails > 0:
			finish_fails -= 1
			return {"ok": false, "error": "The foreman hasn't checked it yet."}
		return {"ok": true, "data": {"minutes_off": 3, "remaining_s": 1200, "tokens": 8, "respect": 21, "contacts": ["bhola"]}}
	func prison_yard(_w: String, won: bool) -> Dictionary:
		calls.append("yard %s" % won)
		return {"ok": true, "data": {"respect": 31, "tokens": 9, "contacts": ["bhola"]}}
	func prison_caught(_w: String, reason: String) -> Dictionary:
		calls.append("caught " + reason)
		return {"ok": true, "data": {"remaining_s": 1320, "carrying": {"tea": 1}}}
	func prison_buy(_w: String, item: String) -> Dictionary:
		calls.append("buy " + item)
		return {"ok": false, "error": "Not enough tokens."}


func test_a_real_stay_takes_the_citys_record_as_the_truth() -> void:
	var d := PrisonDay.new()
	d.setup(5, 30, -1.0, false)
	var sync := PrisonSync.new()
	add_child(sync)
	var api := FakePrisonApi.new()
	sync.api = api
	sync.attach(d, "kalapur")
	assert_true(await sync.load_state())
	assert_eq([d.sentence_minutes, d.left_s, d.worked_off_min, d.tokens, d.respect], [30, 1500.0, 3, 5, 20])
	assert_eq(d.contacts, ["bhola"] as Array[String])
	assert_eq(d.skills, ["law_basics"] as Array[String])
	assert_eq(d.carrying, {"tea": 1})
	d.start_job("radio")
	await get_tree().process_frame
	d.tick(C.JOB_MIN_S)
	_build_all(d)
	for i in 100:   # the first hand-in is early on the server's clock: it tries again after 3 s
		await get_tree().physics_frame
	assert_eq(api.calls.slice(0, 4), ["state", "job_start radio", "job_finish j1", "job_finish j1"])
	assert_eq([d.left_s, d.tokens, d.respect], [1200.0, 8, 21], "the city's numbers")
	d.yard_result(true)
	d.buy("tea")
	d.punish_fight()
	for i in 3:
		await get_tree().process_frame
	assert_true(api.calls.has("yard true"))
	assert_true(api.calls.has("caught fight"))
	assert_eq(d.respect, 31)
	assert_eq(d.left_s, 1320.0)
	assert_eq(sync.errors, 1, "the refused trade is reported")
	sync.free()


func test_walking_out_offers_the_memory_book_moment() -> void:
	var old = Settings.get_value("memory", "moments")
	Settings.set_value("memory", "moments", [])
	var d := PrisonDay.new()
	d.setup(1, 20)
	d.stats.wins = 2
	d.contacts.append("tara")
	assert_eq(SceneScript.moment_text(d), "20 minutes inside. Out through the gate into the rain. The yard remembers 2 wins. Tara Kale has work for you.")
	MemoryMoments.add("prison", "Out of Kalapur Central", SceneScript.moment_text(d), 100)
	assert_eq(MemoryMoments.all().size(), 1)
	assert_eq(MemoryMoments.all()[0].title, "Out of Kalapur Central")
	Settings.set_value("memory", "moments", old if old is Array else [])


## D-1582: the yard's benches and weights leave the stations, the fighting circle and the block's door free.
func test_the_yard_kit_blocks_nothing() -> void:
	for id in PrisonVenue.YARD_KIT:
		var at: Vector3 = PrisonVenue.YARD_KIT[id]
		assert_true(PrisonVenue.in_yard(at), "%s stands in the yard" % id)
		for st in PrisonVenue.C.STATIONS:
			var room: float = PrisonVenue.C.YARD_RING_R if st == "yard" else PrisonVenue.C.STATION_R
			assert_true(at.distance_to(PrisonVenue.C.STATIONS[st]) > room + 1.2, "%s leaves %s free" % [id, st])
		assert_true(at.distance_to(Vector3(0, 0, PrisonVenue.C.BLOCK_Z1)) > 4.0, "the door is free")
