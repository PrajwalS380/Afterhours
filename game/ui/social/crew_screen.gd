class_name CrewScreen
extends Control
## Crews (CRW-001/002/003, Agent B's B-16): a named group of up to 30 players with a crew chat.
## No crew yet → create one (name + how people join), and crew invites from Alerts show here with Join / No thanks.
## In a crew → tabs: MEMBERS (roles; leaders/officers can invite connections, make officers, remove members),
## CHAT (same safety rules as one-to-one chat; refreshes while open), REQUESTS and RECRUIT (leaders/officers).
## DR-014 (D-1049): without a crew, offers from crews that played with you (or that you opened yourself up to) show
## here with "Try a job with them" / "No thanks", plus who may send offers. A trial member sees the crew with a
## banner and decides after the trial job; officers decide on the Members tab. Declining leaves no record.
## CRW-004 (D-1184): a LEVEL tab — crew level and XP from members' matches, this week's 3 crew challenges (match stats
## only) with how many of you helped, and the crew banner colours won (looks only).
## Emits `closed`.

signal closed

enum Tab { MEMBERS, CHAT, REQUESTS, RECRUIT, LEVEL }

const JOIN_MODES := [["request", "Ask to join"], ["open", "Anyone can join"], ["invite", "Invite only"]]
const ROLE_NAMES := {"leader": "Leader", "officer": "Officer", "member": "Member"}
const CHAT_REFRESH_S := 5.0
const BANNERS := {"banner_ember": ["Ember", Color("ff6a3d")], "banner_tide": ["Tide", Color("2bb3c0")],
	"banner_jade": ["Jade", Color("3fbf7f")], "banner_violet": ["Violet", Color("9b6bff")],
	"banner_gold": ["Gold", Color("e8b931")], "banner_frost": ["Frost", Color("bfe3ff")]}
const OFFER_PREFS := [["played_with", "Crews I played with"], ["open", "Any crew"], ["off", "No offers"]]

var api = SocialApi.new()
var crew := {}                       ## {} = not in a crew
var invites: Array = []              ## [{crew_id, name, from}]
var requests: Array = []
var messages: Array = []
var tab := Tab.MEMBERS
var join_mode := "request"
var offers: Array = []               ## DR-014: [{offer_id, crew: {name, size}, pitch}]
var offers_pref := "played_with"
var recruits: Array = []             ## [{user_id, username, level, why}]
var progress := {}                   ## CRW-004: crew_progress_get ({} until loaded)
var _pitch_input: LineEdit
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
		await _load_offers()
	elif is_officer():
		var q: Dictionary = await api.crew_requests()
		requests = q.data.get("requests", []) if q.ok else []
	if tab == Tab.CHAT and not crew.is_empty():
		await load_chat()
	if not crew.is_empty():
		await load_progress()
	_render()


## CRW-004: crew XP, level and this week's crew challenges (counted when a member opens the crew).
func load_progress() -> void:
	if not api.has_method("crew_progress_get"):
		return
	var r: Dictionary = await api.crew_progress_get()
	progress = r.data if r.ok and typeof(r.data) == TYPE_DICTIONARY and str(r.data.get("crew_id", "")) != "" else {}


func is_trial() -> bool:
	return str(crew.get("my_role", "")) == "trial"


func _load_offers() -> void:
	var r: Dictionary = await api.crew_offers_list()
	offers = r.data.get("offers", []) if r.ok else []
	offers_pref = str(r.data.get("pref", offers_pref)) if r.ok else offers_pref


func load_recruits() -> void:
	var r: Dictionary = await api.crew_recruit_list()
	recruits = r.data.get("people", []) if r.ok else []


func respond_offer(offer_id: String, accept: bool) -> void:
	if await _done(await api.crew_offer_respond(offer_id, accept),
			"Trial started: play the crew's next job with them, then both sides decide." if accept else ""):
		offers = offers.filter(func(o: Dictionary) -> bool: return o.offer_id != offer_id)
		if accept:
			await reload()
		else:
			_render()


func set_offers_pref(v: String) -> void:
	if await _done(await api.crew_offers_pref(v), "No crew can send you offers now." if v == "off" else "Saved."):
		offers_pref = v
		if v == "off":
			offers = []
		_render()


func send_offer(user_id: String, pitch: String) -> void:
	if await _done(await api.crew_offer_send(user_id, pitch.strip_edges()), "Offer sent."):
		recruits = recruits.filter(func(p: Dictionary) -> bool: return p.user_id != user_id)
		_render()


