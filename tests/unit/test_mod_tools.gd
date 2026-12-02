extends "res://tests/test_case.gd"
## Moderator tools (B-11 client) against a fake server.

const MOTH := "22222222-2222-2222-2222-222222222222"


class FakeApi:
	extends RefCounted
	var calls: Array = []
	var admin := true

	func mod_reports_list(_s := "open") -> Dictionary:
		if not admin:
			return {"ok": false, "error": "Admins only."}
		return {"ok": true, "data": {"reports": [
			{"id": "r1", "category": "underage", "priority": "urgent", "reporter": "a", "reporter_name": "nova",
				"target": MOTH, "target_name": "moth", "note": "said 15"},
			{"id": "r2", "category": "scam", "priority": "normal", "reporter": "a", "reporter_name": "",
				"target": MOTH, "target_name": "moth", "note": ""}]}}

	func ops_status() -> Dictionary:
		if not admin:
			return {"ok": false, "error": "Not allowed."}
		return {"ok": true, "data": {"up": 2, "in_match": 1, "players": 4, "queue": {"groups": 1, "players": 2}, "servers": []}}

	func mod_grievances_list(_s := "open") -> Dictionary:
		return {"ok": true, "data": {"grievances": [{"ref": "AHG-2026-000001", "category": "privacy_data", "status": "open",
			"due_at": 1796256000000, "overdue": true, "text": "delete my data please"}]}}

	func mod_grievance_update(ref: String, status: String, reply := "") -> Dictionary:
		calls.append(["grievance", ref, status, reply])
		return {"ok": true, "data": {"ok": true}}

	func mod_trust_flags() -> Dictionary:
		return {"ok": true, "data": {"flags": [{"giver": "aaaaaaaa-1", "receiver": "bbbbbbbb-2", "reasons": ["same_device"], "at": 0}]}}

	func mod_trust_flag_clear(g: String, r: String) -> Dictionary:
		calls.append(["clear", g, r])
		return {"ok": true, "data": {"ok": true}}

	func mod_appeals_list() -> Dictionary:
		return {"ok": true, "data": {"appeals": [{"id": "ap1", "feature": "chat", "text": "it was a joke"}]}}

	func mod_report_resolve(id: String, outcome: String, _n := "") -> Dictionary:
		calls.append(["resolve", id, outcome])
		return {"ok": true, "data": {"ok": true}}

	func mod_warn(u: String, reason: String) -> Dictionary:
		calls.append(["warn", u, reason])
		return {"ok": true, "data": {"ok": true}}

	func mod_ban(u: String, f: String, d: int, reason: String, rid := "") -> Dictionary:
		calls.append(["ban", u, f, d, reason, rid])
		return {"ok": true, "data": {"ok": true}}

	func mod_appeal_decide(id: String, decision: String, _n := "") -> Dictionary:
		calls.append(["appeal", id, decision])
		return {"ok": true, "data": {"ok": true}}


func test_report_line() -> void:
	assert_eq(ModToolsScreen.report_line({"priority": "urgent", "category": "underage", "reporter_name": "nova",
		"target_name": "moth", "note": "said 15"}), "URGENT · Under 18 · nova reported moth · “said 15”")
	assert_eq(ModToolsScreen.report_line({"category": "scam", "reporter": "abcdefgh-1", "target_name": "moth"}),
		"Scam / money · (deleted) abcdefgh reported moth")


func test_system_reports_and_cheat_lines() -> void:
	assert_eq(ModToolsScreen.report_line({"category": "cheat", "reporter": "system", "target_name": "moth",
		"note": "Automatic: game server flags aim_snap x2"}), "Cheat flags (game server) · about moth · “Automatic: game server flags aim_snap x2”")
	assert_eq(ModToolsScreen.report_line({"category": "unsafe", "priority": "urgent", "reporter_name": "nova", "target_name": "moth"}),
		"URGENT · Feels unsafe · nova reported moth")
	assert_eq(ModToolsScreen.report_line({"category": "harassment", "reporter_name": "nova", "target_name": "moth", "source": "board_note"}),
		"Harassment · nova reported moth · from an evidence-board note")
	var lines := ModToolsScreen.cheat_lines({"match_data": {"flags": [{"kind": "aim_snap", "value": 210, "limit": 120, "ping_ms": 80, "at_s": 192}]}})
	assert_eq(lines, ["Aim snap 210.0 (limit 120.0) · ping 80 ms · 3:12 into the match"])
	assert_eq(ModToolsScreen.cheat_lines({"match_data": "junk"}), [])


func test_actions_close_the_report() -> void:
	var api := FakeApi.new()
	var s := ModToolsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	assert_eq(s.reports.size(), 2)
	await s.restrict("r1", MOTH, "all", 0, "underage")
	await s.warn("r2", MOTH, "scam")
	assert_eq(api.calls, [["ban", MOTH, "all", 0, "underage", "r1"], ["resolve", "r1", "action_taken"],
		["warn", MOTH, "scam"], ["resolve", "r2", "action_taken"]])
	s.tab = ModToolsScreen.Tab.APPEALS
	await s.reload()
	await s.decide("ap1", "overturn")
	assert_eq(api.calls.back(), ["appeal", "ap1", "overturn"])
	s.free()


func test_non_admins_see_the_server_answer() -> void:
	var api := FakeApi.new()
	api.admin = false
	var s := ModToolsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	assert_eq(s._message.text, "Admins only.")
	s.free()


func test_status_line() -> void:
	assert_eq(ModToolsScreen.status_line({"up": 2, "in_match": 1, "players": 1, "queue": {"players": 0}}),
		"Servers: 2 up · 1 in a match · 1 player · 0 waiting")


func test_grievances_and_trust_flags() -> void:
	assert_eq(ModToolsScreen.grievance_line({"ref": "AHG-2026-000001", "category": "privacy_data", "overdue": true,
		"due_at": 1796256000000}), "AHG-2026-000001 · Privacy Data · OVERDUE · due 2026-12-03")
	var api := FakeApi.new()
	var s := ModToolsScreen.new()
	s.api = api
	add_child(s)
	await get_tree().process_frame
	s.tab = ModToolsScreen.Tab.GRIEVANCES
	await s.reload()
	assert_eq(s.grievances.size(), 1)
	await s.update_grievance("AHG-2026-000001", "resolved", "  Done, your data is deleted. ")
	assert_eq(api.calls.back(), ["grievance", "AHG-2026-000001", "resolved", "Done, your data is deleted."])
	s.tab = ModToolsScreen.Tab.TRUST
	await s.reload()
	assert_eq(s.flags.size(), 1)
	await s.clear_flag("aaaaaaaa-1", "bbbbbbbb-2")
	assert_eq(api.calls.back(), ["clear", "aaaaaaaa-1", "bbbbbbbb-2"])
	s.free()
