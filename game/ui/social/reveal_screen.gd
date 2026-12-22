class_name RevealScreen
extends Control
## Slow Reveal with one connection (TRU-005/006/008, PHN-007; Agent B's B-13). Each of you picks how much you want to
## share; what applies is the LOWER of the two — so going further needs both, and stepping back is instant (and
## never announced). Levels: 1 avatar + chat · 2 first name + voice · 3 real photo · 4 video · 5 phone numbers.
## Phone numbers need an extra yes from both and a "this can't be taken back" confirmation. Emits `closed`.

signal closed

const LEVELS := ["", "Avatar, username and chat", "First name and voice calls", "Real photo (both selfie-verified)",
	"Avatar video, then real video", "Phone numbers (both must agree)"]
const CAPS := {"verification": "Level 3 and up need both of you to pass the selfie check (Discover → Verify to use Dates).",
	"trust_level": "Phone numbers need both of you at Trust Level 5."}

var api = SocialApi.new()
var other_id := ""
var other_name := ""
var state := {}
var _body: VBoxContainer
var _message: Label
var _confirm: CheckBox
var _number: LineEdit
var _first: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Reveal · " + other_name)
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("Loading…", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.reveal_get(other_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	state = r.data
	_render()


func _render() -> void:
	for c in _body.get_children():
		c.queue_free()
	var level := int(state.get("level", 1))
	var mine := int(state.get("mine", 1))
	_body.add_child(UiKit.label(UiKit.t("You share Level %d: %s") % [level, LEVELS[clampi(level, 1, 5)]], 24, UiKit.NEON))
	if str(state.get("first_name", "")) != "":
		_body.add_child(UiKit.label(UiKit.t("Their first name: %s") % state.first_name, 20, UiKit.TEXT))
	if level >= 2:   # PHN-004 (D-1199): voice calls from Level 2
		_body.add_child(UiKit.button(UiKit.t("Voice call %s") % other_name, 20, func() -> void: start_call()))
	if state.get("theirs_waiting", false):
		_body.add_child(UiKit.label(UiKit.t("%s would like to share more. Pick a higher level below if you're comfortable.") % other_name, 18, UiKit.WARN))
	elif mine > level:
		_body.add_child(UiKit.label(UiKit.t("You asked for Level %d — waiting for %s.") % [mine, other_name], 18, UiKit.MUTED))
	if CAPS.has(str(state.get("capped_by", ""))):
		_body.add_child(UiKit.label(CAPS[state.capped_by], 17, UiKit.MUTED))
	if level >= 3:   # TRU-007 (D-1198): real photos, checked by a moderator, screenshots blocked
		_body.add_child(UiKit.section("Photos"))
		var photos := HBoxContainer.new()
		photos.add_theme_constant_override("separation", 10)
		photos.add_child(UiKit.button(UiKit.t("See %s's photo") % other_name, 19, func() -> void: open_photo()))
		photos.add_child(UiKit.button("Your photo", 19, func() -> void: open_my_photo()))
		_body.add_child(photos)
	_body.add_child(UiKit.section("How much do you want to share?"))
	_body.add_child(UiKit.label("Going further needs both of you. Stepping back is instant, and they aren't told.", 17, UiKit.MUTED))
	for l in range(1, 6):
		var b := UiKit.button("%d · %s" % [l, LEVELS[l]], 19, func() -> void: await set_level(l))
		b.toggle_mode = true
		b.button_pressed = l == mine
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_body.add_child(b)
	# My first name (shown only from Level 2, only to people at Level 2+).
	_body.add_child(UiKit.section("Your first name"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	_first = LineEdit.new()
	_first.placeholder_text = UiKit.t("Only shown from Level 2")
	_first.max_length = 30
	_first.custom_minimum_size = Vector2(0, 56)
	_first.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_first)
	row.add_child(UiKit.button("Save", 19, func() -> void: await save_first_name(_first.text)))
	if level >= 5:
		_render_numbers()


func _render_numbers() -> void:
	_body.add_child(UiKit.section("Phone numbers"))
	if str(state.get("number", "")) != "":
		var row := HBoxContainer.new()
		_body.add_child(row)
		row.add_child(UiKit.label(UiKit.t("Their number: %s") % state.number, 20, UiKit.OK))
		row.add_child(UiKit.button("Hide it", 18, func() -> void: await hide_number()))
	if state.get("numbers_asked", false):
		var row2 := HBoxContainer.new()
		_body.add_child(row2)
		row2.add_child(UiKit.label(UiKit.t("%s asked to swap numbers.") % other_name, 19, UiKit.TEXT))
		row2.add_child(UiKit.button("Yes", 18, func() -> void: await respond_numbers(true)))
		row2.add_child(UiKit.button("No", 18, func() -> void: await respond_numbers(false)))
	else:
		_body.add_child(UiKit.button("Ask to swap numbers", 19, func() -> void: await request_numbers()))
	_body.add_child(UiKit.label("After you've both said yes, you can share yours:", 17, UiKit.MUTED))
	_number = LineEdit.new()
	_number.placeholder_text = "+91 …"
	_number.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PHONE
	_number.custom_minimum_size = Vector2(0, 56)
	_body.add_child(_number)
	_confirm = CheckBox.new()
	_confirm.text = UiKit.t("I understand my number can't be taken back once shared.")
	_confirm.add_theme_font_size_override("font_size", 18)
	_body.add_child(_confirm)
	_body.add_child(UiKit.button("Share my number", 19, func() -> void: await share_number(_number.text, _confirm.button_pressed)))


func start_call() -> CallScreen:
	var c := CallScreen.calling(other_id, other_name, api)
	CallWatch.show_call(c)
	return c


func open_photo() -> PhotoViewer:
	var v := PhotoViewer.new()
	v.api = api
	v.other_id = other_id
	v.other_name = other_name
	add_child(v)
	v.closed.connect(v.queue_free)
	return v


func open_my_photo() -> MyPhotoScreen:
	var v := MyPhotoScreen.new()
	v.api = api
	add_child(v)
	v.closed.connect(v.queue_free)
	return v


func _done(r: Dictionary, ok_text := "") -> bool:
	UiKit.set_message(_message, ok_text if r.ok else r.error, UiKit.OK if r.ok else UiKit.BAD)
	return r.ok


func set_level(level: int) -> void:
	var r: Dictionary = await api.reveal_set(other_id, level)
	var asked: bool = r.ok and r.data.get("pending", false)
	if await _done(r, ("Asked %s — it applies when they agree." % other_name) if asked else "Saved."):
		await reload()


func save_first_name(name: String) -> void:
	await _done(await api.identity_set(name.strip_edges()), "Saved. Only people at Level 2 or higher see it.")


func request_numbers() -> void:
	await _done(await api.numbers_request(other_id), "Asked. If they say yes, you can both share.")


func respond_numbers(accept: bool) -> void:
	if await _done(await api.numbers_respond(other_id, accept), "OK."):
		await reload()


func share_number(number: String, confirm: bool) -> void:
	if not confirm:
		UiKit.set_message(_message, "Tick the box first: once shared, your number can't be taken back.", UiKit.WARN)
		return
	if await _done(await api.numbers_share(other_id, number.strip_edges(), true), "Shared."):
		await reload()


func hide_number() -> void:
	if await _done(await api.numbers_hide(other_id), "Hidden from your view."):
		await reload()
