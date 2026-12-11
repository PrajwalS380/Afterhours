class_name PrivateRoomScreen
extends Control
## Private rooms with a code (MM-007, D-1068). The owner picks the mode: LAST CALL (six teams of two) or TERRITORY
## ZERO (FUT-007, D-1206: two teams of six; bots always fill empty seats). Make a room and share its 6-letter code, or join a friend's with
## theirs. Six team cards (two seats each, in the team colours); tap a free seat to move. The owner switches bot
## teams on or off, can remove someone and change a leaked code, and starts the match: everyone in the room goes
## to the same match. Room matches don't change your rank and give less XP. Polls every POLL_S while open.
## Emits `closed`, or `start(match)` with the server details when the owner has started (each match only once).

signal closed
signal start(match: Dictionary)

const POLL_S := 2.0
const TEAMS := 6

## Match tokens already joined: the room keeps a started match for a minute, so coming back to the room
## after leaving that match must not join it again.
static var joined_tokens: Array = []

var api = SocialApi.new()
var room := {}                       ## {} = not in a room
var poll_s := POLL_S                 ## tests set 0 (no timer)
var _body: VBoxContainer
var _message: Label
var _code_edit: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Private room")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 12)
	p.body.add_child(_body)
	await reload()
	if poll_s > 0.0:
		var t := Timer.new()
		t.wait_time = poll_s
		t.autostart = true
		t.timeout.connect(func() -> void: await reload())
		add_child(t)


func reload() -> void:
	var r: Dictionary = await api.room_get()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	_apply(r.data)


func _apply(data: Dictionary) -> void:
	var was_in := not room.is_empty()
	room = data.get("room", {}) if typeof(data.get("room")) == TYPE_DICTIONARY else {}
	if was_in and room.is_empty():
		UiKit.set_message(_message, "You're no longer in the room.", UiKit.WARN)
	elif not room.is_empty() or not was_in:
		UiKit.set_message(_message, "")
	_render()
	var m: Variant = room.get("match")
	if typeof(m) == TYPE_DICTIONARY and str(m.get("token", "")) != "" and not joined_tokens.has(str(m.token)):
		joined_tokens.append(str(m.token))
		start.emit(m)


func territory() -> bool:
	return str(room.get("mode", "last_call")) == "territory"


func teams() -> int:
	return clampi(int(room.get("teams", TEAMS)), 1, TEAMS)


func team_size() -> int:
	return clampi(int(room.get("team_size", 2)), 1, 6)


func am_owner() -> bool:
	return bool(room.get("mine", false))


func my_team() -> int:
	for m in room.get("members", []):
		if str(m.get("user_id", "")) == BackendService.user_id:
			return int(m.get("team", 0))
	return -1


# ---------------------------------------------------------------- screens

func _render() -> void:
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if room.is_empty():
		_render_lobby()
	else:
		_render_room()


