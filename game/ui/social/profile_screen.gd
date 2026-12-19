class_name ProfileScreen
extends Control
## Your profile and privacy (PRO-001, PRO-002 bio and vibe tags, PRO-005, PRO-007) and account deletion (ACC-009).
## Everything saves at once. Only Stage 2-safe fields: no real name, photo, age or city (those come with the
## reveal rules, Stage 3). Emits `closed`, or `account_deleted` after a deletion.

signal closed
signal account_deleted

const PRIVACY_ROWS := [
	["online_status", "Who sees when I'm online", SocialApi.VISIBILITY, ["Everyone", "Connections", "Nobody"]],
	["connection_requests", "Who can send me requests", SocialApi.REQUESTS_FROM, ["Everyone", "People I played with", "Nobody"]],
	["match_history", "Who sees my match history", SocialApi.VISIBILITY, ["Everyone", "Connections", "Nobody"]],
	["crew", "Who sees my crew", SocialApi.VISIBILITY, ["Everyone", "Connections", "Nobody"]],
	["chat_filter", "Chat filter (what I see)", ["off", "standard", "strict"], ["Off", "Standard", "Strict"]],
	["leaderboard", "Show me on the leaderboard", ["show", "hidden"], ["Show me", "Hide me"]],
]

var api = SocialApi.new()
var profile := {}
var _body: VBoxContainer
var _message: Label
var _vibe_buttons := {}
const BIO_MAX := 150                 ## PRO-002 AC1 (the server checks too)
var _bio: LineEdit
var _bio_count: Label
var badges := {}                     ## PRO-008: badges_list reply
var picked_badges: Array = []
var picked_frame := ""
var _delete_input: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("My profile")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	_body.add_child(_message)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.profile_get()
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	profile = r.data
	if api.has_method("badges_list"):   # PRO-008
		var b: Dictionary = await api.badges_list()
		badges = b.data if b.ok else {}
	_build()


