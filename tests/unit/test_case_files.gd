extends "res://tests/test_case.gd"
## Case Files (SYS-M7): the offline case cache, secured clues waiting to send, and the screen's lines.

const DIR := "user://test_case_files"


class FakeApi:
	extends RefCounted
	var online := true
	var sent: Array = []

	func case_file_secure(case_id: String, ids: Array) -> Dictionary:
		if not online:
			return {"ok": false, "error": "offline"}
		sent.append([case_id, ids.duplicate()])
		return {"ok": true, "data": {"secured": ids}}


func _case(id := "cf_1") -> Dictionary:
	return {"case_id": id, "template_id": "pier4_breakin", "issued_at": 5, "replay": false, "sig": "abc",
		"sheet": {"title": "Pier 4 Break-in", "story": "", "slots": []},
		"clues": [{"clueId": "c1", "kind": "phone", "spawnTag": "street_bench", "text": "Call at 2 AM"},
			{"clueId": "c2", "kind": "key", "spawnTag": "locker", "text": "Gate key"}]}


func _store() -> CaseFileStore:
	var d := DirAccess.open("user://")
	if d.dir_exists("test_case_files"):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + "/" + f)
	var s := CaseFileStore.new()
	s.dir = DIR
	return s


func test_only_well_formed_signed_cases_are_kept() -> void:
	var s := _store()
	assert_true(s.save_case(_case()))
	assert_false(s.save_case({"case_id": "../evil", "clues": [], "sheet": {}, "sig": "x"}), "no path tricks")
	var no_sig := _case("cf_2")
	no_sig.erase("sig")
	assert_false(s.save_case(no_sig))
	assert_eq(s.entries().size(), 1)
	assert_eq(s.load_entry("cf_1").case.clues[0].text, "Call at 2 AM", "clue text kept for offline play")


func test_found_clues_wait_offline_then_send_once() -> void:
	var s := _store()
	s.save_case(_case())
	assert_eq(s.add_secured("cf_1", ["c1", "zz", "c1"]), ["c1"], "only this case's clues, once")
	var api := FakeApi.new()
	api.online = false
	assert_false(await s.sync("cf_1", api), "offline: still waiting")
	assert_eq(s.load_entry("cf_1").pending, ["c1"])
	api.online = true
	assert_true(await s.sync("cf_1", api))
	assert_eq(api.sent, [["cf_1", ["c1"]]])
	assert_true(await s.sync("cf_1", api), "nothing left")
	assert_eq(api.sent.size(), 1)
	assert_eq(s.add_secured("cf_1", ["c1", "c2"]), ["c2"], "already sent clues aren't queued again")
	s.save_case(_case())
	assert_eq(s.load_entry("cf_1").pending, ["c2"], "fetching the case again keeps progress")


func test_kept_line() -> void:
	var e := {"case": _case(), "pending": ["c2"], "synced": ["c1"], "status": "open"}
	assert_eq(CaseFilesScreen.kept_line(e), "Pier 4 Break-in · 2 of 2 clues found · 1 waiting to send")
	e.status = "done"
	e.pending = []
	assert_eq(CaseFilesScreen.kept_line(e), "Pier 4 Break-in · 1 of 2 clues found · closed")
