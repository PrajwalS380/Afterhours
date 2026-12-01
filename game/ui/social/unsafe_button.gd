class_name UnsafeButton
extends VBoxContainer
## "I feel unsafe" (Agent B's B-36): one button in chat, the date room and the player card. First tap asks to
## confirm; a second tap within CONFIRM_S ends any date or call with that person, blocks them and sends an urgent
## report — all in one step — then shows helplines (112, 181, 1930). Emits `done(result)`.

signal done(result: Dictionary)

const CONFIRM_S := 5.0
const LABEL := "I feel unsafe"
const CONFIRM := "Tap again: end, block and report"

var api = SocialApi.new()
var other_id := ""
var context := "chat"                ## chat | date | call | card
var armed := false
var confirm_s := CONFIRM_S           ## tests set 0 (no timer)
var result := {}
var _button: Button
var _help: VBoxContainer


func _init(p_api = null, p_other := "", p_context := "chat") -> void:
	if p_api != null:
		api = p_api
	other_id = p_other
	context = p_context


func _ready() -> void:
	_button = UiKit.button(LABEL, 19, press)
	_button.add_theme_color_override("font_color", UiKit.BAD)
	add_child(_button)
	_help = VBoxContainer.new()
	add_child(_help)


## First tap arms it; a second tap within CONFIRM_S acts.
func press() -> void:
	if not armed:
		armed = true
		_button.text = CONFIRM
		if is_inside_tree() and confirm_s > 0.0:
			await get_tree().create_timer(confirm_s).timeout
			if armed and result.is_empty():
				armed = false
				_button.text = LABEL
		return
	armed = false
	var r: Dictionary = await api.i_feel_unsafe(other_id, context)
	result = r.data if r.ok else {"ok": false, "error": r.error, "help": []}
	_show_help()
	done.emit(result)


## "112 · Emergency (police, ambulance, fire)" lines, plus what was done.
static func help_lines(r: Dictionary) -> Array:
	var out := []
	if r.get("blocked", false):
		out.append("Done: the date or call is over, they're blocked, and our team has an urgent report. They won't be told.")
	for h in r.get("help", []):
		out.append("%s  ·  %s%s" % [str(h.get("number", "")), str(h.get("name", "")), ("  ·  " + str(h.web)) if h.has("web") else ""])
	return out


func _show_help() -> void:
	_button.text = LABEL
	_button.disabled = true
	for c in _help.get_children():
		c.queue_free()
	if not result.get("ok", true):
		_help.add_child(UiKit.label(str(result.get("error", "")), 18, UiKit.BAD))
	_help.add_child(UiKit.label("If you are in danger, call 112 now.", 20, UiKit.BAD))
	for line in help_lines(result):
		_help.add_child(UiKit.label(line, 18, UiKit.TEXT))