func _build() -> void:
	for c in _body.get_children():
		if c != _message:
			c.queue_free()
	UiKit.set_message(_message, "")

	var name_card := UiKit.card()
	var name_row := VBoxContainer.new()
	name_card.add_child(name_row)
	name_row.add_child(UiKit.label(str(profile.get("username", "")) if profile.get("has_username", false) else "No username yet", 34, UiKit.NEON))
	var joined := str(profile.get("joined", ""))   # the server sends "YYYY-MM-DD"
	if joined != "" and joined != "0":
		name_row.add_child(UiKit.label(UiKit.t("Joined %s") % joined, 17, UiKit.MUTED))
	var change := UiKit.button("Change username", 20, _open_picker)
	var next := int(profile.get("next_name_change_at", 0))
	if next > int(Time.get_unix_time_from_system() * 1000.0):
		change.disabled = true
		change.text = UiKit.t("Next change on %s") % Time.get_date_string_from_unix_time(next / 1000)
	name_row.add_child(change)
	if str(profile.get("rank_tier", "")) != "":   # B-31: my season badge
		name_row.add_child(UiKit.label("Season rank: %s · %d RP" % [str(profile.rank_tier), int(profile.get("rank_points", 0))], 19, UiKit.CYAN))
	name_row.add_child(UiKit.button("Leaderboard", 20, func() -> void:
		var lb := LeaderboardScreen.new()
		lb.api = api
		add_child(lb)
		lb.closed.connect(lb.queue_free)))
	name_row.add_child(UiKit.button("Match history", 20, func() -> void:
		var h := MatchHistoryScreen.new()
		h.api = api
		add_child(h)
		h.closed.connect(h.queue_free)))
	name_row.add_child(UiKit.button("Achievements", 20, func() -> void:
		var ach := AchievementsScreen.new()
		ach.api = api
		add_child(ach)
		ach.closed.connect(ach.queue_free)))
	var last_case := str(Settings.get_value("profile", "last_case"))
	if last_case != "":   # SYS-M5: the board of my latest Clue Hunt case
		name_row.add_child(UiKit.button("Evidence board", 20, func() -> void:
			var eb := EvidenceBoardScreen.new()
			eb.api = api
			eb.case_id = last_case
			add_child(eb)
			eb.closed.connect(eb.queue_free)))
	_body.add_child(name_card)

	_body.add_child(UiKit.section("My bio"))   # PRO-002: 150 characters; the server filters it
	var bio_row := HBoxContainer.new()
	bio_row.add_theme_constant_override("separation", 8)
	_bio = LineEdit.new()
	_bio.max_length = BIO_MAX
	_bio.text = str(profile.get("bio", ""))
	_bio.placeholder_text = UiKit.t("A line about you. No phone numbers, links or handles.")
	_bio.custom_minimum_size = Vector2(0, 56)
	_bio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bio.add_theme_font_size_override("font_size", 19)
	bio_row.add_child(_bio)
	_bio_count = UiKit.label(bio_counter(_bio.text), 16, UiKit.MUTED)
	_bio.text_changed.connect(func(t: String) -> void: _bio_count.text = bio_counter(t))
	bio_row.add_child(_bio_count)
	bio_row.add_child(UiKit.button("Save", 19, func() -> void: await save_bio(_bio.text)))
	_body.add_child(bio_row)

	_body.add_child(UiKit.section("My vibe (up to 3)"))
	var vibes := HBoxContainer.new()
	vibes.add_theme_constant_override("separation", 8)
	var mine: Array = profile.get("vibe", [])
	_vibe_buttons.clear()
	for v in SocialApi.VIBES:
		var b := UiKit.button(v.capitalize(), 19)
		b.toggle_mode = true
		b.button_pressed = mine.has(v)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.toggled.connect(func(_on: bool) -> void: _save_vibes())
		_vibe_buttons[v] = b
		vibes.add_child(b)
	_body.add_child(vibes)

	_build_badges()

	_body.add_child(UiKit.section("Privacy"))
	var privacy: Dictionary = profile.get("privacy", {})
	for row in PRIVACY_ROWS:
		var key: String = row[0]
		_body.add_child(UiKit.label(row[1], 20))
		_body.add_child(UiKit.choice(row[2], row[3], str(privacy.get(key, "")),
			func(value: String) -> void: set_privacy(key, value)))

	await _build_dnd()

	_body.add_child(UiKit.section("Optional (ACC-005)"))
	var st: Dictionary = await api.account_status() if api.has_method("account_status") else {"ok": false}
	if st.ok:
		var opt: Dictionary = st.data.get("optional", {})
		var versions: Dictionary = st.data.get("versions", {})
		var stats := CheckButton.new()
		stats.text = UiKit.t("Share anonymous usage statistics")
		stats.button_pressed = bool(opt.get("analytics", false))
		var news := CheckButton.new()
		news.text = UiKit.t("Send me news about AFTERHOURS")
		news.button_pressed = bool(opt.get("marketing", false))
		for c in [stats, news]:
			c.custom_minimum_size = Vector2(0, 56)
			c.add_theme_font_size_override("font_size", 19)
			c.toggled.connect(func(_on: bool) -> void:
				var r: Dictionary = await api.consent_set(versions, stats.button_pressed, news.button_pressed)
				if r.ok:
					LiveOps.set_analytics_allowed(stats.button_pressed)
				UiKit.set_message(_message, "Saved." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD))
			_body.add_child(c)

	_body.add_child(UiKit.section("Trust and your data"))
	_body.add_child(UiKit.button("Safety center", 20, func() -> void:
		var sc := SafetyCenter.new()
		sc.api = api
		add_child(sc)
		sc.closed.connect(sc.queue_free)))
	_body.add_child(UiKit.button("Your trust, account notices and your data", 20, func() -> void:
		var a := AccountScreen.new()
		a.api = api
		add_child(a)
		a.closed.connect(a.queue_free)))

	_body.add_child(UiKit.section("Delete account"))
	_body.add_child(UiKit.label("Removes your profile, connections and chats for good. Type DELETE to confirm.", 18, UiKit.MUTED))
	_delete_input = LineEdit.new()
	_delete_input.placeholder_text = UiKit.t("DELETE")
	_delete_input.custom_minimum_size = Vector2(0, 60)
	_delete_input.add_theme_font_size_override("font_size", 22)
	_body.add_child(_delete_input)
	var del := UiKit.button("Delete my account", 20, delete_account)
	del.add_theme_color_override("font_color", UiKit.BAD)
	_body.add_child(del)


