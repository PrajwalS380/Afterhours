extends "res://tests/test_case.gd"
## LC-012: online bots get their difficulty from the allocator (the lobby's hidden MMR → a 0–1 skill).


func test_heartbeat_skill_is_cleaned() -> void:
	assert_near(ServerHeartbeat.clean_bot_skill(0.6), 0.6, 0.001)
	assert_near(ServerHeartbeat.clean_bot_skill(3), 0.75, 0.001, "never sharp")
	assert_near(ServerHeartbeat.clean_bot_skill(-1.0), 0.15, 0.001)
	assert_near(ServerHeartbeat.clean_bot_skill("hard"), 0.4, 0.001, "junk → the default")


func _brains(skill: float) -> Array:
	var sm := ServerMatch.new()
	sm.match_seed = 5
	sm.bot_skill = skill
	add_child(sm)
	sm._start()
	var out: Array = sm.game.find_children("*", "BotBrain", true, false).map(func(b: BotBrain) -> float: return b.difficulty)
	sm.free()
	return out


func test_lobby_skill_sets_every_bot() -> void:
	var hard := _brains(0.7)
	assert_true(hard.size() >= 10, "a full lobby of bots")
	assert_true(hard.all(func(d: float) -> bool: return d >= 0.6 - 0.001 and d <= 0.8 + 0.001), str(hard))
	var easy := _brains(0.2)
	assert_true(easy.all(func(d: float) -> bool: return d >= 0.1 - 0.001 and d <= 0.3 + 0.001), str(easy))


func test_bot_aim_is_never_perfect() -> void:
	var b := BotBrain.new()
	b.difficulty = 1.0
	assert_true(b.base_error_deg() > 0.5, "aim always wobbles")
	b.free()
