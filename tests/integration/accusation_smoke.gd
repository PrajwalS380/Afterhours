extends Node
## One accusation end to end against the real stack (L-5, SYS-M6): real matchmaking, a real case, a match report,
## the evidence board and the accusation, through the app's own SocialApi.
##   1. alpha and bravo queue for Clue Hunt one after the other: each plays solo with a bot partner, so they are two
##      groups (solo_<id>) in the SAME match and the same case (the allocator gives one case per match).
##   2. This test then reports the match the way a game server does (runtime HTTP key, signed tickets, the case's
##      real clue ids from mystery_clue_drops): bravo secured every clue, alpha one.
##   3. Both boards show exactly their own secured clues as cards, with the case's question sheet.
##   4. alpha accuses through the board (solo: a proposal is the accusation). A wrong answer says only how many are
##      right and waits for another Clue Hunt match; alpha plays (is reported in) another one and tries again, until
##      the case closes after 3 tries and shows the answer and the clues alpha missed.
##   5. bravo accuses with that answer: solved, the answer shown, a Memory Book offer and the Clue Hunt reward once.
## The match itself is not played: the game server's clue pickups and its report are covered by the Clue Hunt sims
## and report_client. godot --headless --path . res://tests/integration/accusation_smoke.tscn -- \
##   --backend http://127.0.0.1:80 --http-key <NAKAMA_HTTP_KEY> --tag 123
## Prints "ACCUSATION SMOKE PASS" or "ACCUSATION SMOKE FAIL: <why>".

const Cmdline := preload("res://game/core/cmdline.gd")
const Gate := preload("res://tests/integration/gate_helper.gd")

var api := SocialApi.new()
var backend := ""
var http_key := ""
var tag := ""
var players := {}                    ## name → {token, user_id}
var _done := false
var _match_no := 0


func _ready() -> void:
	var args := Cmdline.current()
	backend = str(args.get("backend", "http://127.0.0.1:80"))
	http_key = str(args.get("http-key", ""))
	tag = str(args.get("tag", str(randi() % 100000)))
	BackendService.configure(backend)
	get_tree().create_timer(float(args.get("timeout", 300))).timeout.connect(func() -> void: _fail("timed out"))
	if http_key == "":
		return _fail("--http-key is required (the match report is sent like a game server sends it)")
	var why: String = await _run()
	if why != "":
		_fail(why)
		return
	print("ACCUSATION SMOKE PASS")
	_done = true
	get_tree().quit(0)


func _run() -> String:
	for n in ["alpha", "bravo"]:
		var w: String = await _sign_in(n)
		if w != "":
			return w
	# 1. Same match, two solo groups.
	var a: Dictionary = await _queue("alpha")
	if a.has("error"):
		return "alpha find_match: " + str(a.error)
	var b: Dictionary = await _queue("bravo")
	if b.has("error"):
		return "bravo find_match: " + str(b.error)
	print("ACCUSATION alpha %s · bravo %s · case %s" % [a.group_id, b.group_id, a.case_id])
	if a.case_id == "" or a.case_id != b.case_id or a.token != b.token:
		return "alpha and bravo should share one match and its case (%s / %s)" % [a.case_id, b.case_id]
	if a.group_id == b.group_id or not str(a.group_id).begins_with("solo_"):
		return "each solo player should be their own group (%s, %s)" % [a.group_id, b.group_id]
	var case_id := str(a.case_id)

	# 2. The match report, as the game server sends it.
	var drops: Array = (await _server_rpc("mystery_clue_drops", {"case_id": case_id})).get("drops", [])
	if drops.size() < 2:
		return "the case should have clue drops (got %d)" % drops.size()
	var events := []
	for d in drops:
		events.append({"type": "clue_secured", "clue_id": d.clueId, "group_id": b.group_id, "by": b.ticket})
	events.append({"type": "clue_secured", "clue_id": drops[0].clueId, "group_id": a.group_id, "by": a.ticket})
	var rep: Dictionary = await _report(a.token, case_id, [
		_row(b, 1, 1, true), _row(a, 0, 2, true)], events)
	if rep.has("error"):
		return "match report: " + str(rep.error)

	# 3. The boards.
	await _as("bravo")
	var bb: Dictionary = await api.board_get(case_id)
	if not bb.ok:
		return "bravo board_get: " + str(bb.error)
	if (bb.data.get("cards", []) as Array).size() != drops.size():
		return "bravo's board should show the %d clues bravo secured, not %d" % [drops.size(), (bb.data.cards as Array).size()]
	var slots: Array = (bb.data.get("sheet", {}) as Dictionary).get("slots", [])
	if slots.size() != 4 or slots.any(func(s: Dictionary) -> bool: return (s.get("candidates", []) as Array).size() < 2):
		return "the question sheet should have 4 questions with candidates"
	await _as("alpha")
	var ab: Dictionary = await api.board_get(case_id)
	if not ab.ok or (ab.data.get("cards", []) as Array).size() != 1:
		return "alpha's board should show only alpha's one clue (%s)" % ab
	if ab.data.get("answer") != null:
		return "an open board never shows the answer"

	# 4. alpha's accusations.
	var answer := {}
	for attempt in 3:
		var guess := {}
		for s in slots:
			guess[s.id] = s.candidates[attempt % (s.candidates as Array).size()].id
		var r: Dictionary = await api.board_propose(case_id, guess)
		if not r.ok:
			return "alpha accusation %d: %s" % [attempt + 1, r.error]
		var res: Dictionary = r.data.get("result", {}) if r.data.get("result") is Dictionary else {}
		print("ACCUSATION alpha try %d → %s, %s of %d right, %s tries left" % [attempt + 1, res.get("status"), res.get("right", "-"),
			int(res.get("of", 0)), res.get("attempts_left")])
		if res.is_empty():
			return "a solo proposal is the accusation: the reply should carry the result"
		if res.status == "solved" or res.status == "closed":
			if not res.get("answer") is Dictionary:
				return "a finished case shows its answer"
			for s in slots:
				answer[s.id] = str(res.answer[s.id].id)
			if res.status == "closed" and (res.get("missed", []) as Array).size() != drops.size() - 1:
				return "a closed case lists the clues alpha never secured (%s)" % [res.get("missed")]
			break
		if res.has("answer"):
			return "a wrong answer must never reveal the answer"
		if int(res.get("right", -1)) < 0 or int(res.get("right", 9)) >= 4 or int(res.attempts_left) != 2 - attempt:
			return "a wrong answer says only how many are right and counts the tries (%s)" % res
		if not res.get("wait_for_match", false):
			return "a wrong Clue Hunt answer waits for the next match"
		var again: Dictionary = await api.board_propose(case_id, guess)
		if again.ok:
			return "no second try before another match"
		var w: String = await _play_another_match("alpha")
		if w != "":
			return w
		await _as("alpha")
	if answer.is_empty():
		return "alpha's case should be finished after 3 tries"

	# 5. bravo solves it.
	await _as("bravo")
	var r2: Dictionary = await api.board_propose(case_id, answer)
	if not r2.ok:
		return "bravo accusation: " + str(r2.error)
	var res2: Dictionary = r2.data.get("result", {}) if r2.data.get("result") is Dictionary else {}
	print("ACCUSATION bravo → %s, reward %s, memory offer %s" % [res2.get("status"), res2.get("reward"), res2.get("memory_offer")])
	if res2.get("status") != "solved" or not res2.get("answer") is Dictionary:
		return "bravo should solve the case (%s)" % res2
	var reward: Dictionary = res2.get("reward", {}) if res2.get("reward") is Dictionary else {}
	if int(reward.get("xp", 0)) <= 0 or str(reward.get("reason", "")) != "":
		return "bravo secured the case's clues, so the Clue Hunt reward is paid (%s)" % reward
	if not res2.get("memory_offer", false):
		return "a solved case offers a private Memory Book entry"
	var again2: Dictionary = await api.board_get(case_id)
	if not again2.ok or again2.data.get("status") != "solved" or not again2.data.get("answer") is Dictionary:
		return "the solved board is read-only and shows the answer"
	return ""


