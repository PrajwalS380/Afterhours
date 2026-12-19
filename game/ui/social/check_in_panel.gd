class_name CheckInPanel
extends Control
## The date check-in screen (DATE-012, D-1175): schedule "check on me", keep a trusted contact on this phone, and the
## help list. `help_only` opens straight on the help list (from the "Are you okay?" card's "Get help"). Works with no
## connection: nothing here talks to the server. Emits `closed`.

signal closed

var help_only := false
var opened_links: Array = []             ## tests read what would have been opened
var _body: VBoxContainer
var _message: Label
var _name: LineEdit
var _number: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Get help" if help_only else "Check on me")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	render()


func render() -> void:
	for c in _body.get_children():
		c.queue_free()
	if help_only:
		help()
		return
	var info := UiKit.label(UiKit.t("Meeting someone? We'll ask if you're okay at the time you pick. It stays on this phone: no location, nothing sent."), 19, UiKit.TEXT)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(info)
	var at := CheckIn.scheduled_at()
	if at > CheckIn.now_s():
		var left := (at - CheckIn.now_s() + 59) / 60
		_body.add_child(UiKit.label(UiKit.t("We'll check on you in %d min.") % left, 20, UiKit.OK))
		if PhoneReminders.available() and not PhoneReminders.can_notify():
			var hint := UiKit.label(UiKit.t("Allow notifications for AFTERHOURS so this reaches you even when the app is closed."), 17, UiKit.WARN)
			hint.name = "NotifyHint"
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(hint)
		_body.add_child(UiKit.button("Cancel the check-in", 20, func() -> void:
			CheckIn.cancel()
			render()))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_body.add_child(row)
		for m in CheckIn.CHOICES:
			var b := UiKit.button(UiKit.t("In %d min") % m, 20, func() -> void:
				CheckIn.schedule(m)
				render())
			b.name = "In%d" % m
			row.add_child(b)
	_body.add_child(UiKit.section("Trusted contact (only on this phone)"))
	var t := CheckIn.trusted()
	_name = LineEdit.new()
	_name.name = "TrustedName"
	_name.placeholder_text = UiKit.t("Name")
	_name.text = t.name
	_name.custom_minimum_size = Vector2(0, 56)
	_body.add_child(_name)
	_number = LineEdit.new()
	_number.name = "TrustedNumber"
	_number.placeholder_text = UiKit.t("Phone number")
	_number.text = t.number
	_number.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PHONE
	_number.custom_minimum_size = Vector2(0, 56)
	_body.add_child(_number)
	_body.add_child(UiKit.button("Save contact", 20, func() -> void:
		CheckIn.set_trusted(_name.text, _number.text)
		UiKit.set_message(_message, UiKit.t("Saved on this phone."), UiKit.OK)))
	help()


## Emergency number first (edge case), then the trusted contact, then the helplines. Works offline (AC4).
func help() -> void:
	_body.add_child(UiKit.section("Help, any time"))
	var first: Dictionary = UnsafePanel.HELP_FALLBACK[0]
	var sos := UiKit.button(UiKit.t("Call %s · %s") % [first.number, first.name], 22, func() -> void: _open("tel:" + str(first.number)))
	sos.name = "Emergency"
	sos.add_theme_color_override("font_color", UiKit.BAD)
	_body.add_child(sos)
	var t := CheckIn.trusted()
	if t.number != "":
		var who: String = t.name if t.name != "" else t.number
		var call := UiKit.button(UiKit.t("Call %s") % who, 20, func() -> void: _open("tel:" + t.number))
		call.name = "CallTrusted"
		_body.add_child(call)
		_body.add_child(UiKit.button(UiKit.t("Text %s") % who, 20, func() -> void:
			_open("sms:%s?body=%s" % [t.number, UiKit.t("I'm not okay. Please call me.").uri_encode()])))
	for h in UnsafePanel.HELP_FALLBACK.slice(1):
		_body.add_child(UiKit.button(UiKit.t("Call %s · %s") % [h.number, h.name], 20, func() -> void: _open("tel:" + str(h.number))))


func _open(link: String) -> void:
	opened_links.append(link)
	if not OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		OS.shell_open(link)
