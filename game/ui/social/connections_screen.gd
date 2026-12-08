class_name ConnectionsScreen
extends Control
## Connections (CON-004…008), incoming requests (CON-005) and recently played (CON-007), with block and
## report on every person (SAF-001/003). No rewards anywhere (CON-009). Emits `closed`.

signal closed

enum Tab { CONNECTIONS, REQUESTS, RECENT, CHATS }

var api = SocialApi.new()
var tab: Tab = Tab.CONNECTIONS
var rows: Array = []                 ## data shown in the current tab (tests read it)
var _list: VBoxContainer
var _message: Label
var _tab_buttons: Array[Button] = []
var _dialog: ReportDialog
var calls_off: Array = []            ## PHN-008: people whose calls this player switched off (from dnd_get)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("People")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	var body: VBoxContainer = p.body
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for t in [[Tab.CHATS, "Chats"], [Tab.CONNECTIONS, "Connections"], [Tab.REQUESTS, "Requests"], [Tab.RECENT, "Recently played"]]:
		var b := UiKit.button(t[1], 21)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = t[0] == tab
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var which: Tab = t[0]
		b.pressed.connect(func() -> void: show_tab(which))
		tabs.add_child(b)
		_tab_buttons.append(b)
	var dates_button := UiKit.button("Dates", 21, func() -> void: open_dates())
	dates_button.add_theme_color_override("font_color", UiKit.NEON)
	tabs.add_child(dates_button)
	var crew_button := UiKit.button("Crew", 21, func() -> void: open_crew())
	crew_button.add_theme_color_override("font_color", UiKit.CYAN)
	tabs.add_child(crew_button)
	var discover_button := UiKit.button("Discover", 21, func() -> void: open_discovery())   # B-20
	tabs.add_child(discover_button)
	body.add_child(tabs)
	_message = UiKit.label("", 19, UiKit.MUTED)
	body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	body.add_child(_list)
	await show_tab(tab)


func show_tab(t: Tab) -> void:
	tab = t
	var order := [Tab.CHATS, Tab.CONNECTIONS, Tab.REQUESTS, Tab.RECENT]
	for i in _tab_buttons.size():
		_tab_buttons[i].set_pressed_no_signal(order[i] == t)
	for c in _list.get_children():
		c.queue_free()
	rows = []
	UiKit.set_message(_message, "Loading…")
	var r: Dictionary
	match t:
		Tab.CONNECTIONS: r = await api.connection_list()
		Tab.REQUESTS: r = await api.connection_requests_incoming()
		Tab.RECENT: r = await api.recently_played()
		Tab.CHATS: r = await api.chat_threads()
	if t == Tab.CONNECTIONS and api.has_method("dnd_get"):
		var dnd: Dictionary = await api.dnd_get()
		if dnd.ok:
			calls_off = dnd.data.get("calls_off", [])
	if tab != t:
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	match t:
		Tab.CONNECTIONS: rows = r.data.get("connections", [])
		Tab.REQUESTS: rows = r.data.get("requests", [])
		Tab.RECENT: rows = r.data.get("players", [])
		Tab.CHATS: rows = r.data.get("threads", [])
	UiKit.set_message(_message, _empty_text(t) if rows.is_empty() else "")
	for row in rows:
		_list.add_child(_row(row))


func _empty_text(t: Tab) -> String:
	match t:
		Tab.CONNECTIONS: return "No connections yet. Play LAST CALL, then connect with people you liked playing with."
		Tab.REQUESTS: return "No requests waiting."
		Tab.CHATS: return "No chats yet. Message one of your connections."
	return "Nobody yet — people you play with online show up here for 7 days."


func _row(d: Dictionary) -> Control:
	var card := UiKit.card()
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	card.add_child(line)
	var who: Dictionary = d.get("from", d.get("with", d))   # requests: "from"; chat threads: "with"
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var uid := str(who.get("user_id", ""))
	var name := str(who.get("username", ""))
	info.add_child(UiKit.name_button(str(who.get("username", "?")), 24, func() -> void: open_card(uid, str(d.get("match_id", "")))))
	info.add_child(UiKit.label(_detail(d), 17, UiKit.MUTED))
	line.add_child(info)
	match tab:
		Tab.CHATS:
			line.add_child(_small("Open", func() -> void: open_chat(uid, name)))
		Tab.CONNECTIONS:
			line.add_child(_small("Message", func() -> void: open_chat(uid, name)))
			line.add_child(_small("Allow calls" if calls_off.has(uid) else "Calls off", func() -> void: await set_calls_off(uid, not calls_off.has(uid))))
			line.add_child(_small("Remove", func() -> void: await remove(uid)))
		Tab.REQUESTS:
			line.add_child(_small("Accept", func() -> void: await respond(str(d.request_id), true)))
			line.add_child(_small("Decline", func() -> void: await respond(str(d.request_id), false)))
		Tab.RECENT:
			if d.get("can_request", false) and not d.get("connected", false):
				line.add_child(_small("Connect", func() -> void: await connect_to(uid, str(d.get("match_id", "")))))
	line.add_child(_small("Block", func() -> void: open_dialog(uid, name, "", true)))
	line.add_child(_small("Report", func() -> void: open_dialog(uid, name, str(d.get("match_id", "")), false)))
	return card


