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
