class_name ChatScreen
extends Control
## One conversation with a connection (PHN-002). Messages arrive filtered for me by the server (my chat
## filter; contact details hidden, SAF-004/005). A money-request message from them shows a scam warning with a
## one-tap report (SAF-006). Refreshes every few seconds while open (no live socket yet). Emits `closed`.

signal closed

const REFRESH_S := 4.0
const MAX_LEN := 500

var api = SocialApi.new()
var other_id := ""
var other_name := ""
var messages: Array = []             ## oldest first
var their_read_at := 0
var has_more := false
var _list: VBoxContainer
var _scroll: ScrollContainer
var _input: LineEdit
var _banner: PanelContainer
var _message: Label
var _timer: Timer
var _dialog: ReportDialog


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(other_name)
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_scroll = p.scroll
	_list = p.body
	var col: VBoxContainer = p.column
	_banner = UiKit.card()
	var brow := HBoxContainer.new()
	_banner.add_child(brow)
	var warn := UiKit.label("⚠ This looks like a request for money or payments. Never send money to people you met in the game.", 18, UiKit.WARN)
	brow.add_child(warn)
	brow.add_child(UiKit.button("Report", 18, func() -> void: open_report()))
	_banner.visible = false
	col.add_child(_banner)
	col.move_child(_banner, 1)   # just under the top bar
	var unsafe := UiKit.button("I feel unsafe", 18, func() -> void: open_unsafe())
	unsafe.add_theme_color_override("font_color", UiKit.BAD)
	col.add_child(unsafe)
	col.move_child(unsafe, 2)    # always visible under the top bar (B-36)
	_message = UiKit.label("", 17, UiKit.MUTED)
	col.add_child(_message)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_input = LineEdit.new()
	_input.placeholder_text = UiKit.t("Message %s") % other_name
	_input.max_length = MAX_LEN
	_input.custom_minimum_size = Vector2(0, 64)
	_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_input.add_theme_font_size_override("font_size", 21)
	_input.text_submitted.connect(func(_t: String) -> void: send())
	row.add_child(_input)
	var go := UiKit.button("Send", 21, send)
	go.custom_minimum_size = Vector2(130, 64)
	row.add_child(go)
	_timer = Timer.new()
	_timer.wait_time = REFRESH_S
	_timer.timeout.connect(refresh)
	add_child(_timer)
	_timer.start()
	await refresh()


## Loads the newest page (also marks the conversation read).
func refresh() -> void:
	var r: Dictionary = await api.chat_history(other_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	messages = r.data.get("messages", [])
	their_read_at = int(r.data.get("their_read_at", 0))
	has_more = bool(r.data.get("more", false))
	_render()


func load_earlier() -> void:
	if messages.is_empty():
		return
	var r: Dictionary = await api.chat_history(other_id, str(messages[0].id))
	if r.ok:
		messages = (r.data.get("messages", []) as Array) + messages
		has_more = bool(r.data.get("more", false))
		_render(false)


func send() -> void:
	var text := _input.text.strip_edges()
	if text == "":
		return
	_input.text = ""
	var r: Dictionary = await api.chat_send(other_id, text)
	if not r.ok:
		_input.text = text   # keep what they typed
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	UiKit.set_message(_message, "")
	await refresh()


func _render(scroll_to_end := true) -> void:
	for c in _list.get_children():
		c.queue_free()
	if has_more:
		_list.add_child(UiKit.button("Load earlier messages", 18, load_earlier))
	if messages.is_empty():
		_list.add_child(UiKit.label(UiKit.t("Say hi to %s. Be kind — and never share money, OTPs or passwords.") % other_name, 19, UiKit.MUTED))
	var scam := false
	var last_mine_at := 0
	for m in messages:
		_list.add_child(_bubble(m))
		if not m.get("from_me", false) and str(m.get("warning", "")) == "scam":
			scam = true
		if m.get("from_me", false):
			last_mine_at = int(m.get("at", 0))
	if last_mine_at > 0 and their_read_at >= last_mine_at:
		var seen := UiKit.label("Seen", 15, UiKit.MUTED)
		seen.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_list.add_child(seen)
	_banner.visible = scam
	if scroll_to_end:
		await get_tree().process_frame
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)


func _bubble(m: Dictionary) -> Control:
	var mine: bool = m.get("from_me", false)
	var row := HBoxContainer.new()
	if mine:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer)
	var card := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(UiKit.NEON, 0.22) if mine else UiKit.PANEL
	st.set_corner_radius_all(14)
	st.set_content_margin_all(12)
	card.add_theme_stylebox_override("panel", st)
	card.custom_minimum_size = Vector2(0, 0)
	card.size_flags_stretch_ratio = 3.0
	var text := UiKit.label(str(m.get("text", "")), 20, UiKit.TEXT)
	text.custom_minimum_size = Vector2(min(720, 40 + str(m.get("text", "")).length() * 11), 0)
	card.add_child(text)
	row.add_child(card)
	if not mine:
		var spacer2 := Control.new()
		spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(spacer2)
	return row


## B-36: two taps — this one opens the confirm. When it's done the chat closes (they're blocked now).
func open_unsafe() -> UnsafePanel:
	var u := UnsafePanel.new()
	u.api = api
	u.with_id = other_id
	u.with_name = other_name
	u.context = "chat"
	add_child(u)
	u.closed.connect(func() -> void:
		u.queue_free()
		if u.finished:
			closed.emit())
	return u


func open_report() -> ReportDialog:
	_dialog = ReportDialog.new()
	_dialog.api = api
	_dialog.target_id = other_id
	_dialog.target_name = other_name
	_dialog.category = "scam"
	add_child(_dialog)
	_dialog.closed.connect(_dialog.queue_free)
	_dialog.done.connect(func(blocked: bool) -> void:
		_dialog.queue_free()
		if blocked:
			closed.emit()
		else:
			UiKit.set_message(_message, "Thanks — our team will review your report.", UiKit.OK))
	return _dialog


## Tests.
func type_text(text: String) -> void:
	_input.text = text
