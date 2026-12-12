class_name PlayerCard
extends Control
## Someone else's profile (PRO-001): their look, username, level, vibe tags, vouch badges (how many different
## people, never who — TRU-001), online status if their privacy allows, and actions: Connect / Message,
## Mute, Block, Report. A blocked or unknown player shows as "not found" (same answer either way, SAF-001).
## Emits `closed`, or `chat_requested(user_id, name)` when Message is tapped.

signal closed
signal chat_requested(user_id: String, name: String)

var api = SocialApi.new()
var user_id := ""
var match_id := ""                   ## when opened after a match (connect/report carry it)
var profile := {}
var date_spot := "rooftop"             ## where a date invite goes (DATE-006)
var date_theme := ""                   ## ECO-008 (D-1187): a theme I own for the date, "" = none
var my_themes: Array = []              ## the date-spot themes I own
var _body: VBoxContainer
var _message: Label
var _dialog: ReportDialog


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Player")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	_body.add_child(_message)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.profile_get(user_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	profile = r.data
	if api.has_method("list_mutes"):
		await MuteList.refresh(api)   # SAF-002: show Mute or Unmute correctly
	if profile.get("connected", false) and api.has_method("store_list"):
		var st: Dictionary = await api.store_list()
		my_themes = DateThemes.owned(st.data.get("owned", [])) if st.ok and typeof(st.data) == TYPE_DICTIONARY else []
	_build()


func _build() -> void:
	for c in _body.get_children():
		if c != _message:
			c.queue_free()
	if not profile.get("found", false):
		UiKit.set_message(_message, "This player can't be found.")
		return
	UiKit.set_message(_message, "")
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 18)
	_body.add_child(split)
	var preview := AvatarPreview.new(Vector2i(300, 440))
	preview.show_code(str(profile.get("avatar_id", "")))
	var frame := str(profile.get("frame", ""))
	if frame != "":   # PRO-008: a cosmetic border around the avatar, never drawn like a badge
		var border := PanelContainer.new()
		border.name = "Frame"
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 0)
		style.border_color = BadgeNames.frame_color(frame)
		style.set_border_width_all(6)
		style.set_corner_radius_all(14)
		border.add_theme_stylebox_override("panel", style)
		border.add_child(preview)
		split.add_child(border)
	else:
		split.add_child(preview)
	# AVA-013: until you're connected (Reveal Level 1) you see their mask, not their face.
	preview.show_code(str(profile.get("avatar_id", "")), AvatarRecipe.masked_at(1 if profile.get("connected", false) else 0))
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	split.add_child(col)
	col.add_child(UiKit.label(str(profile.get("username", "?")), 36, UiKit.NEON))
	var facts := ["Level %d" % int(profile.get("level", 1))]
	if str(profile.get("rank_tier", "")) != "":   # B-31: the season badge
		facts.append("%s · %d RP" % [str(profile.rank_tier), int(profile.get("rank_points", 0))])
	if profile.has("status"):
		facts.append(str(profile.status).replace("_", " ").capitalize())
	if str(profile.get("joined", "")) != "":
		facts.append("Joined %s" % profile.joined)
	col.add_child(UiKit.label(" · ".join(facts), 18, UiKit.MUTED))
	if str(profile.get("bio", "")) != "":   # PRO-002 AC3
		var bio := UiKit.label(str(profile.bio), 19, UiKit.TEXT)
		bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(bio)
	var shown: Array = profile.get("badges", []) if typeof(profile.get("badges")) == TYPE_ARRAY else []
	if not shown.is_empty():   # PRO-008 AC1: earned badges they chose to show
		col.add_child(UiKit.label(UiKit.t("Badges: %s") % ", ".join(shown.map(func(b: Variant) -> String: return BadgeNames.badge(str(b)))), 19, UiKit.CYAN))
	var vibes: Array = profile.get("vibe", [])
	if not vibes.is_empty():
		col.add_child(UiKit.label("Vibe: " + ", ".join(vibes.map(func(v: String) -> String: return v.capitalize())), 19, UiKit.TEXT))
	var badges := vouch_lines(profile.get("vouches", {}))
	if not badges.is_empty():
		col.add_child(UiKit.section("Vouched by other players"))
		for line in badges:
			col.add_child(UiKit.label(line, 18, UiKit.OK))
	var actions := HFlowContainer.new()   # many actions: wrap onto a second row on narrow screens
	actions.add_theme_constant_override("h_separation", 8)
	actions.add_theme_constant_override("v_separation", 8)
	col.add_child(actions)
	actions.child_entered_tree.connect(func(n: Node) -> void: (n as Control).custom_minimum_size.x = 150)
	var uid := user_id
	var name := str(profile.get("username", ""))
	if profile.get("connected", false):
		actions.add_child(UiKit.button("Message", 20, func() -> void: chat_requested.emit(uid, name)))
		var where := OptionButton.new()   # DATE-006: where the date is
		where.name = "DateSpot"
		for id in DateSpots.INFO:
			where.add_item(UiKit.t(DateSpots.label(id)))
			where.set_item_metadata(where.item_count - 1, id)
		where.item_selected.connect(func(i: int) -> void: date_spot = str(where.get_item_metadata(i)))
		actions.add_child(where)
		if not my_themes.is_empty():   # ECO-008: only themes I own; the date works the same without one
			var th := OptionButton.new()
			th.name = "DateTheme"
			th.add_item(UiKit.t("No theme"))
			th.set_item_metadata(0, "")
			for tid in my_themes:
				th.add_item(UiKit.t(DateThemes.label(tid)))
				th.set_item_metadata(th.item_count - 1, tid)
			th.item_selected.connect(func(i: int) -> void: date_theme = str(th.get_item_metadata(i)))
			actions.add_child(th)
		actions.add_child(UiKit.button("Date: now", 20, func() -> void: await invite_date(0)))
		actions.add_child(UiKit.button("Date: 9 PM", 20, func() -> void:
			await invite_date(DatesScreen.next_evening_ms(int(Time.get_unix_time_from_system() * 1000), DatesScreen._bias()))))
		actions.add_child(UiKit.button("Reveal", 20, func() -> void: open_reveal()))
		actions.add_child(UiKit.button("Memory Book", 20, func() -> void: open_memory_book()))   # B-21
		actions.add_child(UiKit.button("Planning to meet?", 20, func() -> void: open_meet_checklist()))   # DATE-011
		actions.add_child(UiKit.button("Invite to crew", 20, func() -> void: await invite_to_crew()))
	elif profile.get("can_request", false):
		actions.add_child(UiKit.button("Connect", 20, func() -> void: await connect_to()))
	actions.add_child(UiKit.button("History", 20, func() -> void:
		var h := MatchHistoryScreen.new()
		h.api = api
		h.user_id = uid
		add_child(h)
		h.closed.connect(h.queue_free)))
	actions.add_child(UiKit.button("Unmute" if MuteList.has_id(uid) else "Mute", 20, func() -> void: await toggle_mute()))
	actions.add_child(UiKit.button("Block", 20, func() -> void: open_dialog(true)))
	actions.add_child(UiKit.button("Report", 20, func() -> void: open_dialog(false)))
	var unsafe := UiKit.button("I feel unsafe", 20, func() -> void: open_unsafe())
	unsafe.add_theme_color_override("font_color", UiKit.BAD)
	actions.add_child(unsafe)