## keep / part ways after the trial job; `user` is set when an officer decides for the crew.
func decide_trial(keep: bool, user := "") -> void:
	var r: Dictionary = await api.crew_trial_decide(keep, user)
	var res := str(r.data.get("result", "")) if r.ok else ""
	var text: String = {"member": "Welcome to the crew!", "waiting": "Saved. Waiting for the other side.",
		"parted": "The trial has ended. No hard feelings, and no record."}.get(res, "")
	if await _done(r, text):
		await reload()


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
		names[Tab.RECRUIT] = "Recruit"
	if not progress.is_empty():
		names[Tab.LEVEL] = UiKit.t("Level %d") % int(progress.get("level", 1))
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
		Tab.RECRUIT: _render_recruit()
		Tab.LEVEL: _render_level()


func open_tab(t: Tab) -> void:
	tab = t
	if t == Tab.CHAT:
		await load_chat()
	elif t == Tab.RECRUIT:
		await load_recruits()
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
	if not offers.is_empty():
		_body.add_child(UiKit.section("Crew offers"))
	for o in offers:
		var oid := str(o.offer_id)
		var c: Dictionary = o.get("crew", {})
		var row := _row(UiKit.t("%s (%d members): “%s”") % [str(c.get("name", "A crew")), int(c.get("size", 0)), str(o.get("pitch", ""))])
		row.name = "Offer_" + oid
		row.add_child(UiKit.button("Try a job with them", 18, func() -> void: await respond_offer(oid, true)))
		row.add_child(UiKit.button("No thanks", 18, func() -> void: await respond_offer(oid, false)))
	_body.add_child(UiKit.label("Who can send you crew offers", 18, UiKit.MUTED))
	var prefs := UiKit.choice(OFFER_PREFS.map(func(m: Array) -> String: return m[0]),
		OFFER_PREFS.map(func(m: Array) -> String: return m[1]), offers_pref, func(v: String) -> void: await set_offers_pref(v))
	prefs.name = "OfferPrefs"
	_body.add_child(prefs)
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
	if is_trial():
		var banner := UiKit.card()
		banner.name = "TrialBanner"
		var col := VBoxContainer.new()
		banner.add_child(col)
		col.add_child(UiKit.label("You're on a trial with this crew. Play their next job (answer the role call on your phone), "
			+ "then both sides decide. Trial members can chat and read plans, but not use the vault or armoury.", 18, UiKit.WARN))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		col.add_child(row)
		row.add_child(UiKit.button("Keep me in", 19, func() -> void: await decide_trial(true)))
		row.add_child(UiKit.button("Part ways", 19, func() -> void: await decide_trial(false)))
		_body.add_child(banner)
	for t in crew.get("trials", []):
		var uid := str(t.get("user_id", ""))
		var row := _row("")
		row.name = "Trial_" + uid
		(row.get_child(0) as Label).text = UiKit.t("Trial member · %s") % (UiKit.t("trial job done: keep them?")
			if t.get("job_done", false) else UiKit.t("waiting for the trial job"))
		if t.get("job_done", false) and t.get("crew_keep") == null:
			row.add_child(UiKit.button("Keep", 18, func() -> void: await decide_trial(true, uid)))
			row.add_child(UiKit.button("Part ways", 18, func() -> void: await decide_trial(false, uid)))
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
	var leave := UiKit.button("End the trial" if is_trial() else "Leave crew", 19, func() -> void: await leave_crew())
	leave.add_theme_color_override("font_color", UiKit.BAD)
	_body.add_child(leave)