func _row(p: Dictionary, team: int, place: int, out: bool) -> Dictionary:
	return {"ticket": p.ticket, "team": team, "placement": place, "extracted": out, "eliminations": 1, "downs": 1,
		"revives": 0, "cash": 1200 if out else 0, "alive_s": 40, "near_partner_s": 30, "group_id": p.group_id}


## alpha plays (is reported in) another Clue Hunt match, which lets the group try again.
func _play_another_match(n: String) -> String:
	var m: Dictionary = await _queue(n)
	if m.has("error"):
		return "%s re-queue: %s" % [n, m.error]
	var rep: Dictionary = await _report(m.token, str(m.case_id), [_row(m, 0, 3, false)], [])
	return "" if not rep.has("error") else "report of %s's next match: %s" % [n, rep.error]


func _sign_in(n: String) -> String:
	BackendService.device_id_override = "ci-accuse-%s-%s" % [n, tag]
	BackendService.session_token = ""
	if not await BackendService.sign_in_dev():
		return n + " sign-in"
	var gate: String = await Gate.pass_gate(api)
	if gate != "":
		return n + " " + gate
	var me: Dictionary = await api.profile_get()
	if not me.data.get("has_username", false) and not (await api.username_set("%sacc%s" % [n.left(3), tag])).ok:
		return n + " username_set"
	players[n] = {"token": BackendService.session_token, "user_id": BackendService.user_id}
	return ""


func _as(n: String) -> void:
	BackendService.session_token = players[n].token
	BackendService.user_id = players[n].user_id
	await get_tree().process_frame


## find_match {mode: clue_hunt} until a server is ready (solo: a bot partner after MM_SOLO_WAIT_S).
func _queue(n: String) -> Dictionary:
	await _as(n)
	for i in 90:                     # a server still finishing an earlier match frees up within ~30 s
		var r: Dictionary = await BackendService.call_rpc_ex("find_match", {"mode": "clue_hunt"})
		if not r.ok:
			return {"error": r.error}
		if typeof(r.data) == TYPE_DICTIONARY and r.data.has("host"):
			return r.data
		await get_tree().create_timer(1.0).timeout
	return {"error": "no match after 90 s"}


func _report(token: String, case_id: String, rows: Array, events: Array) -> Dictionary:
	_match_no += 1
	return await _server_rpc("match_result", {"match_id": "acc-%s-%d" % [tag, _match_no], "token": token,
		"mode": "clue_hunt", "teams": 6, "duration_s": 45, "case_id": case_id, "players": rows, "events": events})


## A call as a game server: runtime HTTP key, no player session.
func _server_rpc(name: String, payload: Dictionary) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = 10.0
	add_child(http)
	var err := http.request("%s/v2/rpc/%s?http_key=%s&unwrap" % [backend, name, http_key.uri_encode()],
		PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		http.queue_free()
		return {"error": "request %d" % err}
	var result: Array = await http.request_completed
	http.queue_free()
	var text := (result[3] as PackedByteArray).get_string_from_utf8()
	if int(result[1]) != 200:
		return {"error": "HTTP %d %s" % [result[1], text]}
	var reply: Variant = JSON.parse_string(text)
	return reply if typeof(reply) == TYPE_DICTIONARY else {}


func _fail(why: String) -> void:
	if _done:
		return
	_done = true
	print("ACCUSATION SMOKE FAIL: ", why)
	get_tree().quit(1)