# ---------------------------------------------------------------- do-not-disturb (PHN-008, Agent B's B-24)

## Quiet-hour presets (your phone's time zone): simpler than a time picker on a phone.
const QUIET_PRESETS := ["off", "22:00-08:00", "23:00-07:00", "00:00-09:00"]
const QUIET_LABELS := ["Off", "10 PM – 8 AM", "11 PM – 7 AM", "12 AM – 9 AM"]

var dnd := {}


static func quiet_value(q: Variant) -> String:
	if typeof(q) != TYPE_DICTIONARY:
		return "off"
	return "%s-%s" % [str(q.get("start", "")), str(q.get("end", ""))]


func _build_dnd() -> void:
	if not api.has_method("dnd_get"):
		return
	var r: Dictionary = await api.dnd_get()
	if not r.ok:
		return
	dnd = r.data
	_body.add_child(UiKit.section("Do not disturb"))
	_body.add_child(UiKit.label("While it's on, alerts arrive silently and date invites wait. Nobody else can see this.", 17, UiKit.MUTED))
	var sw := CheckButton.new()
	sw.text = UiKit.t("Do not disturb")
	sw.button_pressed = bool(dnd.get("dnd", false))
	sw.custom_minimum_size = Vector2(0, 56)
	sw.add_theme_font_size_override("font_size", 19)
	sw.toggled.connect(func(on: bool) -> void: await set_dnd({"dnd": on, "until": 0}))
	_body.add_child(sw)
	await _build_push()
	_body.add_child(UiKit.label("Quiet hours every day", 20))
	var current := quiet_value(dnd.get("quiet"))
	_body.add_child(UiKit.choice(QUIET_PRESETS, QUIET_LABELS, current if QUIET_PRESETS.has(current) else "off",
		func(value: String) -> void: await set_quiet(value)))


## HUB-005 / PHN-009 (D-1180): "Notifications on this phone", only when the app and the server both support it.
func _build_push() -> void:
	if not PushClient.has_plugin() or not api.has_method("push_get"):
		return
	var r: Dictionary = await api.push_get()
	if not r.ok or not bool(r.data.get("available", false)):
		return
	var sw := CheckButton.new()
	sw.name = "PushSwitch"
	sw.text = UiKit.t("Notifications on this phone")
	sw.button_pressed = bool(r.data.get("enabled", false)) and str(Settings.get_value("notifications", "push_token")) not in ["", "<null>"]
	sw.custom_minimum_size = Vector2(0, 56)
	sw.add_theme_font_size_override("font_size", 19)
	sw.toggled.connect(func(on: bool) -> void: await set_push(on, sw))
	_body.add_child(sw)
	_body.add_child(UiKit.label("Messages show only who wrote, never what they wrote. Quiet hours apply.", 17, UiKit.MUTED))


func set_push(on: bool, sw: CheckButton = null) -> void:
	var r: Dictionary
	if on:
		r = await PushClient.enable(api)
	else:
		r = await PushClient.disable(api)
	if not is_inside_tree():
		return
	if not r.ok and sw:
		sw.set_pressed_no_signal(not on)
	UiKit.set_message(_message, "" if r.ok else str(r.error), UiKit.BAD)


func set_quiet(value: String) -> void:
	if value == "off":
		await set_dnd({"quiet": null})
		return
	var parts := value.split("-")
	# The phone's offset from UTC, so quiet hours follow the player's own clock.
	var tz := int(Time.get_time_zone_from_system().get("bias", 330))
	await set_dnd({"quiet": {"start": parts[0], "end": parts[1]}, "tz_offset_min": tz})


func set_dnd(fields: Dictionary) -> void:
	var r: Dictionary = await api.dnd_set(fields)
	if r.ok:
		dnd = r.data
	UiKit.set_message(_message, ("Saved. Do not disturb is on right now." if r.data.get("active", false) else "Saved.") if r.ok else r.error,
		UiKit.OK if r.ok else UiKit.BAD)