## "3 people: Great teammate" lines, most first. Counts only — never who.
static func vouch_lines(v: Dictionary) -> Array:
	var rows := []
	for k in v:
		if int(v[k]) > 0 and SocialApi.VOUCH_LABELS.has(k):
			rows.append([int(v[k]), SocialApi.VOUCH_LABELS[k]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	return rows.map(func(r: Array) -> String: return "%d %s: %s" % [r[0], "person" if r[0] == 1 else "people", r[1]])


## Date invite (B-14) to the chosen spot (DATE-006). Needs both at Trust Level 2 and some chemistry; the server
## explains if not.
func invite_date(at_ms: int) -> void:
	var r: Dictionary = await api.date_invite(user_id, date_spot, at_ms, date_theme)
	UiKit.set_message(_message, "Date invite sent. It lasts 24 hours." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


## Slow Reveal with this connection (B-13).
func open_reveal() -> RevealScreen:
	var r := RevealScreen.new()
	r.api = api
	r.other_id = user_id
	r.other_name = str(profile.get("username", ""))
	add_child(r)
	r.closed.connect(r.queue_free)
	return r


## Planning to meet this connection in real life (DATE-011): the safety checklist comes first, every time.
func open_meet_checklist() -> MeetChecklist:
	var m := MeetChecklist.new()
	m.api = api
	m.other_id = user_id
	m.other_name = str(profile.get("username", ""))
	add_child(m)
	m.closed.connect(m.queue_free)
	return m


## Memory Book with this connection (B-21): only the two of you can see it.
func open_memory_book() -> MemoryBookScreen:
	var m := MemoryBookScreen.new()
	m.api = api
	m.other_id = user_id
	m.other_name = str(profile.get("username", ""))
	add_child(m)
	m.closed.connect(m.queue_free)
	return m


## SAF-002: hides their chat everywhere (pings still show in a match). They are never told.
func toggle_mute() -> void:
	var on := not MuteList.has_id(user_id)
	var r: Dictionary = await MuteList.set_muted(api, user_id, str(profile.get("username", "")), on)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	_build()
	UiKit.set_message(_message, "Muted. You won't see their messages. They aren't told." if on else "Unmuted.", UiKit.OK)


func invite_to_crew() -> void:
	var r: Dictionary = await api.crew_invite(user_id)
	UiKit.set_message(_message, "Crew invite sent." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


func connect_to() -> void:
	var r: Dictionary = await api.connection_request(user_id, match_id)
	UiKit.set_message(_message, ("Connected!" if r.data.get("connected", false) else "Request sent.") if r.ok else r.error,
		UiKit.OK if r.ok else UiKit.BAD)
	if r.ok:
		await reload()


## B-36: first tap opens the confirm; "Yes, do it now" is the second.
func open_unsafe() -> UnsafePanel:
	var u := UnsafePanel.new()
	u.api = api
	u.with_id = user_id
	u.with_name = str(profile.get("username", "this player"))
	u.context = "card"
	add_child(u)
	u.closed.connect(func() -> void:
		u.queue_free()
		if u.finished:
			await reload())
	return u


func open_dialog(block_only: bool) -> ReportDialog:
	_dialog = ReportDialog.new()
	_dialog.api = api
	_dialog.target_id = user_id
	_dialog.target_name = str(profile.get("username", ""))
	_dialog.match_id = match_id
	_dialog.block_only = block_only
	add_child(_dialog)
	_dialog.closed.connect(_dialog.queue_free)
	_dialog.done.connect(func(blocked: bool) -> void:
		_dialog.queue_free()
		if blocked:
			closed.emit()
		else:
			UiKit.set_message(_message, "Thanks — our team will review your report.", UiKit.OK))
	return _dialog
