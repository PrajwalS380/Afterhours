extends Node
## One case end to end against a REAL Nakama (L-5, SYS-M6/M7; run by tools/ci/stack_smoke.sh):
## sign in → Case Files templates → start a case → keep it offline (CaseFileStore) → secure its clues as if found in
## the bot match → the real evidence board screen shows them → propose an accusation → agree → the server checks it.
## The app never knows the answer, so the test only checks the server's verdict has the right shape.
## godot --headless --path . res://tests/integration/case_smoke.tscn -- --backend http://127.0.0.1:80
## Prints "CASE SMOKE PASS" or "CASE SMOKE FAIL: <step>".

const Cmdline := preload("res://game/core/cmdline.gd")

var api := SocialApi.new()


func _ready() -> void:
	BackendService.configure(str(Cmdline.current().get("backend", "http://127.0.0.1:80")))
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _done("timed out"))
	_done(await _run())


func _done(problem: String) -> void:
	print("CASE SMOKE PASS" if problem == "" else "CASE SMOKE FAIL: " + problem)
	get_tree().quit(0 if problem == "" else 1)


func _run() -> String:
	BackendService.device_id_override = "ci-case-%05d" % (randi() % 100000)
	if not await BackendService.sign_in_dev():
		return "sign-in"
	var gate: String = await load("res://tests/integration/gate_helper.gd").pass_gate(api)
	if gate != "":
		return "gate: " + gate
	var t: Dictionary = await api.case_file_templates()
	if not t.ok or (t.data.get("templates", []) as Array).is_empty():
		return "case_file_templates: " + str(t.get("error", "empty"))
	var r: Dictionary = await api.case_file_start("pier4_breakin")
	if not r.ok:
		return "case_file_start: " + str(r.error)
	var c: Dictionary = r.data
	var store := CaseFileStore.new()
	store.dir = "user://ci_case_smoke"
	if not store.save_case(c):
		return "the app refused the server's case (shape changed?)"
	if c.has("answer") or c.has("rules"):
		return "the offline case carries the answer"
	var ids: Array = (c.clues as Array).map(func(x: Dictionary) -> String: return str(x.clueId))
	store.add_secured(str(c.case_id), ids)
	if not await store.sync(str(c.case_id), api):
		return "case_file_secure"
	# The real board screen against the real board.ts.
	var eb := EvidenceBoardScreen.new()
	eb.api = api
	eb.case_id = str(c.case_id)
	add_child(eb)
	for i in 120:
		await get_tree().process_frame
		if not eb.board.is_empty():
			break
	var cards: Array = eb.board.get("cards", [])
	if cards.size() != ids.size():
		return "board shows %d cards, %d secured" % [cards.size(), ids.size()]
	var slots: Array = eb.board.get("sheet", {}).get("slots", [])
	if slots.is_empty():
		return "board has no suspect sheet"
	for slot in slots:
		eb.picks[str(slot.id)] = str(slot.candidates[0].id)
	await eb.move_card(str(ids[0]), Vector2(500, 300))
	await eb.propose()
	# A group of one agrees with itself, so the server checks the answer at once; a duo or crew gets a vote first.
	if eb.board.get("proposal") is Dictionary:
		await eb.vote(true)
	elif not eb._message.text.contains("right") and not eb._message.text.contains("Solved"):
		return "proposal: " + eb._message.text
	var status: String = str(eb.board.get("status", ""))
	if status == "open" and int(eb.board.get("attempts_left", 3)) != 2:
		return "wrong answer didn't use an attempt (status %s, left %s)" % [status, eb.board.get("attempts_left")]
	if not status in ["open", "solved"]:
		return "unexpected status " + status
	print("CASE SMOKE verdict: %s · %s" % [status, eb._message.text])
	return ""
