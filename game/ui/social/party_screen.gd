class_name PartyScreen
extends Control
## Party (MM-004, Agent B's B-9): invite a connection or a recent teammate, accept invites, then a ready check.
## When everyone in a full party has tapped Ready, every member's app starts matchmaking by itself (`start`),
## so nobody waits on a "leader". Refreshes every POLL_S while open. Emits `closed` or `start`.

signal closed
signal start
signal private_room                  ## MM-007: "Private room with a code" (more than a duo)

const POLL_S := 2.0

## Set after "Play again" formed a party: the lobby opens the party screen when it next appears.
static var open_on_menu := false

var api = SocialApi.new()
var party := {}                      ## {} = not in a party
var invites: Array = []
var people: Array = []               ## who I can invite: connections + recent teammates
var poll_s := POLL_S                 ## tests set 0 (no timer)
var _body: VBoxContainer
var _message: Label
var _started := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Party")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload(true)
	if poll_s > 0.0:
		var t := Timer.new()
		t.wait_time = poll_s
		t.autostart = true
		t.timeout.connect(func() -> void: await reload(false))
		add_child(t)


func reload(with_people: bool) -> void:
	var r: Dictionary = await api.party_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	party = r.data.get("party", {}) if typeof(r.data.get("party")) == TYPE_DICTIONARY else {}
	invites = r.data.get("invites", [])
	if with_people and party.is_empty():
		await _load_people()
	if with_people and api.has_method("list_mutes"):
		await MuteList.refresh(api)
	_render()
	if everyone_ready(party) and not _started:
		_started = true
		start.emit()


## A full party where every member tapped Ready.
static func everyone_ready(p: Dictionary) -> bool:
	var members: Array = p.get("members", [])
	return members.size() >= int(p.get("max", 2)) and members.all(func(m: Dictionary) -> bool: return m.get("ready", false))


func _load_people() -> void:
	var seen := {}
	people = []
	var c: Dictionary = await api.connection_list()
	var rp: Dictionary = await api.recently_played()
	var rows: Array = (c.data.get("connections", []) if c.ok else []) + \
		(rp.data.get("players", []) if rp.ok else []).filter(func(x: Dictionary) -> bool: return str(x.get("role", "")) == "teammate")
	for row in rows:
		var who: Dictionary = row
		var uid := str(who.get("user_id", ""))
		if uid != "" and not seen.has(uid):
			seen[uid] = true
			people.append({"user_id": uid, "username": str(who.get("username", "?"))})


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	UiKit.set_message(_message, "")
	for inv in invites:
		var from: Dictionary = inv.get("from", {})
		var id := str(inv.get("invite_id", ""))
		var row := _row("%s invited you to their party" % str(from.get("username", "?")))
		row.add_child(UiKit.button("Join", 18, func() -> void: await accept(id)))
		row.add_child(UiKit.button("No thanks", 18, func() -> void: await decline(id)))
	if party.is_empty():
		var pr := UiKit.button("Bigger group? Make or join a private room with a code", 19, func() -> void: private_room.emit())
		pr.name = "PrivateRoom"
		_body.add_child(pr)
		_body.add_child(UiKit.section("Invite someone"))
		if people.is_empty():
			_body.add_child(UiKit.label("You can invite your connections and recent teammates. Play a match online to meet people.", 18, UiKit.MUTED))
		for person in people:
			var uid := str(person.user_id)
			var row := _row(str(person.username))
			row.add_child(UiKit.button("Invite", 18, func() -> void: await invite(uid)))
		return
	_body.add_child(UiKit.section("Your party"))
	var me := BackendService.user_id
	var my_ready := false
	for m in party.get("members", []):
		var line := "%s%s" % [str(m.get("username", "?")), "  (you)" if str(m.get("user_id", "")) == me else ""]
		var row := _row(line)
		row.add_child(UiKit.label("Ready ✓" if m.get("ready", false) else "Not ready", 18, UiKit.OK if m.get("ready", false) else UiKit.MUTED))
		var mid := str(m.get("user_id", ""))
		if mid != me and mid != "":   # SAF-002: mute in the lobby
			var mname := str(m.get("username", ""))
			row.add_child(UiKit.button("Unmute" if MuteList.has_id(mid) else "Mute", 18, func() -> void: await toggle_mute(mid, mname)))
		if str(m.get("user_id", "")) == me:
			my_ready = m.get("ready", false)
	var members: Array = party.get("members", [])
	if members.size() < int(party.get("max", 2)):
		_body.add_child(UiKit.label("Waiting for your partner to join…", 18, UiKit.MUTED))
	else:
		_body.add_child(UiKit.label("The match starts when you're both ready.", 18, UiKit.MUTED))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	_body.add_child(actions)
	actions.add_child(UiKit.button("Not ready" if my_ready else "Ready", 22, func() -> void: await set_ready(not my_ready)))
	actions.add_child(UiKit.button("Leave party", 20, func() -> void: await leave()))


func _row(text: String) -> HBoxContainer:
	var card := UiKit.card()
	_body.add_child(card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	card.add_child(row)
	var l := UiKit.label(text, 21, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	return row


## SAF-002: they aren't told.
func toggle_mute(user_id: String, name: String) -> void:
	var on := not MuteList.has_id(user_id)
	var r: Dictionary = await MuteList.set_muted(api, user_id, name, on)
	if r.ok:
		_render()
	UiKit.set_message(_message, (UiKit.t("Muted %s. They aren't told.") % name if on else UiKit.t("Unmuted %s.") % name) if r.ok else r.error,
		UiKit.OK if r.ok else UiKit.BAD)


func invite(user_id: String) -> void:
	var r: Dictionary = await api.party_invite(user_id)
	UiKit.set_message(_message, "Invite sent. It lasts 5 minutes." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


func accept(invite_id: String) -> void:
	var r: Dictionary = await api.party_accept(invite_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
	await reload(false)


func decline(invite_id: String) -> void:
	await api.party_decline(invite_id)
	await reload(false)


func set_ready(ready: bool) -> void:
	var r: Dictionary = await api.party_ready(ready)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	await reload(false)


func leave() -> void:
	await api.party_leave()
	_started = false
	await reload(true)
