class_name CrewScreen
extends Control
## Crews (CRW-001/002/003, Agent B's B-16): a named group of up to 30 players with a crew chat.
## No crew yet → create one (name + how people join), and crew invites from Alerts show here with Join / No thanks.
## In a crew → tabs: MEMBERS (roles; leaders/officers can invite connections, make officers, remove members),
## CHAT (same safety rules as one-to-one chat; refreshes while open) and REQUESTS (leaders/officers).
## Emits `closed`.

signal closed

enum Tab { MEMBERS, CHAT, REQUESTS }

const JOIN_MODES := [["request", "Ask to join"], ["open", "Anyone can join"], ["invite", "Invite only"]]
const ROLE_NAMES := {"leader": "Leader", "officer": "Officer", "member": "Member"}
const CHAT_REFRESH_S := 5.0

var api = SocialApi.new()
var crew := {}                       ## {} = not in a crew
var invites: Array = []              ## [{crew_id, name, from}]
var requests: Array = []
var messages: Array = []
var tab := Tab.MEMBERS
var join_mode := "request"
var chat_refresh_s := CHAT_REFRESH_S ## tests set 0
var _body: VBoxContainer
var _tabs: HBoxContainer
var _message: Label
var _name_input: LineEdit
var _chat_input: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Crew")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	p.body.add_child(_tabs)
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 8)
	p.body.add_child(_body)
	await reload()
	if chat_refresh_s > 0.0:
		var t := Timer.new()
		t.wait_time = chat_refresh_s
		t.autostart = true
		t.timeout.connect(func() -> void:
			if tab == Tab.CHAT and not crew.is_empty():
				await load_chat())
		add_child(t)


func reload() -> void:
	var r: Dictionary = await api.crew_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	crew = r.data.get("crew") if typeof(r.data.get("crew")) == TYPE_DICTIONARY else {}
	UiKit.set_message(_message, "")
	if crew.is_empty():
		await _load_invites()
	elif is_officer():
		var q: Dictionary = await api.crew_requests()
		requests = q.data.get("requests", []) if q.ok else []
	if tab == Tab.CHAT and not crew.is_empty():
		await load_chat()
	_render()


func is_officer() -> bool:
	return str(crew.get("my_role", "")) in ["leader", "officer"]


## Crew invites arrive as notifications (B-16); unread or read, the newest per crew.
func _load_invites() -> void:
	invites = []
	var r: Dictionary = await api.notifications_list()
	if not r.ok:
		return
	var seen := {}
	for n in r.data.get("items", []):
		if str(n.get("type", "")) != "crew_invite":
			continue
		var d: Dictionary = n.get("data", {})
		var id := str(d.get("crew_id", ""))
		if id != "" and not seen.has(id):
			seen[id] = true
			invites.append({"crew_id": id, "name": str(d.get("name", "a crew")), "from": n.get("from", {})})


func _render() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	for c in _body.get_children():
		c.queue_free()
	if crew.is_empty():
		_render_no_crew()
		return
	var names := {Tab.MEMBERS: "Members %d/%d" % [int(crew.get("size", 0)), int(crew.get("max", 30))], Tab.CHAT: "Chat"}
	if is_officer():
		names[Tab.REQUESTS] = "Requests (%d)" % requests.size() if not requests.is_empty() else "Requests"
	for t in names:
		var b := UiKit.button(names[t], 19, func() -> void: await open_tab(t))
		b.toggle_mode = true
		b.button_pressed = t == tab
		_tabs.add_child(b)
	_body.add_child(UiKit.label("%s · %s" % [str(crew.get("name", "")), _join_text(str(crew.get("join", "")))], 26, UiKit.NEON))
	match tab:
		Tab.MEMBERS: _render_members()
		Tab.CHAT: _render_chat()
		Tab.REQUESTS: _render_requests()


func open_tab(t: Tab) -> void:
	tab = t
	if t == Tab.CHAT:
		await load_chat()
	_render()


func _join_text(mode: String) -> String:
	for m in JOIN_MODES:
		if m[0] == mode:
			return m[1]
	return mode


func _render_no_crew() -> void:
	for inv in invites:
		var id := str(inv.crew_id)
		var row := _row("%s invited you to %s" % [str(inv.from.get("username", "Someone")), str(inv.name)])
		row.add_child(UiKit.button("Join", 18, func() -> void: await respond_invite(id, true)))
		row.add_child(UiKit.button("No thanks", 18, func() -> void: await respond_invite(id, false)))
	_body.add_child(UiKit.section("Start a crew"))
	_body.add_child(UiKit.label("Up to 30 players. Pick a name (3–20 letters or numbers) and how people join.", 18, UiKit.MUTED))
	_name_input = LineEdit.new()
	_name_input.placeholder_text = UiKit.t("Crew name")
	_name_input.max_length = 20
	_name_input.custom_minimum_size = Vector2(0, 60)
	_name_input.add_theme_font_size_override("font_size", 22)
	_body.add_child(_name_input)
	_body.add_child(UiKit.choice(JOIN_MODES.map(func(m: Array) -> String: return m[0]),
		JOIN_MODES.map(func(m: Array) -> String: return m[1]), join_mode, func(v: String) -> void: join_mode = v))
	_body.add_child(UiKit.button("Create crew", 22, func() -> void: await create(_name_input.text)))


