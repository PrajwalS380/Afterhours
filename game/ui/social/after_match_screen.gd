class_name AfterMatchScreen
extends Control
## "People from this match" (CON-001/002 lite, TRU-001): the real players you just played with, from the
## server's ticket-verified match report. Connect, vouch for good teammates (one tag each) or report.
## No rewards for any of it (CON-009). The report reaches the server a few seconds after the match, so the
## list retries for a short while. Emits `closed`.

signal closed
signal party_formed                   ## "Play again": both tapped, you're now in a party together

const PLAY_AGAIN_POLL := 3.0
const PLAY_AGAIN_MAX_S := 120.0       ## the server's 2-minute window (MM-005)

const RETRIES := 6
const RETRY_WAIT := 2.5

var api = SocialApi.new()
var match_id := ""
var players: Array = []
var vouched := {}                    ## user id → category given in this session
var _list: VBoxContainer
var _message: Label
var _dialog: ReportDialog
var retry_wait := RETRY_WAIT         ## tests set 0
var play_again_poll := PLAY_AGAIN_POLL   ## tests set 0
var waiting_for := ""                ## user id I tapped "Play again" for


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("People from this match")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 10)
	p.body.add_child(_list)
	await load_players()


func load_players() -> void:
	if api.has_method("list_mutes"):
		await MuteList.refresh(api)   # SAF-002: Mute or Unmute on each row
	for attempt in RETRIES:
		var r: Dictionary = await api.recently_played()
		if not r.ok:
			UiKit.set_message(_message, r.error, UiKit.BAD)
			return
		players = (r.data.get("players", []) as Array).filter(func(p: Dictionary) -> bool: return str(p.get("match_id", "")) == match_id)
		if not players.is_empty():
			break
		UiKit.set_message(_message, "Waiting for the match report…")
		if retry_wait > 0.0 and attempt < RETRIES - 1:
			await get_tree().create_timer(retry_wait).timeout
	_render()


func _render() -> void:
	for c in _list.get_children():
		c.queue_free()
	UiKit.set_message(_message, "Only real players are shown — bots aren't." if not players.is_empty()
		else "No other real players in this match (everyone else was a bot).")
	for p in players:
		_list.add_child(_row(p))


func _row(p: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	col.add_child(top)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var card_uid := str(p.get("user_id", ""))
	info.add_child(UiKit.name_button(str(p.get("username", "?")), 24, func() -> void: open_card(card_uid)))
	info.add_child(UiKit.label("Teammate" if str(p.get("role", "")) == "teammate" else "Opponent", 17, UiKit.MUTED))
	top.add_child(info)
	var uid := str(p.get("user_id", ""))
	if p.get("connected", false):
		top.add_child(UiKit.label("Connected", 18, UiKit.OK))
	elif p.get("can_request", false):
		top.add_child(_small("Connect", func() -> void: await connect_to(uid)))
	if str(p.get("role", "")) == "teammate":
		if waiting_for == uid:
			top.add_child(UiKit.label("Waiting for them…", 17, UiKit.WARN))
		else:
			top.add_child(_small("Play again", func() -> void: await play_again(uid)))
	var uname := str(p.get("username", ""))
	top.add_child(_small("Unmute" if MuteList.has_id(uid) else "Mute", func() -> void: await toggle_mute(uid, uname)))
	top.add_child(_small("Report", func() -> void: open_report(uid, uname)))
	# Vouch: one tag per person (TRU-001); shows what you gave.
	var tags := HBoxContainer.new()
	tags.add_theme_constant_override("separation", 6)
	if vouched.has(uid):
		tags.add_child(UiKit.label(UiKit.t("You vouched: %s ✓") % SocialApi.VOUCH_LABELS[vouched[uid]], 17, UiKit.OK))
	else:
		tags.add_child(UiKit.label("Vouch:", 17, UiKit.MUTED))
		for v in SocialApi.VOUCHES:
			var b := _small(SocialApi.VOUCH_LABELS[v], func() -> void: await vouch(uid, v))
			b.custom_minimum_size = Vector2(0, 48)
			b.add_theme_font_size_override("font_size", 15)
			tags.add_child(b)
	col.add_child(tags)
	return card


func _small(text: String, action: Callable) -> Button:
	var b := UiKit.button(text, 18, action)
	b.custom_minimum_size = Vector2(120, 54)
	return b


# ---------------------------------------------------------------- actions (also called by tests)

## MM-005: ask to play again with my partner. Nothing is sent to them: if they tap too within 2 minutes we're put
## in a party (then the lobby opens the party screen for the ready check). Keeps asking while this screen is open.
func play_again(user_id: String) -> void:
	waiting_for = user_id
	_render()
	UiKit.set_message(_message, "If your partner taps Play again too, you'll be teamed up.", UiKit.MUTED)
	var started := Time.get_ticks_msec()
	while is_inside_tree() and waiting_for == user_id:
		var r: Dictionary = await api.play_again(user_id)
		if not r.ok:
			waiting_for = ""
			UiKit.set_message(_message, r.error, UiKit.BAD)
			_render()
			return
		if r.data.get("ok", false):
			waiting_for = ""
			PartyScreen.open_on_menu = true
			UiKit.set_message(_message, "You're teamed up! Head to the lobby for the ready check.", UiKit.OK)
			party_formed.emit()
			return
		if play_again_poll <= 0.0 or Time.get_ticks_msec() - started > PLAY_AGAIN_MAX_S * 1000.0:
			return
		await get_tree().create_timer(play_again_poll).timeout


## SAF-002: per-player mute from the people you just played with. They aren't told.
func toggle_mute(user_id: String, name: String) -> void:
	var on := not MuteList.has_id(user_id)
	var r: Dictionary = await MuteList.set_muted(api, user_id, name, on)
	if r.ok:
		_render()
	UiKit.set_message(_message, (UiKit.t("Muted %s. They aren't told.") % name if on else UiKit.t("Unmuted %s.") % name) if r.ok else r.error,
		UiKit.OK if r.ok else UiKit.BAD)


func connect_to(user_id: String) -> void:
	var r: Dictionary = await api.connection_request(user_id, match_id)
	if r.ok:
		for p in players:
			if p.user_id == user_id:
				p["can_request"] = false
				p["connected"] = r.data.get("connected", false)
		_render()
		UiKit.set_message(_message, "Connected!" if r.data.get("connected", false) else "Request sent.", UiKit.OK)
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


func vouch(user_id: String, category: String) -> void:
	var r: Dictionary = await api.vouch_give(user_id, match_id, category)
	if r.ok:
		vouched[user_id] = category
		_render()
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


func open_card(user_id: String) -> PlayerCard:
	var card := PlayerCard.new()
	card.api = api
	card.user_id = user_id
	card.match_id = match_id
	add_child(card)
	card.closed.connect(card.queue_free)
	card.chat_requested.connect(func(_u: String, _n: String) -> void: card.queue_free())
	return card


func open_report(user_id: String, name: String) -> ReportDialog:
	_dialog = ReportDialog.new()
	_dialog.api = api
	_dialog.target_id = user_id
	_dialog.target_name = name
	_dialog.match_id = match_id
	add_child(_dialog)
	_dialog.closed.connect(_dialog.queue_free)
	_dialog.done.connect(func(_blocked: bool) -> void:
		_dialog.queue_free()
		await load_players())
	return _dialog
