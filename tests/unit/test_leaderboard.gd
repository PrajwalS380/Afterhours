extends "res://tests/test_case.gd"
## Season leaderboard and rank badge (B-31 client) against a fake server.


class FakeApi:
	extends RefCounted
	var shown := true

	func leaderboard_get() -> Dictionary:
		return {"ok": true, "data": {"season": "s1", "top": [{"position": 1, "user_id": "a", "username": "nova", "rp": 812, "tier": "Gold"},
			{"position": 2, "user_id": "b", "username": "kite", "rp": 300, "tier": "Silver"}],
			"me": {"position": 7, "rp": 120, "tier": "Bronze"} if shown else null}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_texts() -> void:
	assert_eq(LeaderboardScreen.row_text({"position": 3, "username": "nova", "tier": "Gold", "rp": 812}), "#3   nova   ·   Gold   ·   812 RP")
	assert_eq(LeaderboardScreen.season_name("preseason"), "before the first season")
	assert_eq(LeaderboardScreen.season_name("night_rain"), "Night Rain")


func test_shows_board_and_me() -> void:
	var s := LeaderboardScreen.new()
	s.api = FakeApi.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := _labels(s)
	assert_true(labels.has("You: #7 · Bronze · 120 RP"))
	assert_true(labels.has("#1   nova   ·   Gold   ·   812 RP"))
	s.queue_free()


func test_hidden_me() -> void:
	var api := FakeApi.new()
	api.shown = false
	var s := LeaderboardScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_labels(s).has("You're not on the board yet (play a match, or check Privacy)."))
	s.queue_free()
