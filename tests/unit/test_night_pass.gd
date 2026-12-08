extends "res://tests/test_case.gd"
## Night Pass screen (PRG-005, D-1077).


class FakeApi:
	extends RefCounted
	var claimed := []
	func _track() -> Dictionary:
		var free := []
		var prem := []
		for t in range(1, 31):
			free.append({"tier": t, "reward": {"kind": "coins", "coins": 20} if t % 5 != 0 else {"kind": "item", "item": "np_x%d" % t,
				"type": "frame", "name": "Frame %d" % t}, "unlocked": t <= 6, "claimed": claimed.has(t)})
			if t % 2 == 1:
				prem.append({"tier": t, "reward": {"kind": "item", "item": "np_p%d" % t, "type": "outfit", "name": "Coat %d" % t},
					"unlocked": false, "claimed": false})
		return {"season": {"id": "s1", "name": "Season One", "end": 1798000000000}, "xp": 6400, "tier": 6, "tier_xp": 1000,
			"tiers": 30, "premium": false, "premium_on_sale": false, "free": free, "premium_track": prem, "granted": []}
	func pass_get() -> Dictionary:
		return {"ok": true, "data": _track()}
	func pass_claim(tier: int, track := "free") -> Dictionary:
		claimed.append(tier)
		return {"ok": true, "data": {"ok": true, "reward": {"kind": "coins", "coins": 20}, "balance": 20}}


func test_track_shows_both_rows_and_claims() -> void:
	var s := NightPassScreen.new()
	s.api = FakeApi.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	assert_eq((s.find_child("TierLabel", true, false) as Label).text, "Tier 6 / 30")
	assert_near((s.find_child("TierBar", true, false) as ProgressBar).value, 400.0, 0.1, "400 of 1,000 XP to the next tier")
	var t1 := s.find_child("Tier1", true, false)
	assert_true(t1 != null and s.find_child("Tier30", true, false) != null, "the whole track is visible (AC3)")
	assert_true(s.find_child("Claim_premium_1", true, false) == null, "premium isn't claimable (not on sale, AC4)")
	var btn := s.find_child("Claim_free_2", true, false) as Button
	assert_true(btn != null, "an unlocked free reward can be claimed")
	assert_true(s.find_child("Claim_free_7", true, false) == null, "a locked tier can't")
	btn.pressed.emit()
	for i in 4:
		await get_tree().process_frame
	assert_true((s.api as FakeApi).claimed.has(2))
	assert_true(s.find_child("Claim_free_2", true, false) == null, "claimed → shows ✓ instead")
	s.queue_free()
	await get_tree().process_frame


func test_describe() -> void:
	assert_eq(NightPassScreen.describe({"kind": "coins", "coins": 40}), "40 coins")
	assert_eq(NightPassScreen.describe({"kind": "item", "name": "Night Visor", "type": "accessory"}), "Night Visor\n(accessory)")
