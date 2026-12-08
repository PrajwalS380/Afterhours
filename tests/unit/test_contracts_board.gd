extends "res://tests/test_case.gd"
## The contracts board (DR-051 AC1–AC3).


class FakeApi:
	var done := 2
	var started := ""

	func night_contracts(_w: String) -> Dictionary:
		return {"ok": true, "data": {"done_today": done, "crew_job_pay": 1600, "contracts": [
			{"id": "k_4_0", "kind": "recon", "district": "old_port", "pay": 400, "minutes": 5, "risk": "low", "lives": ["reporter", "police"]},
			{"id": "k_4_1", "kind": "escort", "district": "docks", "pay": 400, "minutes": 6, "risk": "high", "lives": ["crew_shooter", "police"]},
			{"id": "k_4_2", "kind": "delivery", "district": "market", "pay": 400, "minutes": 5, "risk": "medium", "lives": ["crew_shooter"]}]}}

	func night_contract_start(_w: String, id: String) -> Dictionary:
		started = id
		return {"ok": true, "data": {"token": "tok-123", "contract": {"id": id, "kind": "escort", "pay": 400, "minutes": 6}}}


func test_board_shows_the_servers_contracts_and_starts_in_one_tap() -> void:
	var old_life = Settings.get_value("profile", "life")
	Settings.set_value("profile", "life", "police")
	var api := FakeApi.new()
	var s := ContractsScreen.new()
	s.api = api
	s.world_id = "kalapur"
	var opened := []
	s.start_scene = func(c: Dictionary) -> void: opened.append(c)
	add_child(s)
	await get_tree().process_frame
	var card := s.find_child("Contract_k_4_1", true, false)
	assert_true(card != null, "one card per contract")
	assert_eq(s.find_children("Contract_*", "", true, false).size(), 3)
	assert_eq((card.find_child("Where", true, false) as Label).text, "Docks · up to 6 min")
	assert_eq((card.find_child("Risk", true, false) as Label).text, "High risk")
	assert_eq((card.find_child("Pay", true, false) as Label).text, "Pay 400")
	assert_eq((card.find_child("Fit", true, false) as Label).text, "Good for: Crew shooter, Police")
	assert_eq((s.find_child("CrewJobPay", true, false) as Label).text, "Crew jobs pay up to 1600.")
	assert_true(s.find_child("HalfPay", true, false) == null)
	(card.find_child("Start", true, false) as Button).pressed.emit()
	await get_tree().process_frame
	assert_eq(api.started, "k_4_1")
	assert_eq(opened.size(), 1)
	assert_eq(opened[0].token, "tok-123")
	var scene: GDScript = load("res://game/modes/contracts/contract_scene.gd")
	assert_eq(scene.get("kind_next"), "escort")
	scene.set("contract_next", {})
	s.queue_free()
	Settings.set_value("profile", "life", old_life)


func test_half_pay_notice_after_six() -> void:
	var api := FakeApi.new()
	api.done = 6
	var s := ContractsScreen.new()
	s.api = api
	s.world_id = "kalapur"
	add_child(s)
	await get_tree().process_frame
	assert_true(s.find_child("HalfPay", true, false) != null)
	s.queue_free()


func test_no_world_no_board() -> void:
	var s := ContractsScreen.new()
	s.api = FakeApi.new()
	s.world_id = ""
	var old = Settings.get_value("profile", "world_id")
	Settings.set_value("profile", "world_id", null)
	add_child(s)
	await get_tree().process_frame
	assert_eq((s.find_child("Message", true, false) as Label).text, "Join a World to take contracts.")
	s.queue_free()
	Settings.set_value("profile", "world_id", old)


class FakeOnlineApi extends FakeApi:
	var plays := 0
	var free_after := 1               ## queued this many times, then a server
	var token_asked := ""

	func night_contract_play(_w: String, token: String) -> Dictionary:
		plays += 1
		token_asked = token
		if plays <= free_after:
			return {"ok": true, "data": {"queued": true}}
		return {"ok": true, "data": {"match": {"host": "dev.example", "port": 7777, "token": "gs1", "cert": "", "ticket": "t", "mode": "contract", "kind": "escort"}}}


func test_start_books_a_game_server_and_plays_online() -> void:
	var api := FakeOnlineApi.new()
	var s := ContractsScreen.new()
	s.api = api
	s.world_id = "kalapur"
	var joined := []
	s.join_match = func(info: Dictionary) -> String:
		joined.append(info)
		return ""
	var opened := []
	s.start_scene = func(c: Dictionary) -> void: opened.append(c)
	add_child(s)
	await get_tree().process_frame
	await s.start({"id": "k_4_1"})
	assert_eq(api.token_asked, "tok-123", "books with the run token from night_contract_start")
	assert_eq(api.plays, 2, "asked again while queued")
	assert_eq(joined.size(), 1)
	assert_eq(joined[0].token, "gs1")
	assert_eq(opened.size(), 1)
	var scene: GDScript = load("res://game/modes/contracts/contract_scene.gd")
	assert_true(scene.get("online_next"), "the contract opens online")
	scene.set("online_next", false)
	scene.set("contract_next", {})
	s.queue_free()


