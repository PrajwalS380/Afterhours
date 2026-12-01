extends Node
## Screen ↔ server contract test against a REAL Nakama (run by tools/ci/stack_smoke.sh). Every Stage 2 screen
## was unit-tested with a fake server; this drives the real screen code against Agent B's real RPCs, so a renamed
## field or a changed reply shape fails CI instead of silently showing an empty screen.
## godot --headless --path . res://tests/integration/contract_smoke.tscn -- --backend http://127.0.0.1:80
## Prints "CONTRACT SMOKE PASS" or "CONTRACT SMOKE FAIL: <step>".

const Cmdline := preload("res://game/core/cmdline.gd")

var api := SocialApi.new()
var _tag := ""
var a_id := ""
var b_id := ""
var alpha := ""
var bravo := ""


func _ready() -> void:
	var args := Cmdline.current()
	BackendService.configure(str(args.get("backend", "http://127.0.0.1:80")))
	_tag = str(randi() % 100000).pad_zeros(5)
	get_tree().create_timer(120.0).timeout.connect(func() -> void: _fail("timed out"))
	var problem := await _run()
	if problem == "":
		print("CONTRACT SMOKE PASS")
		get_tree().quit(0)
	else:
		_fail(problem)


func _fail(why: String) -> void:
	print("CONTRACT SMOKE FAIL: ", why)
	get_tree().quit(1)


func _as(device: String) -> bool:
	BackendService.device_id_override = "ci-contract-%s-%s" % [device, _tag]
	if not await BackendService.sign_in_dev():
		return false
	return await load("res://tests/integration/gate_helper.gd").pass_gate(api) == ""


## Adds a screen with the real API and waits until its first load is done.
func _open(screen: Control) -> Control:
	screen.api = api
	add_child(screen)
	for i in 120:
		await get_tree().process_frame
		var msg: Variant = screen.get("_message")
		if msg is Label and (msg as Label).text != "Loading…":
			break
	return screen


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func _run() -> String:
	alpha = "ca_" + _tag
	bravo = "cb_" + _tag
	# Two fresh adults with usernames, connected to each other.
	if not await _as("a"):
		return "alpha sign-in"
	a_id = BackendService.user_id
	if not (await api.username_set(alpha)).ok:
		return "alpha username"
	if not await _as("b"):
		return "bravo sign-in"
	b_id = BackendService.user_id
	if not (await api.username_set(bravo)).ok or not (await api.privacy_set({"connection_requests": "everyone"})).ok:
		return "bravo username/privacy"
	await _as("a")
	if not (await api.connection_request(b_id)).ok:
		return "connection_request"
	await _as("b")
	var reqs: Dictionary = await api.connection_requests_incoming()
	if not reqs.ok or reqs.data.requests.is_empty() or not (await api.connection_respond(str(reqs.data.requests[0].request_id), true)).ok:
		return "accept connection: %s" % reqs
	for step in [_store, _account, _live_ops, _party, _crew, _reveal, _dates, _mod_and_history]:
		var problem: String = await step.call()
		if problem != "":
			return problem
	return ""


func _store() -> String:
	await _as("a")
	var s: StoreScreen = await _open(StoreScreen.new())
	if s.items.is_empty() or not s.items.all(func(it: Dictionary) -> bool: return it.has("id") and it.has("price") and it.has("type")):
		return "store items: %s" % [s.items]
	if not _labels(s).has(StoreScreen.coin_text(s.balance)):
		return "store balance label"
	var before := s.balance
	await s.claim_daily()
	if s.balance <= before:
		return "daily coins didn't raise the balance: %s → %s (%s)" % [before, s.balance, s._message.text]
	var dear: Dictionary = s.items.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return a if int(a.price) > int(b.price) else b)
	await s.buy(str(dear.id))
	if s.owned.has(dear.id) or s._message.text == "":
		return "buying something too expensive must fail with a message: %s" % s._message.text
	s.free()
	return ""


func _account() -> String:
	var s: AccountScreen = await _open(AccountScreen.new())
	if not s.trust.has("level") or typeof(s.trust.get("gates")) != TYPE_DICTIONARY:
		return "trust_get shape: %s" % s.trust
	if typeof(s.restrictions.get("bans")) != TYPE_ARRAY:
		return "my_restrictions shape: %s" % s.restrictions
	if not _labels(s).has("Trust Level %d of 5" % int(s.trust.level)):
		return "trust card label"
	await s.download()
	if not s.exported_text.contains(alpha):
		return "export should contain my username: %s" % s._message.text
	s.free()
	return ""