func invite_to_party(user_id: String) -> void:
	var r: Dictionary = await api.party_invite(user_id)
	UiKit.set_message(_message, "Party invite sent." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


func _render_members() -> void:
	var me := BackendService.user_id
	for m in crew.get("members", []):
		var uid := str(m.get("user_id", ""))
		var role := str(m.get("role", "member"))
		var row := _row("%s%s" % [str(m.get("username", "?")), "  (you)" if uid == me else ""])
		row.add_child(UiKit.label(ROLE_NAMES.get(role, role), 18, UiKit.CYAN if role != "member" else UiKit.MUTED))
		if uid != me:   # MM-004: any crewmate can be invited to play
			row.add_child(UiKit.button("Invite to party", 16, func() -> void: await invite_to_party(uid)))
		if uid == me or role == "leader" or not is_officer():
			continue
		if str(crew.my_role) == "leader":
			var to := "member" if role == "officer" else "officer"
			row.add_child(UiKit.button(UiKit.t("Make %s") % to, 16, func() -> void: await set_role(uid, to)))
		if str(crew.my_role) == "leader" or role == "member":
			row.add_child(UiKit.button("Remove", 16, func() -> void: await kick(uid)))
	if is_officer():
		_body.add_child(UiKit.label("Invite people from People → Connections: open their card and tap Invite to crew.", 17, UiKit.MUTED))
	var leave := UiKit.button("Leave crew", 19, func() -> void: await leave_crew())
	leave.add_theme_color_override("font_color", UiKit.BAD)
	_body.add_child(leave)


func _render_requests() -> void:
	if requests.is_empty():
		_body.add_child(UiKit.label("No one is waiting to join.", 18, UiKit.MUTED))
	for r in requests:
		var who: Dictionary = r.get("user", {})
		var uid := str(who.get("user_id", ""))
		var row := _row(str(who.get("username", "?")) + " wants to join")
		row.add_child(UiKit.button("Accept", 18, func() -> void: await respond_request(uid, true)))
		row.add_child(UiKit.button("Decline", 18, func() -> void: await respond_request(uid, false)))


func _render_chat() -> void:
	if messages.is_empty():
		_body.add_child(UiKit.label("No messages yet. Say hi to your crew!", 18, UiKit.MUTED))
	for m in messages:
		var mine: bool = m.get("from_me", false)
		var who := "You" if mine else str((m.get("from", {}) as Dictionary).get("username", "?"))
		var l := UiKit.label("%s: %s" % [who, str(m.get("text", ""))], 19, UiKit.CYAN if mine else UiKit.TEXT)
		_body.add_child(l)
		if not mine and str(m.get("warning", "")) == "scam":
			_body.add_child(UiKit.label("⚠ Looks like a request for money. Never send money to people you met in the game.", 16, UiKit.WARN))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = UiKit.t("Message your crew")
	_chat_input.max_length = 500
	_chat_input.custom_minimum_size = Vector2(0, 60)
	_chat_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_input.add_theme_font_size_override("font_size", 20)
	_chat_input.text_submitted.connect(func(t: String) -> void: await send(t))
	row.add_child(_chat_input)
	row.add_child(UiKit.button("Send", 20, func() -> void: await send(_chat_input.text)))


func _row(text: String) -> HBoxContainer:
	var card := UiKit.card()
	_body.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var l := UiKit.label(text, 20, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


func _done(r: Dictionary, ok_text := "") -> bool:
	UiKit.set_message(_message, ok_text if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)
	return r.ok


func create(name: String) -> void:
	if await _done(await api.crew_create(name.strip_edges(), join_mode), "Crew created!"):
		await reload()


func respond_invite(crew_id: String, accept: bool) -> void:
	if await _done(await api.crew_invite_respond(crew_id, accept), "Welcome to the crew!" if accept else ""):
		invites = invites.filter(func(i: Dictionary) -> bool: return i.crew_id != crew_id)
		await reload()


func respond_request(user_id: String, accept: bool) -> void:
	if await _done(await api.crew_request_respond(user_id, accept)):
		await reload()


func set_role(user_id: String, role: String) -> void:
	if await _done(await api.crew_role(user_id, role)):
		await reload()


func kick(user_id: String) -> void:
	if await _done(await api.crew_kick(user_id)):
		await reload()


func leave_crew() -> void:
	if await _done(await api.crew_leave(), "You left the crew."):
		tab = Tab.MEMBERS
		await reload()


func load_chat() -> void:
	var r: Dictionary = await api.crew_chat_history()
	if r.ok:
		messages = r.data.get("messages", [])
		if tab == Tab.CHAT and is_inside_tree():
			_render()


func send(text: String) -> void:
	if text.strip_edges() == "":
		return
	if await _done(await api.crew_chat_send(text.strip_edges())):
		await load_chat()
