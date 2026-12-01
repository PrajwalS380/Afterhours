class_name ConsentScreen
extends Control
## Terms, privacy notice and community rules (ACC-005): a plain-language summary, the full texts one tap
## away, one required "I agree", and two separate optional choices (anonymous statistics, news) that are
## OFF by default. The server stores each version with the time. Emits `accepted`.

signal accepted

var api = SocialApi.new()
var versions := {}                   ## from account_status: the document versions being agreed to
var _agree: CheckButton
var _analytics: CheckButton
var _marketing: CheckButton
var _message: Label
var _reader: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Before you play")
	add_child(p.root)
	(p.back as Button).visible = false
	var body: VBoxContainer = p.body
	body.add_child(UiKit.label(LegalTexts.SUMMARY, 20, UiKit.TEXT))
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", 8)
	for doc in [["Terms", LegalTexts.TERMS], ["Privacy", LegalTexts.PRIVACY], ["Community rules", LegalTexts.GUIDELINES]]:
		var b := UiKit.button("Read: " + doc[0], 18)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var text: String = doc[1]
		b.pressed.connect(func() -> void: open_reader(text))
		links.add_child(b)
	body.add_child(links)
	body.add_child(UiKit.label(LegalTexts.DRAFT_NOTE, 16, UiKit.MUTED))
	_agree = _check(body, "I'm 18+ and I agree to the Terms, Privacy notice and Community rules", false)
	body.add_child(UiKit.section("Optional — you can change these later"))
	_analytics = _check(body, "Share anonymous usage statistics to help improve the game", false)
	_marketing = _check(body, "Send me news about AFTERHOURS", false)
	_message = UiKit.label("", 19, UiKit.MUTED)
	body.add_child(_message)
	body.add_child(UiKit.button("Continue", 24, submit))


func _check(parent: Control, text: String, on: bool) -> CheckButton:
	var c := CheckButton.new()
	c.text = text
	c.button_pressed = on
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.custom_minimum_size = Vector2(0, 60)
	c.add_theme_font_size_override("font_size", 19)
	parent.add_child(c)
	return c


func submit() -> void:
	if not _agree.button_pressed:
		UiKit.set_message(_message, "Please agree to continue.", UiKit.WARN)
		return
	var r: Dictionary = await api.consent_set(versions, _analytics.button_pressed, _marketing.button_pressed)
	if r.ok:
		LiveOps.set_analytics_allowed(_analytics.button_pressed)
		accepted.emit()
	else:
		UiKit.set_message(_message, r.error, UiKit.BAD)


func open_reader(text: String) -> void:
	if _reader and is_instance_valid(_reader):
		_reader.queue_free()
	var p := UiKit.page("Read")
	_reader = p.root
	(p.body as VBoxContainer).add_child(UiKit.label(text, 19, UiKit.TEXT))
	(p.back as Button).pressed.connect(_reader.queue_free)
	add_child(_reader)


## Tests.
func set_choices(agree: bool, analytics: bool, marketing: bool) -> void:
	_agree.button_pressed = agree
	_analytics.button_pressed = analytics
	_marketing.button_pressed = marketing
