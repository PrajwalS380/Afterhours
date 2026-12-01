class_name UsernamePicker
extends Control
## Choose or change your username (ACC-006, D-100). Checks while you type (after a short pause, so the
## server isn't asked on every key), explains why a name can't be used, and reminds you not to use your
## real name. Emits `saved(name)` or `closed`.

signal saved(name: String)
signal closed

const CHECK_DELAY := 0.5

var api = SocialApi.new()            ## any object with username_check / username_set (tests pass a fake)
var first_time := false              ## onboarding: no Back button, a friendlier title
var _input: LineEdit
var _status: Label
var _save: Button
var _timer: Timer
var _checked := ""
var _available := false


func _ready() -> void:
	var p := UiKit.page("Pick your name" if first_time else "Change username")
	add_child(p.root)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(p.back as Button).visible = not first_time
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	var body: VBoxContainer = p.body
	body.add_child(UiKit.label("This is how other players see you. 3–16 letters, numbers, _ or .", 20, UiKit.TEXT))
	body.add_child(UiKit.label("Don't use your real name — you choose later who gets to know it.", 18, UiKit.WARN))
	_input = LineEdit.new()
	_input.placeholder_text = UiKit.t("e.g. night_owl")
	_input.max_length = 16
	_input.custom_minimum_size = Vector2(0, 72)
	_input.add_theme_font_size_override("font_size", 28)
	_input.text_changed.connect(_on_text_changed)
	body.add_child(_input)
	_status = UiKit.label("", 19, UiKit.MUTED)
	body.add_child(_status)
	_save = UiKit.button("Save", 24, save)
	_save.disabled = true
	body.add_child(_save)
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = CHECK_DELAY
	_timer.timeout.connect(check_now)
	add_child(_timer)


func _on_text_changed(_t: String) -> void:
	_available = false
	_save.disabled = true
	UiKit.set_message(_status, "")
	_timer.start()


## Asks the server whether the typed name can be used (also called by tests).
func check_now() -> void:
	var name := _input.text.strip_edges()
	if name.length() < 3:
		UiKit.set_message(_status, "At least 3 characters.", UiKit.MUTED)
		return
	_checked = name
	var r: Dictionary = await api.username_check(name)
	if _input.text.strip_edges() != name:
		return   # the player kept typing; a newer check is coming
	if not r.ok:
		UiKit.set_message(_status, r.error, UiKit.BAD)
	elif r.data.get("available", false):
		_available = true
		_save.disabled = false
		UiKit.set_message(_status, UiKit.t("✓ %s is free") % name, UiKit.OK)
	else:
		UiKit.set_message(_status, str(r.data.get("message", "That name can't be used.")), UiKit.BAD)


func save() -> void:
	if not _available:
		return
	_save.disabled = true
	var r: Dictionary = await api.username_set(_checked)
	if r.ok:
		saved.emit(str(r.data.get("username", _checked)))
	else:
		_save.disabled = false
		UiKit.set_message(_status, r.error, UiKit.BAD)


## Tests: type a name.
func type_name(name: String) -> void:
	_input.text = name
	_on_text_changed(name)
