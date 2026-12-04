class_name MeetChecklist
extends Control
## Planning to meet in real life (DATE-011, D-1066). Before you can mark "we plan to meet", you tick four safety
## checks — every time; nothing is remembered, so skipping just shows them again. A warning when either of you
## isn't verified. A link to the safety center (SAF-015). It never asks for, stores or shares a location.
## Your mark is private until you've both marked; then it goes in your Memory Book. Emits `closed`.

signal closed

const CHECKS := ["verified", "video_call", "public_place", "trusted_contact"]   ## same ids as the server


## The checklist lines, translated (AC4).
static func check_text(id: String) -> String:
	match id:
		"verified":
			return UiKit.t("I checked whether they're verified (the ✓ on their card).")
		"video_call":
			return UiKit.t("We've had a video call, so I know they're the person in their photos.")
		"public_place":
			return UiKit.t("We'll meet in a busy public place and get there and home on our own.")
		"trusted_contact":
			return UiKit.t("I'll tell a friend who I'm meeting, where and when, and check in after.")
	return id

var api = SocialApi.new()
var other_id := ""
var other_name := ""
var status := {}
var ticked := {}
var safety: Control
var _body: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page(UiKit.t("Planning to meet %s") % other_name)
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	_body = p.body
	_message = UiKit.label("", 18, UiKit.MUTED)
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	render()
	await reload()


func reload() -> void:
	var r: Dictionary = await api.meet_plan_status(other_id)
	if not is_inside_tree():
		return
	if r.ok:
		status = r.data
		render()
	else:
		UiKit.set_message(_message, str(r.error), UiKit.BAD)


func all_ticked() -> bool:
	for k in CHECKS:
		if ticked.get(k, false) != true:
			return false
	return true


func render() -> void:
	for c in _body.get_children():
		if c != _message:
			_body.remove_child(c)    # detach now, so the new buttons keep their names
			c.queue_free()
	if _message.get_parent() == null:
		_body.add_child(_message)
	var v: Dictionary = status.get("verified", {}) if status.get("verified") is Dictionary else {}
	if not status.is_empty() and v.get("them", false) != true:
		_body.add_child(_wrap(UiKit.t("%s hasn't verified their selfie yet. Be extra careful: they may not be who they say they are.") % other_name, 18, UiKit.WARN))
	if not status.is_empty() and v.get("me", false) != true:
		_body.add_child(_wrap(UiKit.t("You haven't verified your selfie yet. Verifying helps them trust that you're real."), 17, UiKit.WARN))
	if status.get("both", false) == true:
		_body.add_child(_wrap(UiKit.t("You and %s both plan to meet. Stay safe, and leave any time you feel uncomfortable.") % other_name, 20, UiKit.OK))
	elif status.get("me", false) == true:
		_body.add_child(_wrap(UiKit.t("You've marked it. If %s marks it too, it goes in your Memory Book.") % other_name, 18, UiKit.CYAN))
	_body.add_child(UiKit.section("Before you meet"))
	for k in CHECKS:
		var key: String = k
		var box := CheckButton.new()
		box.name = "Check_" + key
		box.text = check_text(key)
		box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_theme_font_size_override("font_size", 18)
		box.custom_minimum_size = Vector2(0, 56)
		box.button_pressed = ticked.get(key, false) == true
		box.toggled.connect(func(on: bool) -> void:
			ticked[key] = on
			var go := _body.find_child("MarkMeet", true, false) as Button
			if go:
				go.disabled = not all_ticked())
		_body.add_child(box)
	_body.add_child(_wrap(UiKit.t("Never share your live location or home address in the app or with someone you've just met. AFTERHOURS never asks for it."), 17, UiKit.MUTED))
	_body.add_child(UiKit.button("Open the safety center", 19, func() -> void: open_safety()))
	if status.get("me", false) == true:
		_body.add_child(UiKit.button("Take my mark back", 19, func() -> void: await unmark()))
	else:
		var go := UiKit.button("We plan to meet", 21, func() -> void: await mark())
		go.name = "MarkMeet"
		go.disabled = not all_ticked()
		_body.add_child(go)


func mark() -> void:
	if not all_ticked():
		UiKit.set_message(_message, "Go through the safety checklist first.", UiKit.BAD)
		return
	var r: Dictionary = await api.meet_plan_set(other_id, CHECKS)
	if not is_inside_tree():
		return
	ticked.clear()                      # next time, the checklist starts fresh
	if r.ok:
		status = r.data
		UiKit.set_message(_message, "", UiKit.MUTED)
		render()
	else:
		UiKit.set_message(_message, str(r.error), UiKit.BAD)


func unmark() -> void:
	var r: Dictionary = await api.meet_plan_clear(other_id)
	if is_inside_tree() and r.ok:
		status = r.data
		render()


func open_safety() -> Control:
	safety = SafetyCenter.new()
	safety.api = api
	safety.closed.connect(func() -> void: safety.queue_free())
	add_child(safety)
	return safety


func _wrap(text: String, size: int, color: Color) -> Label:
	var l := UiKit.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