func _render_lobby() -> void:
	_body.add_child(UiKit.label("Play LAST CALL or TERRITORY ZERO with your own group. Room matches don't change your rank and give less XP.", 19, UiKit.MUTED))
	_body.add_child(UiKit.section("Join a friend's room"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_body.add_child(row)
	_code_edit = LineEdit.new()
	_code_edit.name = "CodeEdit"
	_code_edit.placeholder_text = UiKit.t("Room code")
	_code_edit.max_length = 7
	_code_edit.custom_minimum_size = Vector2(260, UiKit.ROW_H)
	_code_edit.add_theme_font_size_override("font_size", 30)
	_code_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code_edit.text_submitted.connect(func(_t: String) -> void: await join(_code_edit.text))
	row.add_child(_code_edit)
	var j := UiKit.button("Join", 22, func() -> void: await join(_code_edit.text))
	j.custom_minimum_size.x = 160
	row.add_child(j)
	_body.add_child(UiKit.section("Or make one"))
	var make := UiKit.button("Make a private room", 22, func() -> void: await create())
	make.name = "Create"
	make.custom_minimum_size.y = 84
	_body.add_child(make)
	_body.add_child(UiKit.label("Only people with the code can join. Anyone you've blocked, or who blocked you, can't be in your room.", 17, UiKit.MUTED))


func _render_room() -> void:
	# The code, big, with Copy (and New code for the owner).
	var head := UiKit.card()
	_body.add_child(head)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 14)
	head.add_child(hrow)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(col)
	col.add_child(UiKit.section("Room code"))
	var code := Label.new()
	code.name = "Code"
	code.text = spaced(str(room.get("code", "")))
	code.add_theme_font_size_override("font_size", 46)
	code.add_theme_color_override("font_color", UiKit.CYAN)
	col.add_child(code)
	col.add_child(UiKit.label(UiKit.t("%d of %d players") % [room.get("members", []).size(), int(room.get("max", 12))], 17, UiKit.MUTED))
	hrow.add_child(UiKit.button("Copy", 20, func() -> void:
		DisplayServer.clipboard_set(str(room.get("code", "")))
		UiKit.set_message(_message, "Code copied. Send it to your group.", UiKit.OK)))
	if am_owner():
		var nc := UiKit.button("New code", 20, func() -> void: await new_code())
		nc.name = "NewCode"
		hrow.add_child(nc)
	# Actions.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	_body.add_child(actions)
	if am_owner():
		var go := UiKit.button("Start match", 24, func() -> void: await start_match())
		go.name = "Start"
		go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		go.add_theme_color_override("font_color", UiKit.OK)
		actions.add_child(go)
	else:
		var wait := UiKit.label("Waiting for the room owner to start…", 19, UiKit.MUTED)
		actions.add_child(wait)
	actions.add_child(UiKit.button("Leave room", 20, func() -> void: await leave()))
	# Teams.
	_body.add_child(UiKit.section("Teams · tap a free seat to move"))
	var grid := GridContainer.new()
	grid.name = "Teams"
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	var by_team := {}
	for m in room.get("members", []):
		var t := int(m.get("team", 0))
		if not by_team.has(t):
			by_team[t] = []
		by_team[t].append(m)
	grid.columns = 2 if territory() else 3
	for t in teams():
		grid.add_child(_team_card(t, by_team.get(t, [])))
	# Rules.
	_body.add_child(UiKit.section("Rules"))
	if am_owner():
		var mode := UiKit.choice(["last_call", "territory", "last_train"], ["LAST CALL · duos", "TERRITORY ZERO · 6v6", "LAST TRAIN · 3 duos"],
			str(room.get("mode", "last_call")), func(v: String) -> void: await set_mode(v))
		mode.name = "Mode"
		_body.add_child(mode)
	else:
		_body.add_child(UiKit.label({"territory": "Mode: TERRITORY ZERO · 6v6", "last_train": "Mode: LAST TRAIN · 3 duos"}.get(
			str(room.get("mode", "")), "Mode: LAST CALL · duos"), 19, UiKit.TEXT))
	if territory():
		_body.add_child(UiKit.label("Capture and hold three points. Empty seats are played by bots. No rank change; half XP (up to 600 a day).", 17, UiKit.MUTED))
		return
	if str(room.get("mode", "")) == "last_train":
		_body.add_child(UiKit.label("Three duos on a moving train: get off at a station with the strongbox. Empty seats are played by bots. No rank change; half XP (up to 600 a day).", 17, UiKit.MUTED))
		return
	var bots_on := bool(room.get("bots", true))
	if am_owner():
		var bots := UiKit.choice(["on", "off"], ["Bot teams on", "Bot teams off"], "on" if bots_on else "off",
			func(v: String) -> void: await set_bots(v == "on"))
		bots.name = "Bots"
		_body.add_child(bots)
	else:
		_body.add_child(UiKit.label("Bot teams: on" if bots_on else "Bot teams: off", 19, UiKit.TEXT))
	_body.add_child(UiKit.label("A player without a partner always gets a partner bot. No rank change; half XP (up to 600 a day).", 17, UiKit.MUTED))


func _team_card(team: int, members: Array) -> PanelContainer:
	var card := UiKit.card()
	card.name = "Team%d" % (team + 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tint := ColourMode.team(team)
	var style := (card.get_theme_stylebox("panel") as StyleBoxFlat).duplicate() as StyleBoxFlat
	style.border_color = Color(tint, 0.85)
	style.border_width_left = 4
	card.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	card.add_child(col)
	var title := UiKit.label(UiKit.t("Team %d") % (team + 1), 18, tint)
	col.add_child(title)
	var offered := false
	for i in team_size():
		if i < members.size():
			col.add_child(_seat(members[i]))
		elif my_team() != team and not offered:
			offered = true
			var b := UiKit.button("+ Sit here", 17, func() -> void: await set_team(team))
			b.name = "Sit"
			b.custom_minimum_size.y = 48
			col.add_child(b)
		else:
			if territory():   # six seats: one line for the rest
				col.add_child(UiKit.label(UiKit.t("%d more seats: bots") % (team_size() - i), 17, UiKit.MUTED))
				break
			col.add_child(UiKit.label("Partner bot" if members.size() > 0 else "Bot team" if bool(room.get("bots", true)) else "Empty", 17, UiKit.MUTED))
	return card


func _seat(m: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var me := str(m.get("user_id", "")) == BackendService.user_id
	var text := str(m.get("username", "?"))
	if bool(m.get("owner", false)):
		text = "★ " + text
	if me:
		text += UiKit.t(" (you)")
	var l := UiKit.label(text, 18, UiKit.TEXT if bool(m.get("here", true)) else UiKit.MUTED)
	l.custom_minimum_size.x = 60
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	row.add_child(l)
	if not bool(m.get("here", true)):
		row.add_child(UiKit.label("away", 15, UiKit.WARN))
	if am_owner() and not me:
		var uid := str(m.get("user_id", ""))
		var k := UiKit.button("Remove", 15, func() -> void: await kick(uid))
		k.name = "Kick"
		k.custom_minimum_size = Vector2(0, 40)
		row.add_child(k)
	return row


## "K7QP2M" → "K7Q P2M": easier to read out to a friend.
static func spaced(code: String) -> String:
	return code.substr(0, 3) + " " + code.substr(3) if code.length() == 6 else code


# ---------------------------------------------------------------- actions

func _act(r: Dictionary, ok_text := "") -> void:
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	_apply(r.data)
	if ok_text != "":
		UiKit.set_message(_message, ok_text, UiKit.OK)


func create() -> void:
	_act(await api.room_create(true), "Room made. Share the code with your group.")


func join(code: String) -> void:
	var clean := code.strip_edges().to_upper().replace(" ", "")
	if clean.length() != 6:
		UiKit.set_message(_message, "Room codes have 6 letters and numbers.", UiKit.BAD)
		return
	_act(await api.room_join(clean))


func set_team(team: int) -> void:
	_act(await api.room_set({"team": team}))


func set_mode(mode: String) -> void:
	_act(await api.room_set({"mode": mode}))


func set_bots(on: bool) -> void:
	_act(await api.room_set({"bots": on}))


func kick(user_id: String) -> void:
	_act(await api.room_kick(user_id), "Removed. They can't come back to this room.")


func new_code() -> void:
	_act(await api.room_new_code(), "New code. The old one no longer works.")


func start_match() -> void:
	_act(await api.room_start())


func leave() -> void:
	var r: Dictionary = await api.room_leave()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	room = {}
	_render()
