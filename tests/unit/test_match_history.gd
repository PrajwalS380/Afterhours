extends "res://tests/test_case.gd"
## Match history and post-match progress (Step 2.12).

const LastCall := preload("res://game/modes/last_call/last_call.gd")


class FakeApi:
	extends RefCounted
	var calls: Array = []

	func match_history(user_id := "", before := "") -> Dictionary:
		calls.append(["history", user_id, before])
		if before != "":
			return {"ok": true, "data": {"matches": [{"match_id": "m0", "placement": 6, "teams": 6, "extracted": false,
				"eliminations": 0, "revives": 0, "cash": 0, "xp": 40, "at": 0, "teammates": []}], "more": false}}
		return {"ok": true, "data": {"more": true, "matches": [{"match_id": "m1", "placement": 2, "teams": 6, "extracted": true,
			"eliminations": 3, "revives": 1, "cash": 4200, "xp": 700, "at": 0,
			"teammates": [{"user_id": "11111111-1111-1111-1111-111111111111", "username": "nova"}]}]}}


func test_summary_line() -> void:
	assert_eq(MatchHistoryScreen.summary({"placement": 2, "teams": 6, "extracted": true, "eliminations": 3, "revives": 1,
		"cash": 4200, "xp": 700}), "#2 of 6 · Extracted · 3 elims · 1 revive · $4200 · +700 XP")
	assert_eq(MatchHistoryScreen.summary({"placement": 6, "teams": 6, "extracted": false, "eliminations": 1, "revives": 0,
		"cash": 0, "xp": 40}), "#6 of 6 · Didn't make it out · 1 elim · +40 XP")


func test_list_older_pages_and_someone_else() -> void:
	var api := FakeApi.new()
	var s := MatchHistoryScreen.new()
	s.api = api
	s.user_id = "22222222-2222-2222-2222-222222222222"
	add_child(s)
	await get_tree().process_frame
	assert_eq(api.calls[0], ["history", "22222222-2222-2222-2222-222222222222", ""], "someone else's history")
	assert_eq(s.matches.size(), 1)
	await s.load_page("m1")
	assert_eq(s.matches.size(), 2, "older page appended")
	assert_false(s.more)
	var names := s.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)
	assert_true(names.has("nova"), "teammates are tappable")
	s.free()


func test_post_match_progress_text() -> void:
	assert_eq(LastCall.progress_text({"xp": 2000, "level": 4}, {"xp": 2700, "level": 5}), "+700 XP · Level up! Lv 5")
	assert_eq(LastCall.progress_text({"xp": 2000, "level": 4}, {"xp": 2235, "level": 4}), "+235 XP")


func test_results_screen_shows_progress() -> void:
	var r := ResultsScreen.new()
	add_child(r)
	r.show_results({"time": 900.0, "teams": []}, "You")
	r.show_progress("+700 XP · Level up! Lv 5")
	var texts := r.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	assert_true(texts.has("+700 XP · Level up! Lv 5"))
	r.free()
