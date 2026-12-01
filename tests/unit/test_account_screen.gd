extends "res://tests/test_case.gd"
## Trust card, account notices + appeals, and "Download my data" (B-12, B-11, B-17 clients).


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var appealed := false

	func trust_get() -> Dictionary:
		return {"ok": true, "data": {"level": 1, "gates": {"message_strangers": false, "dates": false, "real_video": false,
			"share_numbers": false}, "next": {"level": 2, "needs": ["Play 4 more matches", "Get vouches from 3 different people"]}}}

	func my_restrictions() -> Dictionary:
		return {"ok": true, "data": {"warnings": [{"reason": "Rude chat", "at": 0}], "bans": [
			{"ban_id": "b1", "feature": "chat", "until": 1796256000000, "reason": "spam", "pending_review": false,
				"appeal": "open" if appealed else ""}]}}

	func appeal_submit(ban_id: String, text: String) -> Dictionary:
		calls.append(["appeal", ban_id, text])
		if text.strip_edges() == "":
			return {"ok": false, "error": "Tell us why in a few words."}
		appealed = true
		return {"ok": true, "data": {"ok": true, "appeal_id": "a1"}}

	func account_export() -> Dictionary:
		calls.append(["export"])
		return {"ok": true, "data": {"exported_at": 1, "account": {"username": "nova"}}}


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_ban_text_in_plain_words() -> void:
	assert_eq(AccountScreen.ban_text({"feature": "chat", "until": 0, "reason": "spam"}), "Chat restricted until further notice · Reason: spam")
	assert_eq(AccountScreen.ban_text({"feature": "matchmaking", "until": 1796256000000, "pending_review": true}),
		"Playing online restricted until 2026-12-03 · Under review")


func test_leaver_lines() -> void:
	assert_eq(AccountScreen.leaver_lines({}), [])
	assert_eq(AccountScreen.leaver_lines({"leaver": {"strikes": 0, "warning": false}}), [])
	assert_eq(AccountScreen.leaver_lines({"leaver": {"strikes": 1, "warning": true}}),
		["Heads up: you left 1 recent match early. Leaving again means a short wait before you can play online."])
	assert_eq(AccountScreen.leaver_lines({"matchmaking": {"blocked": true, "reason": "leaver",
		"message": "You left recent matches early, so you can queue again in 5 minutes."}, "leaver": {"strikes": 2}}),
		["Playing online: You left recent matches early, so you can queue again in 5 minutes."])
	assert_eq(AccountScreen.leaver_lines({"matchmaking": {"blocked": true, "reason": "ban", "message": "x"}}), [],
		"moderator bans show with the other restrictions")


func test_gate_lines() -> void:
	assert_eq(AccountScreen.gate_lines({"dates": true, "share_numbers": false}),
		["✓ Invite connections on dates", "Locked: Share phone numbers (both must agree)"])


func test_shows_trust_notices_and_appeal() -> void:
	var api := FakeApi.new()
	var s := AccountScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await get_tree().process_frame
	var labels := _labels(s)
	assert_true(labels.has("Trust Level 1 of 5"))
	assert_true(labels.has("• Play 4 more matches"))
	assert_true(labels.has("Warning: Rude chat"))
	await s.submit_appeal("b1", "  ")
	assert_eq(s._message.text, "Tell us why in a few words.")
	await s.submit_appeal("b1", "It was a joke between friends")
	assert_true(_labels(s).has("Your appeal: open"), "appeal shows instead of the form")
	s.free()


func test_download_my_data() -> void:
	var api := FakeApi.new()
	var s := AccountScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	await s.download()
	assert_true(s.exported_text.contains("\"username\": \"nova\""))
	assert_true(FileAccess.file_exists(AccountScreen.EXPORT_PATH), "also saved in the app's folder")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(AccountScreen.EXPORT_PATH))
	s.free()
