extends "res://tests/test_case.gd"
## The heist targets board and the heist HUD lines (DR-055 AC4, AC10; D-1090).

const HeistScene := preload("res://game/modes/heist/heist_scene.gd")
const PlayerScene := preload("res://game/actors/player.tscn")


class FakeApi:
	func heist_targets(_w: String) -> Dictionary:
		return {"ok": true, "data": {"targets": [
			{"target": "bank_vault", "name": "Kalapur Central Bank", "security": 2, "ready": false, "cooldown_until": 1000 + (2 * 86400 + 5 * 3600) * 1000,
				"vault": "time_lock", "twists": ["sealed_exit"], "entries": 1},
			{"target": "museum", "name": "City Museum", "security": 0, "ready": true, "cooldown_until": 0, "vault": "combination",
				"twists": ["extra_patrol"], "entries": 2}]}}


func test_board_shows_security_and_cooldown_but_never_twists() -> void:
	var s := HeistTargetsScreen.new()
	s.api = FakeApi.new()
	s.world_id = "kalapur"
	s.now_ms = func() -> int: return 1000
	var started := []
	s.start_scene = func(t: String, p: String) -> void: started.append([t, p])
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var bank := s.find_child("Target_bank_vault", true, false)
	assert_true(bank != null)
	assert_eq((bank.find_child("Info", true, false) as Label).text, "Security 2 of 5 · Time-lock vault · 1 street doors")
	assert_eq((bank.find_child("State", true, false) as Label).text, "Cooling down: 2 d 5 h")
	assert_eq((s.find_child("Target_museum", true, false).find_child("State", true, false) as Label).text, "Ready")
	for l in s.find_children("*", "Label", true, false):
		assert_false((l as Label).text.to_lower().contains("sealed") or (l as Label).text.to_lower().contains("patrol"), "twists stay secret (AC4)")
	(bank.find_child("Practice_smart", true, false) as Button).pressed.emit()
	assert_eq(started, [["bank_vault", "smart"]])
	assert_eq(HeistScene.target_next, "bank_vault")
	assert_eq(HeistScene.plan_next, "smart")
	HeistScene.target_next = ""
	HeistScene.plan_next = "quiet"
	s.queue_free()


func test_without_a_world_every_target_is_practice() -> void:
	var t := HeistTargetsScreen.practice_targets()
	assert_eq(t.size(), 5)
	for x in t:
		assert_true(bool(x.ready))
		assert_true(int(x.entries) >= 1)
	assert_eq(HeistScene.practice_layout("museum", 3).template, "museum")


func test_hud_lines_follow_the_job() -> void:
	var h := HeistLayout.practice(1)
	var b := HeistBuilding.new()
	add_child(b)
	b.build(h, false, false)
	var me: PlayerBody = PlayerScene.instantiate()
	add_child(me)
	me.global_position = Vector3(500, 0.2, 500)
	var r := HeistRules.new()
	var crew: Array[PlayerBody] = [me]
	var guards: Array[PlayerBody] = []
	r.start(h, b, crew, guards)
	assert_eq(HeistScene.objective_line(r, me), "Find the vault keycard, hack its panel, or crack the vault door (loud)")
	assert_true(HeistScene.status_line(r, me).begins_with("Quiet · Vault card: no · Cameras: live"))
	r.keys.vault = true
	assert_eq(HeistScene.objective_line(r, me), "Take the vault card to the vault door")
	var lock := b.lock_pos("vault")
	me.global_position = lock + (lock - b.room_center(h.vault_room)).normalized() + Vector3(0, 0.2, 0)
	assert_eq(HeistScene.hint_line(r, me), "Hold USE: Swipe the vault card")
	r.police_after = 75.0
	r.raise_alarm("Shots fired!")
	assert_true(HeistScene.status_line(r, me).begins_with("ALARM · police in 1:15"))
	var lines := HeistScene.result_lines({"ok": true, "reason": "escaped", "path": "quiet", "bags": 2, "bags_total": 4, "seconds": 125,
		"twists": ["inside_person"], "target": "bank_vault"}, true)
	assert_eq(lines[0], "Clean getaway.")
	assert_eq(lines[1], "Bags in the car: 2 of 4")
	assert_eq(lines[2], "Ghost: no alarm, never seen.")
	assert_eq(lines[3], "Surprises: an inside person")
	assert_eq(lines[4], "Time: 2:05")
	r.free()
	b.queue_free()
	me.queue_free()
