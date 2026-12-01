class_name ProfileScreen
extends Control
## Your profile and privacy (PRO-001, PRO-002 vibe tags, PRO-005, PRO-007) and account deletion (ACC-009).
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
]

var api = SocialApi.new()
var profile := {}
var _body: VBoxContainer
var _message: Label
var _vibe_buttons := {}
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
		name_row.add_child(UiKit.label("Joined %s" % joined, 17, UiKit.MUTED))
	var change := UiKit.button("Change username", 20, _open_picker)
	var next := int(profile.get("next_name_change_at", 0))
	if next > int(Time.get_unix_time_from_system() * 1000.0):
		change.disabled = true
		change.text = "Next change on %s" % Time.get_date_string_from_unix_time(next / 1000)
	name_row.add_child(change)
	name_row.add_child(UiKit.button("Match history", 20, func() -> void:
		var h := MatchHistoryScreen.new()
		h.api = api
		add_child(h)
		h.closed.connect(h.queue_free)))
	_body.add_child(name_card)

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

	_body.add_child(UiKit.section("Privacy"))
	var privacy: Dictionary = profile.get("privacy", {})
	for row in PRIVACY_ROWS:
		var key: String = row[0]
		_body.add_child(UiKit.label(row[1], 20))
		_body.add_child(UiKit.choice(row[2], row[3], str(privacy.get(key, "")),
			func(value: String) -> void: set_privacy(key, value)))

	_body.add_child(UiKit.section("Optional (ACC-005)"))
	var st: Dictionary = await api.account_status() if api.has_method("account_status") else {"ok": false}
	if st.ok:
		var opt: Dictionary = st.data.get("optional", {})
		var versions: Dictionary = st.data.get("versions", {})
		var stats := CheckButton.new()
		stats.text = "Share anonymous usage statistics"
		stats.button_pressed = bool(opt.get("analytics", false))
		var news := CheckButton.new()
		news.text = "Send me news about AFTERHOURS"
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
	_body.add_child(UiKit.button("Your trust, account notices and your data", 20, func() -> void:
		var a := AccountScreen.new()
		a.api = api
		add_child(a)
		a.closed.connect(a.queue_free)))

	_body.add_child(UiKit.section("Delete account"))
	_body.add_child(UiKit.label("Removes your profile, connections and chats for good. Type DELETE to confirm.", 18, UiKit.MUTED))
	_delete_input = LineEdit.new()
	_delete_input.placeholder_text = "DELETE"
	_delete_input.custom_minimum_size = Vector2(0, 60)
	_delete_input.add_theme_font_size_override("font_size", 22)
	_body.add_child(_delete_input)
	var del := UiKit.button("Delete my account", 20, delete_account)
	del.add_theme_color_override("font_color", UiKit.BAD)
	_body.add_child(del)


func set_privacy(key: String, value: String) -> void:
	var r: Dictionary = await api.privacy_set({key: value})
	UiKit.set_message(_message, "Saved." if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)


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