func set_privacy(key: String, value: String) -> void:
	var r: Dictionary = await api.privacy_set({key: value})
	UiKit.set_message(_message, "Saved." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


## "42 / 150"
static func bio_counter(text: String) -> String:
	return "%d / %d" % [text.length(), BIO_MAX]


## PRO-002: the server refuses contact details and anything its filter flags, and limits edits per day (AC4).
func save_bio(text: String) -> void:
	var bio := " ".join(text.strip_edges().split(" ", false))
	if bio.length() > BIO_MAX:
		UiKit.set_message(_message, "Keep your bio to 150 characters.", UiKit.WARN)
		return
	var r: Dictionary = await api.profile_update({"bio": bio})
	if r.ok:
		profile["bio"] = bio
	UiKit.set_message(_message, ("Bio saved." if bio != "" else "Bio removed.") if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


func _save_vibes() -> void:
	var picked := []
	for v in SocialApi.VIBES:
		if (_vibe_buttons[v] as Button).button_pressed:
			picked.append(v)
	if picked.size() > 3:
		UiKit.set_message(_message, "Pick up to 3.", UiKit.WARN)
		return
	var r: Dictionary = await api.profile_update({"vibe": picked})
	UiKit.set_message(_message, "Saved." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


## PRO-008 AC1/AC3: pick up to 3 earned badges and one owned frame to show on my profile.
func _build_badges() -> void:
	if badges.is_empty():
		return
	_body.add_child(UiKit.section("Badges and frame"))
	var earned: Array = badges.get("earned", [])
	picked_badges = (badges.get("shown", []) as Array).duplicate()
	picked_frame = str(badges.get("frame", ""))
	if earned.is_empty():
		_body.add_child(UiKit.label("Earn badges by playing: season ranks, achievements and events. Nothing sells a badge.", 17, UiKit.MUTED))
	else:
		_body.add_child(UiKit.label("Show up to 3:", 17, UiKit.MUTED))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 8)
		row.add_theme_constant_override("v_separation", 8)
		for e in earned:
			var id := str((e as Dictionary).get("id", ""))
			var b := UiKit.button(BadgeNames.badge(id), 18)
			b.toggle_mode = true
			b.button_pressed = picked_badges.has(id)
			b.toggled.connect(func(on: bool) -> void: toggle_badge(id, on))
			row.add_child(b)
		_body.add_child(row)
	var frames := HFlowContainer.new()
	frames.add_theme_constant_override("h_separation", 8)
	var group := ButtonGroup.new()
	for id in [""] + (badges.get("frames_owned", []) as Array):
		var fid := str(id)
		var fb := UiKit.button("No frame" if fid == "" else UiKit.t("Frame: %s") % BadgeNames.frame(fid), 18)
		fb.toggle_mode = true
		fb.button_group = group
		fb.button_pressed = fid == picked_frame
		if fid != "":
			fb.add_theme_color_override("font_color", BadgeNames.frame_color(fid))
		fb.pressed.connect(func() -> void: picked_frame = fid)
		frames.add_child(fb)
	_body.add_child(frames)
	_body.add_child(UiKit.button("Save badges and frame", 19, func() -> void: await save_badges()))


func toggle_badge(id: String, on: bool) -> void:
	if on and not picked_badges.has(id):
		picked_badges.append(id)
	elif not on:
		picked_badges.erase(id)


func save_badges() -> void:
	if picked_badges.size() > 3:
		UiKit.set_message(_message, "Pick up to 3 badges.", UiKit.WARN)
		return
	var r: Dictionary = await api.profile_update({"badges": picked_badges, "frame": picked_frame})
	UiKit.set_message(_message, "Saved." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


func delete_account() -> void:
	if _delete_input.text.strip_edges() != "DELETE":
		UiKit.set_message(_message, "Type DELETE (in capitals) to confirm.", UiKit.WARN)
		return
	var r: Dictionary = await api.account_delete()
	if r.ok:
		BackendService.sign_out()
		account_deleted.emit()
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


func _open_picker() -> void:
	var picker := UsernamePicker.new()
	picker.api = api
	add_child(picker)
	picker.closed.connect(picker.queue_free)
	picker.saved.connect(func(_n: String) -> void:
		picker.queue_free()
		await reload())


## Tests: type into the confirmation box.
func type_delete(text: String) -> void:
	_delete_input.text = text
