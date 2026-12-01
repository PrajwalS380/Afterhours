class_name InviteCodeScreen
extends Control
## Closed beta (Agent B's B-26). Two uses:
##   • `mode = "redeem"`: the "Got an invite code?" step after age and consent, while the closed beta is on.
##     Emits `redeemed` when the code works.
##   • `mode = "mine"`: "My invite codes" — your 3 personal codes to invite friends (one person each).
## Emits `closed` (Back).

signal closed
signal redeemed

var api = SocialApi.new()
var mode := "redeem"
var codes: Array = []
var _body: VBoxContainer
var _message: Label
var _input: LineEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Got an invite code?" if mode == "redeem" else "My invite codes")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	if mode == "redeem":
		_build_redeem()
	else:
		await load_codes()


func _build_redeem() -> void:
	_body.add_child(UiKit.label("AFTERHOURS is in a closed playtest. Enter the code a friend or the team sent you.", 20, UiKit.TEXT))
	_input = LineEdit.new()
	_input.placeholder_text = UiKit.t("AH-XXXX-XXXX")
	_input.max_length = 20
	_input.custom_minimum_size = Vector2(0, 64)
	_input.add_theme_font_size_override("font_size", 26)
	_body.add_child(_input)
	_body.add_child(UiKit.button("Join the playtest", 22, func() -> void: await redeem(_input.text)))


func redeem(code: String) -> void:
	var r: Dictionary = await api.beta_redeem(code)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	UiKit.set_message(_message, "You're in. Welcome!", UiKit.OK)
	redeemed.emit()


func load_codes() -> void:
	var r: Dictionary = await api.beta_my_codes()
	if not is_inside_tree():
		return
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	codes = r.data.get("codes", [])
	UiKit.set_message(_message, "Each code lets one friend in. Codes last 30 days.", UiKit.MUTED)
	for c in codes:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := UiKit.label(code_line(c), 22, UiKit.MUTED if c.get("used", false) or c.get("expired", false) else UiKit.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if not c.get("used", false) and not c.get("expired", false):
			var code := str(c.get("code", ""))
			row.add_child(UiKit.button("Copy", 18, func() -> void:
				DisplayServer.clipboard_set(code)
				UiKit.set_message(_message, "Copied. Send it to one friend.", UiKit.OK)))
		_body.add_child(row)


## "AH-7KQM-2XTP · used" — never who used it.
static func code_line(c: Dictionary) -> String:
	var state := "used" if c.get("used", false) else "expired" if c.get("expired", false) else "ready to send"
	return "%s · %s" % [str(c.get("code", "")), state]
