class_name NotesApp
extends Control
## The hideout phone's "Notes" (DR-064, D-1123): a plain notepad, and the Insider's secret app underneath it.
## Anyone sees a notepad (kept on this phone). Only a player with a handler's offer, or who works for one, sees the
## "Drafts" below it: the offer (accept, refuse, or tell your crew), the handler's tasks and how many leaks are left
## this week. It is local UI: nothing of it is ever drawn for anyone else (AC1).
## Quick-hide (AC1, < 200 ms): the ✕, a fast swipe down or a two-finger tap anywhere, or the app losing focus hides it
## at once (the secret part is freed in the same frame) and emits `closed`.

signal closed

const NOTE_KEY := "notes_text"
const HANDLER_LINES := {
	"Inspector Rao": "\"Nobody needs to know we talk. Just tell me where they meet.\"",
	"Vik of the Tanners": "\"Your crew won't miss one page of a plan. I pay on time.\"",
	"Mr. Seth": "\"The Syndicate remembers its friends. And everyone else.\"",
}

var api = SocialApi.new()
var world_id := ""
var offer := {}                          ## insider_offer's offer ({} = none)
var status := "none"                     ## "none" | "insider" | "double"
var tasks: Array = []
var leaks_left := 0
var handler := ""
var hidden_at_usec := 0                  ## when the last quick-hide ran (tests check the latency)
var _secret: VBoxContainer
var _message: Label
var _pad: TextEdit


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var p := UiKit.page(UiKit.t("Notes"))
	add_child(p.root)
	(p.back as Button).pressed.connect(hide_now)
	_pad = TextEdit.new()
	_pad.name = "Pad"
	_pad.custom_minimum_size = Vector2(0, 220)
	_pad.placeholder_text = UiKit.t("Shopping, numbers to remember, whatever…")
	var saved = Settings.get_value("profile", NOTE_KEY)
	_pad.text = str(saved) if saved != null else ""
	_pad.text_changed.connect(func() -> void: Settings.set_value("profile", NOTE_KEY, _pad.text))
	p.body.add_child(_pad)
	_message = UiKit.label("", 17, UiKit.MUTED)
	_message.name = "Message"
	p.body.add_child(_message)
	_secret = VBoxContainer.new()
	_secret.name = "Drafts"
	_secret.add_theme_constant_override("separation", 10)
	p.body.add_child(_secret)
	if world_id == "":
		var w = Settings.get_value("profile", "world_id")
		world_id = str(w) if w != null else ""
	if world_id != "":
		await reload()


func reload() -> void:
	var o: Dictionary = await api.insider_offer(world_id)
	if not is_inside_tree():
		return
	offer = o.data.get("offer", {}) if o.ok and o.data is Dictionary and o.data.get("offer") is Dictionary else {}
	status = str(o.data.get("status", "none")) if o.ok and o.data is Dictionary else "none"
	tasks = []
	if status != "none":
		var t: Dictionary = await api.insider_tasks(world_id)
		if not is_inside_tree():
			return
		if t.ok and t.data is Dictionary:
			tasks = t.data.get("tasks", []) if t.data.get("tasks") is Array else []
			leaks_left = int(t.data.get("leaks_left_week", 0))
			handler = str(t.data.get("handler", ""))
	_render()


## The quick-hide: everything secret is gone in this same frame.
func hide_now() -> void:
	hidden_at_usec = Time.get_ticks_usec()
	visible = false
	if _secret:
		for c in _secret.get_children():
			_secret.remove_child(c)
			c.queue_free()
	closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and (event as InputEventScreenDrag).velocity.y > 1800.0:
		hide_now()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed and (event as InputEventScreenTouch).index >= 1:
		hide_now()                       # a second finger down: two-finger tap


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and visible:
		hide_now()


func _render() -> void:
	for c in _secret.get_children():
		_secret.remove_child(c)
		c.queue_free()
	if offer.is_empty() and status == "none":
		return
	_secret.add_child(UiKit.section(UiKit.t("Drafts")))
	if status == "none":
		var card := UiKit.card()
		card.name = "Offer"
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		card.add_child(col)
		col.add_child(UiKit.label(str(offer.get("handler", "")), 20, UiKit.TEXT))
		col.add_child(_wrap(UiKit.label(str(offer.get("ask", "")), 18, UiKit.TEXT)))
		col.add_child(_wrap(UiKit.label(UiKit.t("Pays %d a job.") % int(offer.get("pay", 0)), 17, UiKit.OK)))
		col.add_child(_wrap(UiKit.label(str(offer.get("risk", "")), 16, UiKit.WARN)))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		for a in [["accept", "Take the work"], ["refuse", "Say no"], ["tell_crew", "Tell my crew"]]:
			var b := UiKit.button(UiKit.t(a[1]), 18, func() -> void: await answer(str(a[0])))
			b.name = "Answer_" + str(a[0])
			row.add_child(b)
		col.add_child(row)
		_secret.add_child(card)
		return
	_secret.add_child(UiKit.label(handler, 20, UiKit.TEXT))
	if HANDLER_LINES.has(handler):
		_secret.add_child(_wrap(UiKit.label(UiKit.t(HANDLER_LINES[handler]), 17, UiKit.MUTED)))
	if status == "double":
		_secret.add_child(_wrap(UiKit.label(UiKit.t("Your crew knows. Anything you pass on, they chose."), 17, UiKit.OK)))
	_secret.add_child(UiKit.label(UiKit.t("Leaks left this week: %d") % leaks_left, 17, UiKit.MUTED))
	if tasks.is_empty():
		_secret.add_child(_wrap(UiKit.label(UiKit.t("Nothing for now. Tasks come with your crew's plans, jobs and wars."), 17, UiKit.MUTED)))
	for t in tasks:
		var l := _wrap(UiKit.label("· " + UiKit.t(str(t.get("text", ""))), 18, UiKit.TEXT))
		l.name = "Task_" + str(t.get("kind", ""))
		_secret.add_child(l)
		if str(t.get("kind", "")) == "war_target":
			var send := UiKit.button(UiKit.t("Send the target"), 18, func() -> void: await send_war_target())
			send.name = "SendWarTarget"
			_secret.add_child(send)
	var quit := UiKit.button(UiKit.t("Stop working for them"), 17, func() -> void: await quit_handler())
	quit.name = "Quit"
	_secret.add_child(quit)


func answer(what: String) -> void:
	var r: Dictionary = await api.insider_answer(world_id, str(offer.get("id", "")), what)
	if not is_inside_tree():
		return
	UiKit.set_message(_message, "" if r.ok else str(r.get("error", "")), UiKit.BAD)
	if r.ok:
		LiveOps.track("insider_offer_answer", {"answer": what})
		await reload()


func send_war_target() -> void:
	var r: Dictionary = await api.info_copy(world_id, "war_target")
	if not is_inside_tree():
		return
	if r.ok and r.data is Dictionary:
		UiKit.set_message(_message, copy_line(r.data), UiKit.WARN if r.data.get("traced", false) else UiKit.OK)
		await reload()
	else:
		UiKit.set_message(_message, str(r.get("error", "")), UiKit.BAD)


func quit_handler() -> void:
	var r: Dictionary = await api.insider_quit(world_id)
	if r.ok and is_inside_tree():
		await reload()


## What a copy cost and paid, in words (also used by the planning table and tests).
static func copy_line(d: Dictionary) -> String:
	var line := UiKit.t("Sent. %d paid.") % int(d.get("paid", 0))
	if d.get("traced", false):
		line += " " + UiKit.t("Someone may have noticed: you left a trace.")
	return line


func _wrap(l: Label) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l
