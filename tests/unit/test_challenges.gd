extends "res://tests/test_case.gd"
## Daily and weekly challenges (PRG-003, B-22 client) against a fake server.


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var claimed := false

	func challenges_get() -> Dictionary:
		return {"ok": true, "data": {"daily": [
			{"id": "d_play3", "title": "Play 3 matches", "progress": 3, "target": 3, "done": true, "claimed": claimed, "coins": 20},
			{"id": "d_rev2", "title": "Revive your partner 2 times", "progress": 0, "target": 2, "done": false, "claimed": false, "coins": 25}],
			"weekly": [{"id": "w_win3", "title": "Win 3 matches", "progress": 1, "target": 3, "done": false, "claimed": false, "coins": 100}],
			"rerolls": {"daily": 1, "weekly": 1}, "coins_today": 20 if claimed else 0, "coins_cap": 200}}

	func reward_caps() -> Dictionary:
		return {"ok": true, "data": {"xp_day": {"used": 120, "cap": 600, "resets_at": 0},
			"coins_week": {"used": 300, "cap": 300, "resets_at": 0}}}

	func challenge_claim(id: String) -> Dictionary:
		calls.append(["claim", id])
		if claimed:
			return {"ok": false, "error": "Already claimed."}
		claimed = true
		return {"ok": true, "data": {"ok": true, "added": 20, "balance": 120}}

	func challenge_reroll(id: String) -> Dictionary:
		calls.append(["reroll", id])
		var d: Dictionary = challenges_get().data
		d.daily[1] = {"id": "d_elim5", "title": "Eliminate 5 players", "progress": 0, "target": 5, "done": false, "claimed": false, "coins": 25}
		d.rerolls.daily = 0
		return {"ok": true, "data": d}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _buttons(n: Node) -> Array:
	return n.find_children("*", "Button", true, false).map(func(b: Button) -> String: return b.text)


func test_lines() -> void:
	assert_eq(ChallengesScreen.line({"title": "Win", "progress": 1, "target": 3}), "Win · 1 / 3")
	assert_eq(ChallengesScreen.line({"title": "Win", "progress": 3, "target": 3, "done": true}), "Win · 3 / 3 · done!")
	assert_eq(ChallengesScreen.summary_lines({"daily": [{"title": "A", "progress": 1, "target": 1, "done": true, "claimed": true},
		{"title": "B", "progress": 0, "target": 2}]}), ["B · 0 / 2", "A · 1 / 1 · claimed"], "unfinished first")


func test_match_coins_left_today() -> void:
	var now := 1_000_000_000
	assert_eq(ChallengesScreen.match_coin_line({"match_coins_day": {"used": 40, "cap": 150, "resets_at": now + 5 * 3600000}}, now),
		"Coins from online matches today: 40 of 150 (110 left) · resets in 5 h")
	assert_eq(ChallengesScreen.match_coin_line({"match_coins_day": {"used": 150, "cap": 100, "resets_at": now}}, now),
		"Coins from online matches today: 150 of 100 (0 left) · resets in 0 h", "never a negative amount left")
	assert_eq(ChallengesScreen.match_coin_line({}, now), "", "older server: nothing shown")


func test_offline_reward_caps_are_shown() -> void:
	var now := 1_000_000_000
	var lines := ChallengesScreen.cap_lines({"xp_day": {"used": 120, "cap": 600, "resets_at": now + 5 * 3600000},
		"coins_week": {"used": 40, "cap": 300, "resets_at": now + 4 * 86400000}}, now)
	assert_eq(lines[0], "XP today: 120 of 600 · resets in 5 h")
	assert_eq(lines[1], "Coins this week: 40 of 300 · resets in 4 days")
	assert_eq(lines.size(), 3, "and what the cap means")
	assert_eq(ChallengesScreen.cap_lines({}, now), [], "unknown caps: nothing shown")
	var s := ChallengesScreen.new()
	s.api = FakeApi.new()
	add_child(s)
	for i in 3:
		await get_tree().process_frame
	assert_true(_labels(s).any(func(t: String) -> bool: return t.begins_with("Coins this week: 300 of 300")), "on the screen (SP-005 AC4)")
	s.queue_free()
	await get_tree().process_frame


func test_claim_and_swap() -> void:
	var api := FakeApi.new()
	var s := ChallengesScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_true(_buttons(s).has("Claim"))
	assert_true(_buttons(s).has("Swap"), "an unstarted challenge can be swapped")
	var got := []
	s.balance_changed.connect(func(c: int) -> void: got.append(c))
	await s.claim("d_play3")
	await get_tree().process_frame
	assert_eq(got, [120])
	assert_eq(s._message.text, "+20 coins")
	assert_false(_buttons(s).has("Claim"))
	await s.claim("d_play3")
	assert_eq(s._message.text, "Already claimed.")
	await s.reroll("d_rev2")
	await get_tree().process_frame
	assert_true(_labels(s).has("Eliminate 5 players · 0 / 5"))
	assert_false(_buttons(s).has("Swap"), "no swaps left today")
	s.queue_free()
