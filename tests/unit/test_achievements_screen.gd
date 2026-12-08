extends "res://tests/test_case.gd"
## PRG-004: the achievements list by category (combat, exploration, teamwork, single player) with progress.


class Api:
	extends RefCounted
	var fail := false

	func achievements_get() -> Dictionary:
		if fail:
			return {"ok": false, "error": "Can't reach the server."}
		return {"ok": true, "data": {"achievements": [
			{"id": "first_elimination", "category": "combat", "title": "First takedown", "target": 1, "progress": 1, "unlocked": true, "at": 1796256000000},
			{"id": "eliminations_100", "category": "combat", "title": "Hundred down", "target": 100, "progress": 37, "unlocked": false, "at": 0},
			{"id": "first_extraction", "category": "exploration", "title": "Out alive", "target": 1, "progress": 0, "unlocked": false, "at": 0},
			{"id": "revives_25", "category": "teamwork", "title": "Field medic", "target": 25, "progress": 25, "unlocked": true, "at": 0},
			{"id": "tutorial_done", "category": "single_player", "title": "The night it started", "target": 1, "progress": 0, "unlocked": false, "at": 0}]}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _open(api: Api) -> AchievementsScreen:
	var s := AchievementsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	return s


func test_all_four_categories_with_progress() -> void:
	var s := await _open(Api.new())
	var l := _labels(s)
	for heading in ["COMBAT", "EXPLORATION", "TEAMWORK", "SINGLE PLAYER"]:
		assert_true(l.has(heading) or l.has(heading.capitalize()), heading + " in " + str(l))
	assert_true(l.has("2 of 5 unlocked"))
	assert_true(l.has("37 / 100"), "locked shows progress")
	assert_true(l.has("Unlocked 2026-12-03"), str(l))
	assert_true(l.has("Unlocked"), "no date known")
	assert_eq(s.find_children("*", "ProgressBar", true, false).size(), 3, "a bar only on locked ones")
	s.free()


func test_error_is_shown() -> void:
	var api := Api.new()
	api.fail = true
	var s := await _open(api)
	assert_true(_labels(s).has("Can't reach the server."))
	s.free()


func test_progress_text_caps_at_target() -> void:
	assert_eq(AchievementsScreen.progress_text({"target": 10, "progress": 14, "unlocked": false}), "10 / 10")