func _live_ops() -> String:
	await LiveOps.fetch_config()
	if typeof(LiveOps.config.get("values")) != TYPE_DICTIONARY or typeof(LiveOps.config.get("flags")) != TYPE_DICTIONARY:
		return "config_get shape: %s" % LiveOps.config
	var t: Dictionary = await BackendService.call_rpc_ex("track", {"events": [{"name": "app_open", "props": {}}]})
	if not t.ok:
		return "track: %s" % t
	return ""


func _party() -> String:
	await _as("a")
	var pa: PartyScreen = await _open(PartyScreen.new())
	pa.poll_s = 0.0
	if not pa.people.any(func(p: Dictionary) -> bool: return p.user_id == b_id):
		return "party invite list should include my connection: %s" % [pa.people]
	await pa.invite(b_id)
	if not pa._message.text.begins_with("Invite sent"):
		return "party_invite: %s" % pa._message.text
	pa.free()
	await _as("b")
	var pb := PartyScreen.new()
	pb.poll_s = 0.0
	pb = await _open(pb)
	if pb.invites.size() != 1 or str(pb.invites[0].from.username) != alpha:
		return "bravo should see alpha's party invite: %s" % [pb.invites]
	await pb.accept(str(pb.invites[0].invite_id))
	if (pb.party.get("members", []) as Array).size() != 2:
		return "party after accept: %s" % pb.party
	await pb.set_ready(true)
	pb.free()
	await _as("a")
	var pa2 := PartyScreen.new()
	pa2.poll_s = 0.0
	var started := [false]
	pa2.start.connect(func() -> void: started[0] = true)
	pa2 = await _open(pa2)
	await pa2.set_ready(true)
	if not started[0]:
		return "both ready should start matchmaking: %s" % pa2.party
	await pa2.leave()
	pa2.free()
	return ""


func _crew() -> String:
	var c: CrewScreen = await _open(CrewScreen.new())
	c.chat_refresh_s = 0.0
	await c.create("Crew %s" % _tag)
	if str(c.crew.get("my_role", "")) != "leader":
		return "crew_create: %s / %s" % [c._message.text, c.crew]
	if not (await api.crew_invite(b_id)).ok:
		return "crew_invite"
	c.free()
	await _as("b")
	var cb: CrewScreen = await _open(CrewScreen.new())
	await cb.reload()   # the invite list loads after the first message clears
	if cb.invites.size() != 1 or str(cb.invites[0].name) != "Crew %s" % _tag:
		return "bravo should see the crew invite (from notifications): %s" % [cb.invites]
	await cb.respond_invite(str(cb.invites[0].crew_id), true)
	if int(cb.crew.get("size", 0)) != 2:
		return "crew after joining: %s" % cb.crew
	await cb.open_tab(CrewScreen.Tab.CHAT)
	await cb.send("hello crew")
	if not cb.messages.any(func(m: Dictionary) -> bool: return m.get("from_me", false) and str(m.text) == "hello crew"):
		return "crew chat: %s" % [cb.messages]
	cb.free()
	await _as("a")
	var ca: CrewScreen = await _open(CrewScreen.new())
	await ca.load_chat()
	if not ca.messages.any(func(m: Dictionary) -> bool: return str((m.get("from", {}) as Dictionary).get("username", "")) == bravo):
		return "alpha should read bravo's crew message: %s" % [ca.messages]
	ca.free()
	return ""


func _reveal() -> String:
	var r := RevealScreen.new()
	r.other_id = b_id
	r.other_name = bravo
	r = await _open(r)
	if int(r.state.get("level", 0)) < 1 or not r.state.has("mine"):
		return "reveal_get: %s" % r.state
	await r.set_level(2)
	if not r._message.text.begins_with("Asked") and r._message.text != "Saved.":
		return "reveal_set: %s" % r._message.text
	r.free()
	return ""


func _dates() -> String:
	var d: DatesScreen = await _open(DatesScreen.new())
	if d._message.text != "":
		return "date_list: %s" % d._message.text
	d.free()
	# New players are below Trust Level 2: the invite must be refused with a readable reason, not an internal error.
	var inv: Dictionary = await api.date_invite(b_id, "rooftop")
	if inv.ok or str(inv.error).length() < 5 or str(inv.error).contains("Error"):
		return "date_invite for new players should be refused politely: %s" % inv
	return ""


func _mod_and_history() -> String:
	var m: ModToolsScreen = await _open(ModToolsScreen.new())
	if m._message.text == "" or m.reports.size() > 0:
		return "moderator tools must refuse non-admins: %s" % m._message.text
	m.free()
	var h: MatchHistoryScreen = await _open(MatchHistoryScreen.new())
	if h._message.text != "No online matches yet.":
		return "match history: %s" % h._message.text
	h.free()
	return ""