func _detail(d: Dictionary) -> String:
	match tab:
		Tab.CONNECTIONS:
			var parts := []
			if d.has("chemistry"):
				parts.append("Chemistry %d%%" % int(d.chemistry))
			if d.has("status"):
				parts.append(str(d.status).replace("_", " "))
			return " · ".join(parts) if not parts.is_empty() else "Connected"
		Tab.REQUESTS:
			return "Wants to connect"
		Tab.CHATS:
			var unread := int(d.get("unread", 0))
			var last := str(d.get("last_text", ""))
			return ("%d new · " % unread if unread > 0 else "") + (last if last.length() <= 60 else last.substr(0, 57) + "…")
		Tab.RECENT:
			var role := "Teammate" if str(d.get("role", "")) == "teammate" else "Opponent"
			return "%s · %s" % [role, "connected" if d.get("connected", false) else _ago(int(d.get("at", 0)))]
	return ""


static func _ago(ms: int) -> String:
	if ms <= 0:
		return "recently"
	var mins := int((Time.get_unix_time_from_system() * 1000.0 - ms) / 60000.0)
	if mins < 60:
		return "%d min ago" % maxi(mins, 1)
	if mins < 48 * 60:
		return "%d h ago" % (mins / 60)
	return "%d days ago" % (mins / 1440)


func _small(text: String, action: Callable) -> Button:
	var b := UiKit.button(text, 18, action)
	b.custom_minimum_size = Vector2(120, 56)
	return b


# ---------------------------------------------------------------- actions (also called by tests)

func respond(request_id: String, accept: bool) -> void:
	var r: Dictionary = await api.connection_respond(request_id, accept)
	await show_tab(tab)
	if r.ok and accept and r.data.get("connected", false):
		UiKit.set_message(_message, "Connected!", UiKit.OK)
	elif not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)


func connect_to(user_id: String, match_id := "") -> void:
	var r: Dictionary = await api.connection_request(user_id, match_id)
	await show_tab(tab)
	if r.ok:
		UiKit.set_message(_message, "Connected!" if r.data.get("connected", false) else "Request sent.", UiKit.OK)
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


func remove(user_id: String) -> void:
	var r: Dictionary = await api.connection_remove(user_id)
	await show_tab(tab)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)


## PHN-008 AC1: switch calls off (or back on) from one person. Saved on the server (dnd_set); the server's
## socCallAllowed refuses their calls. They are not told.
func set_calls_off(user_id: String, off: bool) -> void:
	var r: Dictionary = await api.dnd_set({"calls_off_add": user_id} if off else {"calls_off_remove": user_id})
	if r.ok:
		calls_off = r.data.get("calls_off", calls_off)
	await show_tab(tab)
	if r.ok:
		UiKit.set_message(_message, "Calls from them are off. They won't be told." if off else "Calls from them are allowed again.", UiKit.OK)
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


## Date invites and upcoming dates (B-14) open over this page.
func open_dates() -> DatesScreen:
	var d := DatesScreen.new()
	d.api = api
	add_child(d)
	d.closed.connect(d.queue_free)
	return d


## Discovery (B-20) opens over this page.
func open_discovery() -> DiscoveryScreen:
	var d := DiscoveryScreen.new()
	d.api = api
	add_child(d)
	d.closed.connect(d.queue_free)
	return d


## Crews (B-16) open over this page.
func open_crew() -> CrewScreen:
	var c := CrewScreen.new()
	c.api = api
	add_child(c)
	c.closed.connect(c.queue_free)
	return c


func open_card(user_id: String, match_id := "") -> PlayerCard:
	var card := PlayerCard.new()
	card.api = api
	card.user_id = user_id
	card.match_id = match_id
	add_child(card)
	card.closed.connect(func() -> void:
		card.queue_free()
		await show_tab(tab))
	card.chat_requested.connect(func(uid: String, name: String) -> void:
		card.queue_free()
		open_chat(uid, name))
	return card


func open_chat(user_id: String, name: String) -> ChatScreen:
	var chat := ChatScreen.new()
	chat.api = api
	chat.other_id = user_id
	chat.other_name = name
	add_child(chat)
	chat.closed.connect(func() -> void:
		chat.queue_free()
		await show_tab(tab))
	return chat


func open_dialog(user_id: String, name: String, match_id: String, block_only: bool) -> ReportDialog:
	if _dialog and is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = ReportDialog.new()
	_dialog.api = api
	_dialog.target_id = user_id
	_dialog.target_name = name
	_dialog.match_id = match_id
	_dialog.block_only = block_only
	add_child(_dialog)
	_dialog.closed.connect(_dialog.queue_free)
	_dialog.done.connect(func(blocked: bool) -> void:
		_dialog.queue_free()
		await show_tab(tab)
		UiKit.set_message(_message, ("Blocked. " if blocked else "") + ("" if block_only else "Thanks — our team will review your report."), UiKit.OK))
	return _dialog
