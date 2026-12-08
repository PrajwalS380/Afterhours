extends "res://tests/test_case.gd"
## SP-006 (D-1129): play without network earns nothing. A match on the phone shows its score as a practice score with
## a clear note, and the app can't reach any reward call without a server session.

const RESULTS := {"mode": "last_call", "teams": [{"place": 1, "cash": 4200, "members": [{"name": "You", "status": "Extracted",
	"kills": 2, "downs": 1, "revives": 1, "damage": 640, "cash": 4200,
	"xp": {"total": 520, "extracted": 150, "cash": 42, "eliminations": 50, "revives": 40, "damage": 0}}]}]}


func _texts(r: Control) -> Array:
	return r.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_practice_match_says_nothing_is_given() -> void:
	var r := ResultsScreen.new()
	r.practice = true
	add_child(r)
	r.show_results(RESULTS, "You")
	var texts := _texts(r)
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("Practice score  520")), "a score, not XP")
	assert_false(texts.any(func(t: String) -> bool: return t.begins_with("XP ")), "no XP line")
	assert_true(texts.any(func(t: String) -> bool: return t.contains("no XP, coins or rank are given")), "the note")
	r.free()


func test_online_match_keeps_its_xp_line() -> void:
	var r := ResultsScreen.new()
	add_child(r)
	r.show_results(RESULTS, "You")
	var texts := _texts(r)
	assert_true(texts.any(func(t: String) -> bool: return t.begins_with("XP  520")))
	assert_false(texts.any(func(t: String) -> bool: return t.contains("no XP, coins or rank")))
	r.free()


func test_no_server_session_means_no_reward_call_goes_out() -> void:
	var token: String = BackendService.session_token
	BackendService.session_token = ""
	var api := SocialApi.new()
	for r in [await api.progress_get(), await BackendService.call_rpc_ex("match_result", {"players": []}),
			await BackendService.call_rpc_ex("daily_claim")]:
		assert_false(r.ok, "refused on the phone before any request")
		assert_eq(int(r.code), 0, "no request was made")
	assert_eq(await BackendService.call_rpc("daily_claim"), null)
	BackendService.session_token = token
