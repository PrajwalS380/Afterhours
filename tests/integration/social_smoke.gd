extends Node
## End-to-end social test (Step 2.1) against a REAL Nakama (run by tools/ci/stack_smoke.sh):
## two players sign in from the app code, pick usernames, connect, then one blocks and reports the other.
## godot --headless --path . res://tests/integration/social_smoke.tscn -- --backend http://127.0.0.1:80
## Prints "SOCIAL SMOKE PASS" or "SOCIAL SMOKE FAIL: <step>".

const Cmdline := preload("res://game/core/cmdline.gd")

var api := SocialApi.new()
var _tag := ""


func _ready() -> void:
	var args := Cmdline.current()
	BackendService.configure(str(args.get("backend", "http://127.0.0.1:80")))
	_tag = str(randi() % 100000).pad_zeros(5)
	get_tree().create_timer(90.0).timeout.connect(func() -> void: _fail("timed out"))
	var problem := await _run()
	if problem == "":
		print("SOCIAL SMOKE PASS")
		get_tree().quit(0)
	else:
		_fail(problem)


func _fail(why: String) -> void:
	print("SOCIAL SMOKE FAIL: ", why)
	get_tree().quit(1)


func _as(device: String) -> bool:
	BackendService.device_id_override = "ci-social-%s-%s" % [device, _tag]
	if not await BackendService.sign_in_dev():
		return false
	return await load("res://tests/integration/gate_helper.gd").pass_gate(api) == ""


func _run() -> String:
	var alpha := "alpha_" + _tag
	var bravo := "bravo_" + _tag
	# 1. Alpha signs in fresh: no username yet; rules apply.
	if not await _as("a"):
		return "alpha sign-in: " + BackendService.status_message
	var a_id := BackendService.user_id
	var me := await api.profile_get()
	if not me.ok or me.data.get("has_username", true):
		return "a new player should have no username yet: %s" % me
	var short := await api.username_check("ab")
	if not short.ok or short.data.get("available", true):
		return "2-letter username should be refused: %s" % short
	var set_a := await api.username_set(alpha)
	if not set_a.ok:
		return "alpha username_set: %s" % set_a.error
	# 2. Bravo: alpha's name is taken; opens requests to everyone.
	if not await _as("b"):
		return "bravo sign-in"
	var b_id := BackendService.user_id
	var taken := await api.username_check(alpha.to_upper())
	if not taken.ok or taken.data.get("available", true):
		return "taken name (any case) should be unavailable: %s" % taken
	if not (await api.username_set(bravo)).ok:
		return "bravo username_set"
	if not (await api.privacy_set({"connection_requests": "everyone"})).ok:
		return "bravo privacy_set"
	# 3. Alpha sends a connection request; bravo accepts.
	await _as("a")
	var req := await api.connection_request(b_id)
	if not req.ok:
		return "connection_request: %s" % req.error
	await _as("b")
	var incoming := await api.connection_requests_incoming()
	var reqs: Array = incoming.data.get("requests", []) if incoming.ok else []
	if reqs.size() != 1 or str(reqs[0].from.username) != alpha:
		return "bravo should see alpha's request: %s" % incoming
	var alerts := await api.notifications_list()
	if not alerts.ok or not (alerts.data.get("items", []) as Array).any(func(it: Dictionary) -> bool: return it.type == "connection_request"):
		return "bravo should have a connection_request alert: %s" % alerts
	var prog := await api.progress_get()
	if not prog.ok or int(prog.data.get("level", 0)) < 1:
		return "progress_get: %s" % prog
	var answer := await api.connection_respond(str(reqs[0].request_id), true)
	if not answer.ok or not answer.data.get("connected", false):
		return "accept: %s" % answer
	# 4. Both see the connection; alpha sees bravo's profile.
	await _as("a")
	var list := await api.connection_list()
	if not list.ok or not list.data.connections.any(func(c: Dictionary) -> bool: return c.user_id == b_id):
		return "alpha's connections should include bravo: %s" % list
	var bp := await api.profile_get(b_id)
	if not bp.ok or not bp.data.get("found", false) or str(bp.data.username) != bravo:
		return "bravo's profile: %s" % bp
	# 4b. Chat (Agent B's B-6): alpha writes, bravo reads; a money request carries a scam warning.
	if not (await api.chat_send(b_id, "gg! rematch later?")).ok:
		return "chat_send"
	if not (await api.chat_send(b_id, "send me 500 rs on gpay pls urgent")).ok:
		return "chat_send scam"
	await _as("b")
	var hist := await api.chat_history(a_id)
	var msgs: Array = hist.data.get("messages", []) if hist.ok else []
	if msgs.size() != 2 or str(msgs[0].text) != "gg! rematch later?":
		return "bravo should read alpha's messages: %s" % hist
	if str(msgs[1].get("warning", "")) != "scam":
		return "the money request should carry a scam warning: %s" % msgs[1]
	var threads := await api.chat_threads()
	if not threads.ok or threads.data.threads.size() != 1:
		return "bravo should have one chat thread: %s" % threads
	await _as("a")
	# 5. Alpha blocks bravo: bravo can no longer see alpha, and the connection is gone for both.
	if not (await api.block(b_id)).ok:
		return "block"
	if not (await api.report(b_id, "other", "CI test report")).ok:
		return "report"
	await _as("b")
	var ap := await api.profile_get(a_id)
	if not ap.ok or ap.data.get("found", true):
		return "a blocked player must look like they don't exist: %s" % ap
	var blist := await api.connection_list()
	if not blist.ok or blist.data.connections.any(func(c: Dictionary) -> bool: return c.user_id == a_id):
		return "the connection must be gone after the block: %s" % blist
	# 6. Presence works.
	if not (await api.presence_update("online")).ok:
		return "presence_update"
	return ""