func test_no_free_server_means_a_practice_run_and_says_so() -> void:
	var api := FakeOnlineApi.new()
	api.free_after = 1000
	var s := ContractsScreen.new()
	s.api = api
	s.world_id = "kalapur"
	s.play_wait_s = 0.0
	var opened := []
	s.start_scene = func(c: Dictionary) -> void: opened.append(c)
	add_child(s)
	await get_tree().process_frame
	await s.start({"id": "k_4_1"})
	assert_eq(opened.size(), 1, "still playable")
	var scene: GDScript = load("res://game/modes/contracts/contract_scene.gd")
	assert_false(scene.get("online_next"))
	assert_eq((s.find_child("Message", true, false) as Label).text, "No city server is free right now: this one is a practice run (no pay).")
	scene.set("contract_next", {})
	s.queue_free()


func test_result_card_says_where_the_pay_comes_from() -> void:
	var scene: GDScript = load("res://game/modes/contracts/contract_scene.gd")
	var c := {"pay": 400}
	assert_eq(scene.result_lines({"ok": true, "seconds": 75}, c, true)[2], "Pay 400 goes to your account. The city server checks the run first.")
	assert_eq(scene.result_lines({"ok": false, "seconds": 75}, c, true)[2], "No pay this time. You can start it again from the board.")
	assert_eq(scene.result_lines({"ok": true, "seconds": 75}, c)[2], "Practice run: pay 400 is only added when contracts run online.")


class FakeLastRunApi extends FakeApi:
	func night_lastrun(_w: String) -> Dictionary:
		return {"ok": true, "data": {"night": 4, "active": true, "now": 1000, "siren_at": 1000 + 200000,
			"caches": [{"id": "a", "taken": true}, {"id": "b", "taken": true}, {"id": "c", "taken": false}],
			"crew": {"opened": 2, "max": 2}, "key": {"have": false}, "courier": {"stopped": false}}}


func test_last_run_card_shows_caches_crew_limit_key_and_siren() -> void:
	var s := ContractsScreen.new()
	s.api = FakeLastRunApi.new()
	s.world_id = "kalapur"
	var opened := []
	s.start_last_run = func() -> void: opened.append(true)
	add_child(s)
	await get_tree().process_frame
	var card := s.find_child("LastRun", true, false)
	assert_true(card != null, "the Last Run card from 3:00")
	var lines: Array = card.find_children("Line*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_eq(lines, ["3 caches out, 1 still closed", "Your crew: 2/2 taken (no more tonight)",
		"No key yet: take the key contract below", "Siren in 3:20"])
	(card.find_child("GoLastRun", true, false) as Button).pressed.emit()
	assert_eq(opened.size(), 1)
	var scene: GDScript = load("res://game/modes/last_run/last_run_scene.gd")
	assert_false(scene.get("key_next"), "no key: the run says so")
	scene.set("key_next", true)
	s.queue_free()


func test_key_contract_says_what_it_pays() -> void:
	var s := ContractsScreen.new()
	s.api = FakeApi.new()
	var card: Control = s._card({"id": "k_4_key", "kind": "recover", "district": "docks", "pay": 0, "minutes": 5, "risk": "medium",
		"lives": ["police"], "key": true}, "")
	assert_eq((card.find_child("Pay", true, false) as Label).text, "Pays a cache key")
	card.free()
	s.free()


class FakeLastRunOnlineApi extends FakeLastRunApi:
	var asked := 0

	func night_lastrun_play(_w: String) -> Dictionary:
		asked += 1
		return {"ok": true, "data": {"match": {"host": "dev.example", "port": 7777, "token": "gs2", "cert": "", "ticket": "t", "mode": "last_run"}}}


func test_last_run_books_a_game_server() -> void:
	var api := FakeLastRunOnlineApi.new()
	var s := ContractsScreen.new()
	s.api = api
	s.world_id = "kalapur"
	var joined := []
	s.join_match = func(info: Dictionary) -> String:
		joined.append(info)
		return ""
	var opened := []
	s.start_last_run = func() -> void: opened.append(true)
	add_child(s)
	await get_tree().process_frame
	await s._go_last_run()
	assert_eq(api.asked, 1)
	assert_eq(joined[0].mode, "last_run")
	assert_eq(opened.size(), 1)
	var scene: GDScript = load("res://game/modes/last_run/last_run_scene.gd")
	assert_true(scene.get("online_next"), "the Last Run opens online")
	scene.set("online_next", false)
	scene.set("key_next", true)
	var lines: Array[String] = scene.result_lines({"reason": "siren", "caches": 1, "paid": 1650, "courier_stopped": true}, false)
	assert_eq(lines[3], "Caches paid: 1650")
	assert_eq(lines[4], "The courier's 1200 is paid once the city server checks the run.")
	s.queue_free()
