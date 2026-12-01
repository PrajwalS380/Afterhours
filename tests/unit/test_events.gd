extends "res://tests/test_case.gd"
## Events (LIVE-005, B-25 client) against a fake server.

const DAY := 86400000


class FakeApi:
	extends RefCounted
	var claimed := false

	func events_get() -> Dictionary:
		var now := int(Time.get_unix_time_from_system() * 1000.0)
		return {"ok": true, "data": {"season": null, "events": [
			{"id": "rain", "name": "Rain Weekend", "start": now - 1000, "end": now + 2 * 86400000 + 60000, "active": true, "modifiers": [],
				"challenges": [{"id": "ext2", "title": "Extract twice", "stat": "extractions", "target": 2, "progress": 2, "done": true,
					"claimed": claimed, "reward": {"coins": 50, "item": "emote_umbrella_twirl"}}]}]}}

	func event_claim(event_id: String, id: String) -> Dictionary:
		if claimed:
			return {"ok": false, "error": "Already claimed."}
		claimed = true
		return {"ok": true, "data": {"ok": true, "coins": 50, "item": "emote_umbrella_twirl", "balance": 300}}


func test_texts() -> void:
	var now := 1000 * DAY
	assert_eq(EventsScreen.banner_text({"name": "Rain Weekend", "active": true, "end": now + 2 * DAY + 5000}, now), "Rain Weekend · ends in 2 days")
	assert_eq(EventsScreen.banner_text({"name": "Neon Night", "active": false, "start": now + 5 * 3600000}, now), "Neon Night · starts in 5 hours")
	assert_eq(EventsScreen.reward_text({"coins": 50, "item": "emote_umbrella_twirl"}), "+50 coins + a look: emote umbrella twirl")
	assert_eq(EventsScreen.running({"events": [{"id": "a", "active": false}, {"id": "b", "active": true}]}).id, "b")
	assert_eq(EventsScreen.running({"events": []}), {})


func test_claim() -> void:
	var s := EventsScreen.new()
	s.api = FakeApi.new()
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var got := []
	s.balance_changed.connect(func(c: int) -> void: got.append(c))
	await s.claim("rain", "ext2")
	assert_eq(got, [300])
	assert_eq(s._message.text, "Claimed: +50 coins + a look: emote umbrella twirl")
	await s.claim("rain", "ext2")
	assert_eq(s._message.text, "Already claimed.")
	s.queue_free()
