extends "res://tests/test_case.gd"
## CRW-004 (D-1184): the crew LEVEL tab — crew XP and level, weekly crew challenges, banners won.


class FakeApi:
	extends RefCounted

	func crew_get(_id := "") -> Dictionary:
		return {"ok": true, "data": {"crew": {"crew_id": "c1", "name": "Night Owls", "join": "request", "size": 2, "max": 30,
			"my_role": "member", "members": [{"user_id": "", "username": "me", "role": "member"}]}}}

	func crew_progress_get() -> Dictionary:
		return {"ok": true, "data": {"crew_id": "c1", "xp": 1150, "level": 2, "max_level": 30, "level_xp": 1000,
			"next_level_xp": 3000, "unlocked": ["banner_tide"], "challenges": [
				{"id": "c_play", "title": "Play %d matches between you", "stat": "matches", "target": 10, "progress": 4,
					"done": false, "reward": "banner_ember", "contributors": 2},
				{"id": "c_extract", "title": "Extract %d times between you", "stat": "extractions", "target": 4, "progress": 4,
					"done": true, "reward": "banner_tide", "contributors": 1}]}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).filter(func(l: Label) -> bool: return not l.is_queued_for_deletion()) \
		.map(func(l: Label) -> String: return l.text)


func test_texts() -> void:
	assert_eq(CrewScreen.level_text({"xp": 1150, "level": 2, "next_level_xp": 3000, "max_level": 30}), "1150 crew XP · 1850 to level 3")
	assert_eq(CrewScreen.level_text({"xp": 500000, "level": 30, "max_level": 30}), "500000 crew XP · top level")
	assert_eq(CrewScreen.challenge_text({"title": "Play %d matches between you", "target": 10, "progress": 4}),
		"Play 10 matches between you · 4 / 10")
	assert_eq(CrewScreen.challenge_text({"title": "Extract %d times between you", "target": 4, "progress": 5, "done": true}),
		"✓ Extract 4 times between you · 4 / 4")


func test_level_tab() -> void:
	var s := CrewScreen.new()
	s.api = FakeApi.new()
	s.chat_refresh_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var tabs := s._tabs.get_children().map(func(b: Button) -> String: return b.text)
	assert_true(tabs.has("Level 2"), "a Level tab: " + str(tabs))
	await s.open_tab(CrewScreen.Tab.LEVEL)
	await get_tree().process_frame
	var labels := _labels(s)
	assert_true(labels.has("Crew level 2"))
	assert_true(labels.has("Play 10 matches between you · 4 / 10"))
	assert_true(labels.has("Reward: Ember crew banner · 2 of you helped"), "cosmetic reward and contributors")
	assert_true(labels.has("■ Tide"), "banner won")
	assert_near(float(s.find_child("LevelBar", true, false).value), 150.0, 0.1)
	s.free()


func test_old_server_without_crew_progress() -> void:
	var s := CrewScreen.new()
	s.api = OldApi.new()
	s.chat_refresh_s = 0.0
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_false(s._tabs.get_children().any(func(b: Button) -> bool: return b.text.begins_with("Level")))
	s.free()


class OldApi:
	extends RefCounted

	func crew_get(_id := "") -> Dictionary:
		return {"ok": true, "data": {"crew": {"crew_id": "c1", "name": "Night Owls", "join": "request", "size": 1, "max": 30,
			"my_role": "member", "members": []}}}
