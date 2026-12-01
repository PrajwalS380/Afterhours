extends "res://tests/test_case.gd"
## Night Pass (B-32 client) against a fake server.


class FakeApi:
	extends RefCounted
	var claimed := false

	func pass_get() -> Dictionary:
		return {"ok": true, "data": {"season": "s1", "points": 900, "paid_track": false, "levels": [
			{"level": 1, "at": 300, "item": "acc_round_glasses", "unlocked": true, "claimed": claimed},
			{"level": 2, "at": 800, "item": "emote_slow_clap", "unlocked": true, "claimed": false},
			{"level": 3, "at": 1500, "item": "hair_braid_silver", "unlocked": false, "claimed": false}]}}

	func pass_claim(level: int) -> Dictionary:
		if level == 1 and claimed:
			return {"ok": false, "error": "Already claimed."}
		if level == 3:
			return {"ok": false, "error": "Not unlocked yet. Play more matches to earn pass points."}
		claimed = true
		return {"ok": true, "data": {"ok": true, "item": "acc_round_glasses"}}


func test_level_text() -> void:
	assert_eq(PassScreen.level_text({"level": 3, "at": 1500, "item": "hair_braid_silver"}), "Level 3 · 1500 points · hair braid silver")


func test_claim() -> void:
	var s := PassScreen.new()
	s.api = FakeApi.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var claims := s.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Claim")
	assert_eq(claims.size(), 2, "only unlocked, unclaimed levels")
	await s.claim(1)
	assert_eq(s._message.text, "Yours now: acc round glasses")
	await s.claim(3)
	assert_eq(s._message.text, "Not unlocked yet. Play more matches to earn pass points.")
	s.queue_free()