func _render_level() -> void:
	var lvl := int(progress.get("level", 1))
	var xp := int(progress.get("xp", 0))
	var lo := int(progress.get("level_xp", 0))
	var hi := int(progress.get("next_level_xp", 1000))
	_body.add_child(UiKit.label(UiKit.t("Crew level %d") % lvl, 30, UiKit.NEON))
	var bar := ProgressBar.new()
	bar.name = "LevelBar"
	bar.custom_minimum_size = Vector2(0, 18)
	bar.show_percentage = false
	bar.min_value = 0
	bar.max_value = maxi(1, hi - lo)
	bar.value = clampi(xp - lo, 0, maxi(1, hi - lo))
	_body.add_child(bar)
	_body.add_child(UiKit.label(level_text(progress), 18, UiKit.MUTED))
	_body.add_child(UiKit.label("Crew XP comes from every member's matches. Each of you adds up to 600 a day.", 17, UiKit.MUTED))
	_body.add_child(UiKit.section("This week's crew challenges"))
	for c in progress.get("challenges", []):
		var card := UiKit.card()
		card.name = "Challenge_" + str(c.get("id", ""))
		var col := VBoxContainer.new()
		card.add_child(col)
		col.add_child(UiKit.label(challenge_text(c), 19, UiKit.OK if c.get("done", false) else UiKit.TEXT))
		var cb := ProgressBar.new()
		cb.custom_minimum_size = Vector2(0, 12)
		cb.show_percentage = false
		cb.max_value = maxi(1, int(c.get("target", 1)))
		cb.value = int(c.get("progress", 0))
		col.add_child(cb)
		var reward: Array = BANNERS.get(str(c.get("reward", "")), ["", UiKit.MUTED])
		col.add_child(UiKit.label(UiKit.t("Reward: %s crew banner · %d of you helped") % [UiKit.t(reward[0]), int(c.get("contributors", 0))], 16, reward[1]))
		_body.add_child(card)
	var won: Array = progress.get("unlocked", [])
	_body.add_child(UiKit.section("Crew banners won"))
	if won.is_empty():
		_body.add_child(UiKit.label("None yet. Finish a crew challenge to win one.", 17, UiKit.MUTED))
	else:
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		for b in won:
			var info: Array = BANNERS.get(str(b), [str(b), UiKit.TEXT])
			var chip := UiKit.label("■ " + UiKit.t(info[0]), 18, info[1])
			chip.name = "Banner_" + str(b)
			row.add_child(chip)
		_body.add_child(row)


## "1,150 crew XP · 1,850 to level 3" (or "Top level").
static func level_text(p: Dictionary) -> String:
	var xp := int(p.get("xp", 0))
	if int(p.get("level", 1)) >= int(p.get("max_level", 30)):
		return UiKit.t("%d crew XP · top level") % xp
	return UiKit.t("%d crew XP · %d to level %d") % [xp, maxi(0, int(p.get("next_level_xp", 0)) - xp), int(p.get("level", 1)) + 1]


## "Play 10 matches between you · 4 / 10" (✓ when done).
static func challenge_text(c: Dictionary) -> String:
	var target := int(c.get("target", 1))
	var title := UiKit.t(str(c.get("title", ""))) % target if str(c.get("title", "")).contains("%d") else str(c.get("title", ""))
	return "%s%s · %d / %d" % ["✓ " if c.get("done", false) else "", title, mini(int(c.get("progress", 0)), target), target]


func _render_requests() -> void:
	if requests.is_empty():
		_body.add_child(UiKit.label("No one is waiting to join.", 18, UiKit.MUTED))
	for r in requests:
		var who: Dictionary = r.get("user", {})
		var uid := str(who.get("user_id", ""))
		var row := _row(str(who.get("username", "?")) + " wants to join")
		row.add_child(UiKit.button("Accept", 18, func() -> void: await respond_request(uid, true)))
		row.add_child(UiKit.button("Decline", 18, func() -> void: await respond_request(uid, false)))


func _render_recruit() -> void:
	_body.add_child(UiKit.label("People your crew played with in the last 14 days, and players open to any crew. "
		+ "One short pitch each; nobody sees who said no.", 18, UiKit.MUTED))
	_pitch_input = LineEdit.new()
	_pitch_input.name = "Pitch"
	_pitch_input.placeholder_text = UiKit.t("Your pitch (up to 80 letters)")
	_pitch_input.max_length = 80
	_pitch_input.custom_minimum_size = Vector2(0, 60)
	_body.add_child(_pitch_input)
	if recruits.is_empty():
		_body.add_child(UiKit.label("Nobody to recruit right now. Play with more people!", 18, UiKit.MUTED))
	for p in recruits:
		var uid := str(p.get("user_id", ""))
		var why := UiKit.t("played with your crew") if str(p.get("why", "")) == "played_with" else UiKit.t("open to offers")
		var row := _row(UiKit.t("%s · level %d · %s") % [str(p.get("username", "?")), int(p.get("level", 1)), why])
		row.name = "Recruit_" + uid
		row.add_child(UiKit.button("Send offer", 18, func() -> void: await send_offer(uid, _pitch_input.text)))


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
