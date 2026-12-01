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
