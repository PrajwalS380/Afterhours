class_name CaseFilesScreen
extends Control
## Case Files (SYS-M7): pick a case, play it against bots, then decode it on the evidence board.
##   • Online: the templates from Nakama ("Pier 4 Break-in", "The Stopped Clock", …). "Start" fetches a fresh seed
##     (`case_file_start`), keeps it on the phone and opens the bot match.
##   • Offline: cases already on the phone can still be played; clues found wait until the phone is online.
##   • Each kept case: Play (again), Board (send waiting clues, then the evidence board to accuse).
## Emits `closed`; `play_requested(case)` when a match should start (the lobby opens the LAST CALL scene).

signal closed
signal play_requested(case: Dictionary)

var api = SocialApi.new()
var store := CaseFileStore.new()
var templates: Array = []
var _list: VBoxContainer
var _message: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p := UiKit.page("Case Files")
	add_child(p.root)
	(p.back as Button).pressed.connect(func() -> void: closed.emit())
	p.body.add_child(UiKit.label("Short cases against bots. Find the clues, get out with them, then work out who did it.", 18, UiKit.MUTED))
	_message = UiKit.label("Loading…", 18, UiKit.MUTED)
	p.body.add_child(_message)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	p.body.add_child(_list)
	await reload()


func reload() -> void:
	var r: Dictionary = await api.case_file_templates()
	templates = r.data.get("templates", []) if r.ok and typeof(r.data) == TYPE_DICTIONARY else []
	UiKit.set_message(_message, "" if r.ok else UiKit.t("Offline: you can play the cases already on this phone."),
		UiKit.MUTED if r.ok else UiKit.WARN)
	_render()


func _render() -> void:
	for c in _list.get_children():
		c.queue_free()
	if not templates.is_empty():
		_list.add_child(UiKit.section("New case"))
	for t in templates:
		var card := UiKit.card()
		var col := VBoxContainer.new()
		card.add_child(col)
		col.add_child(UiKit.label(str(t.get("title", "")), 22, UiKit.TEXT))
		col.add_child(UiKit.label(str(t.get("story", "")), 16, UiKit.MUTED))
		var tid := str(t.get("id", ""))
		col.add_child(UiKit.button("Start (solo)", 19, func() -> void: await start(tid)))
		_list.add_child(card)
	var kept := store.entries()
	if not kept.is_empty():
		_list.add_child(UiKit.section("On this phone"))
	for e in kept:
		_list.add_child(_kept_card(e))


static func kept_line(e: Dictionary) -> String:
	var c: Dictionary = e.get("case", {})
	var title := str(c.get("sheet", {}).get("title", c.get("template_id", "")))
	var found := (e.get("pending", []) as Array).size() + (e.get("synced", []) as Array).size()
	var line := UiKit.t("%s · %d of %d clues found") % [title, found, (c.get("clues", []) as Array).size()]
	if not (e.get("pending", []) as Array).is_empty():
		line += UiKit.t(" · %d waiting to send") % (e.pending as Array).size()
	if str(e.get("status", "")) == "done":
		line += UiKit.t(" · closed")
	return line


func _kept_card(e: Dictionary) -> Control:
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	col.add_child(UiKit.label(kept_line(e), 19, UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	var c: Dictionary = e.case
	if str(e.get("status", "")) != "done":
		row.add_child(UiKit.button("Play", 18, func() -> void: play_requested.emit(c)))
	row.add_child(UiKit.button("Evidence board", 18, func() -> void: await open_board(str(c.case_id))))
	return card


func start(template_id: String) -> void:
	var r: Dictionary = await api.case_file_start(template_id)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	if not store.save_case(r.data):
		UiKit.set_message(_message, "The server sent a case this app can't read.", UiKit.BAD)
		return
	play_requested.emit(r.data)


## Sends clues found offline first, then opens the board (accusing needs the server: AC6).
func open_board(case_id: String) -> EvidenceBoardScreen:
	if not await store.sync(case_id, api):
		UiKit.set_message(_message, "You're offline. Your clues will be sent when you're back online.", UiKit.WARN)
		return null
	var eb := EvidenceBoardScreen.new()
	eb.api = api
	eb.case_id = case_id
	add_child(eb)
	eb.closed.connect(func() -> void:
		eb.queue_free()
		_render())
	return eb
