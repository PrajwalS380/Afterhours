class_name UnsafePanel
extends Control
## "I feel unsafe" (Agent B's B-36, D-146): the second tap of a two-tap confirm. Yes → the server at once ends any
## date or call with that person, blocks them and files an URGENT report; they are never told. Then helplines.
## Helplines always show, even if the server can't be reached (the built-in list below).
## Emits `done` after the server confirmed, `closed` when the player leaves.

signal done
signal closed

## Shown when the server's list (remote config `help_lines`) can't be fetched. Same as the server's default.
const HELP_FALLBACK := [{"name": "Emergency (police, ambulance, fire)", "number": "112"},
	{"name": "Women's helpline", "number": "181"},
	{"name": "Cyber crime helpline", "number": "1930", "web": "https://cybercrime.gov.in"}]

var api = SocialApi.new()
var with_id := ""
var with_name := ""
var context := "card"                ## "chat" | "date" | "call" | "card"
var finished := false
var opened_links: Array = []         ## tests read what would have been opened
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("I feel unsafe")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_message = UiKit.label("", 19, UiKit.MUTED)
	p.body.add_child(_message)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 10)
	p.body.add_child(_body)
	_ask()


func _ask() -> void:
	var l := UiKit.label(UiKit.t("We'll end any date or call with %s, block them and send an urgent report to our safety team. They won't be told.") % with_name, 20, UiKit.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(l)
	var yes := UiKit.button("Yes, do it now", 22, func() -> void: await confirm())
	yes.add_theme_color_override("font_color", UiKit.BAD)
	_body.add_child(yes)
	_body.add_child(UiKit.button("Cancel", 20, func() -> void: closed.emit()))
	_help(HELP_FALLBACK)


func confirm() -> void:
	var r: Dictionary = await api.i_feel_unsafe(with_id, context)
	if not is_inside_tree():
		return
	for c in _body.get_children():
		c.queue_free()
	if r.ok:
		finished = true
		UiKit.set_message(_message, UiKit.t("Done. %s is blocked and our safety team will look at this urgently.") % with_name, UiKit.OK)
		done.emit()
		_help(r.data.get("help", HELP_FALLBACK) if typeof(r.data) == TYPE_DICTIONARY else HELP_FALLBACK)
	else:
		UiKit.set_message(_message, UiKit.t("We couldn't reach our server: %s If you are in danger, call 112 now.") % r.error, UiKit.BAD)
		_body.add_child(UiKit.button("Try again", 20, func() -> void: await confirm()))
		_help(HELP_FALLBACK)
	_body.add_child(UiKit.button("Close", 20, func() -> void: closed.emit()))


## "Call 112 · Emergency (police, ambulance, fire)" buttons, plus the website when there is one.
func _help(lines: Array) -> void:
	_body.add_child(UiKit.section("Help, any time"))
	for h in lines:
		if typeof(h) != TYPE_DICTIONARY:
			continue
		var number := str(h.get("number", ""))
		_body.add_child(UiKit.button(UiKit.t("Call %s · %s") % [number, str(h.get("name", ""))], 20, func() -> void: _open("tel:" + number)))
		var web := str(h.get("web", ""))
		if web.begins_with("https://"):
			_body.add_child(UiKit.button(UiKit.t("Open %s") % web.trim_prefix("https://"), 18, func() -> void: _open(web)))


func _open(link: String) -> void:
	opened_links.append(link)
	if not OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		OS.shell_open(link)
