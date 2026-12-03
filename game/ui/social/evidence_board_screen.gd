class_name EvidenceBoardScreen
extends Control
## Evidence board (SYS-M5, phone side; Agent B's board.ts is the server). One board per case per group.
##   • Cards: only clues the group SECURED, with text from Nakama, who secured them and in which match (AC2).
##   • Drag a card to move it (last write wins). Drag empty space to pan; − / + to zoom (one thumb, AC5).
##   • "Link": tap two cards, pick a label (Same person / Same place / Time / Contradicts) → a line between them.
##   • "Note": a short note (≤ 140 characters, the server's text safety checks it), seen by the group only.
##   • Suspect sheet: strike out candidates (just notes), pick one per slot, then "Propose accusation". A duo must
##     both agree; bigger groups need a majority of members online, within 2 minutes (AC4). Then SYS-M6 checks it.
##   • Live: while open, the board is re-read every POLL_S seconds and redrawn when its revision changed.
##   • A solved or closed case is read-only and shows the answer and the clues the group missed.
## Emits `closed`.

signal closed

const POLL_S := 2.0                    ## SYS-M5 flow 7: changes show for others within ~2 s
const CARD_SIZE := Vector2(260, 150)   ## board units; ≥ 48 dp on a phone at the default zoom (AC5)
const NOTE_SIZE := Vector2(180, 80)
const BOARD_MAX := 4000.0              ## the server clamps x, y to 0 … 4000
const MIN_ZOOM := 0.35
const MAX_ZOOM := 1.6
const NOTE_LEN := 140
## Line labels and colour-blind-safe colours (UX-004: blue / orange / yellow / magenta, told apart by text too).
const LINE_LABELS := {"same_person": "Same person", "same_place": "Same place", "time": "Time", "contradicts": "Contradicts"}
const LINE_COLORS := {"same_person": Color("3d9bff"), "same_place": Color("ff9f1c"), "time": Color("ffe14d"),
	"contradicts": Color("ff3dd2")}
const KIND_NAMES := {"document": "Papers", "phone": "Phone", "key": "Key", "footage": "Camera card", "witness": "Note"}

var api = SocialApi.new()
var case_id := ""
var board: Dictionary = {}
var zoom := 0.8
var pan := Vector2(20, 20)
var picks := {}                        ## slot id → candidate id chosen for the accusation
var _link_from := ""                   ## Link mode: the first card tapped ("" = not linking)
var _linking := false
var _canvas: Control
var _layer: Control                    ## holds cards and notes; moved and scaled for pan and zoom
var _side: VBoxContainer
var _status: Label
var _message: Label
var _note_edit: LineEdit
var _poll := 0.0
var _drag_card := ""
var _drag_from := Vector2.ZERO
var _panning := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.04, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 6)
	add_child(root)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	root.add_child(top)
	top.add_child(UiKit.button("Back", 20, func() -> void: closed.emit()))
	_status = UiKit.label("Loading…", 18, UiKit.CYAN)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_status)
	top.add_child(UiKit.button("−", 22, func() -> void: set_zoom(zoom / 1.25)))
	top.add_child(UiKit.button("+", 22, func() -> void: set_zoom(zoom * 1.25)))
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(split)
	_canvas = Control.new()
	_canvas.clip_contents = true
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_stretch_ratio = 2.2
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.gui_input.connect(_on_canvas_input)
	_canvas.draw.connect(_draw_lines)
	split.add_child(_canvas)
	_layer = Control.new()
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.add_child(_layer)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 6)
	scroll.add_child(_side)
	_message = UiKit.label("", 17, UiKit.MUTED)
	root.add_child(_message)
	await reload()


func _process(delta: float) -> void:
	if board.is_empty() or _drag_card != "" or not is_visible_in_tree():
		return
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL_S
		var r: Dictionary = await api.board_get(case_id)
		if r.ok and typeof(r.data) == TYPE_DICTIONARY and int(r.data.get("rev", -1)) != int(board.get("rev", -1)):
			_apply(r.data)


func reload() -> void:
	var r: Dictionary = await api.board_get(case_id)
	if not r.ok:
		UiKit.set_message(_status, r.error, UiKit.BAD)
		return
	_apply(r.data)


func _apply(data: Variant) -> void:
	if typeof(data) != TYPE_DICTIONARY:
		return
	board = data
	_render()


func read_only() -> bool:
	return str(board.get("status", "open")) != "open"


# ---------------------------------------------------------------- text helpers (tested)

## "2 attempts left · waiting for your next Clue Hunt match" / "Solved" / "Closed".
static func status_line(b: Dictionary) -> String:
	match str(b.get("status", "open")):
		"solved": return UiKit.t("Solved")
		"closed": return UiKit.t("Closed: no attempts left")
	var parts := [UiKit.t("%d of %d clues") % [(b.get("cards", []) as Array).size(), int(b.get("of", 0))] if int(b.get("of", 0)) > 0
		else UiKit.t("%d clues") % (b.get("cards", []) as Array).size()]
	parts.append(UiKit.t("%d attempts left") % int(b.get("attempts_left", 0)))
	if b.get("wait_for_match", false):
		parts.append(UiKit.t("next try after your next Clue Hunt match"))
	elif int(b.get("cooldown_until", 0)) > Time.get_unix_time_from_system() * 1000.0:
		parts.append(UiKit.t("next try in a moment"))
	return " · ".join(parts)


## "Phone · secured by nova (match lc-11…)" or "Phone · from a Case File".
static func card_footer(c: Dictionary) -> String:
	var kind := UiKit.t(str(KIND_NAMES.get(str(c.get("kind", "")), "Clue")))
	var by = c.get("secured_by")
	if by is Dictionary and str(by.get("username", "")) != "":
		return UiKit.t("%s · secured by %s") % [kind, str(by.username)]
	return kind


## The answer this player has picked, or {} until every slot has a pick.
static func answer_from(sheet: Dictionary, chosen: Dictionary) -> Dictionary:
	var out := {}
	for slot in sheet.get("slots", []):
		var id := str(slot.get("id", ""))
		if not chosen.has(id):
			return {}
		out[id] = chosen[id]
	return out


# ---------------------------------------------------------------- board ops (each one call to board_update)

func _update(ops: Array) -> bool:
	var r: Dictionary = await api.board_update(case_id, ops)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return false
	_apply(r.data)
	return true


func move_card(clue_id: String, at: Vector2) -> void:
	await _update([{"op": "move", "clue_id": clue_id, "x": roundi(clampf(at.x, 0, BOARD_MAX)), "y": roundi(clampf(at.y, 0, BOARD_MAX))}])


func add_line(a: String, b: String, label: String) -> void:
	if a == b or not LINE_LABELS.has(label):
		return
	await _update([{"op": "line_add", "a": a, "b": b, "label": label}])


func remove_line(id: String) -> void:
	await _update([{"op": "line_remove", "id": id}])


func add_note(text: String) -> void:
	text = text.strip_edges().left(NOTE_LEN)
	if text == "":
		return
	var at := (-pan + _canvas.size * 0.5) / zoom if _canvas else Vector2(200, 200)
	if await _update([{"op": "note_add", "text": text, "x": roundi(clampf(at.x, 0, BOARD_MAX)), "y": roundi(clampf(at.y, 0, BOARD_MAX))}]):
		if _note_edit:
			_note_edit.text = ""


func remove_note(id: String) -> void:
	await _update([{"op": "note_remove", "id": id}])


func strike(slot: String, candidate: String, on: bool) -> void:
	await _update([{"op": "strike", "slot": slot, "candidate": candidate, "on": on}])


func propose() -> void:
	var answer := answer_from(board.get("sheet", {}), picks)
	if answer.is_empty():
		UiKit.set_message(_message, "Pick one answer in every row first.", UiKit.WARN)
		return
	var r: Dictionary = await api.board_propose(case_id, answer)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	var result = r.data.get("result") if typeof(r.data) == TYPE_DICTIONARY else null
	_apply(r.data)
	if result is Dictionary:   # solo (or everyone already agreed): the proposal was the accusation
		_show_result(result)
	else:
		UiKit.set_message(_message, "Proposed. Your group has 2 minutes to agree.", UiKit.OK)


func vote(yes: bool) -> void:
	var p: Dictionary = board.get("proposal", {}) if board.get("proposal") is Dictionary else {}
	var r: Dictionary = await api.board_vote(case_id, str(p.get("id", "")), yes)
	if not r.ok:
		UiKit.set_message(_message, r.error, UiKit.BAD)
		return
	var result = r.data.get("result") if typeof(r.data) == TYPE_DICTIONARY else null
	_apply(r.data)
	if result is Dictionary:
		_show_result(result)


## What an accusation came back with (SYS-M6): solved, closed (out of tries: the board now shows the answer), or how
## many are right — never which.
func _show_result(result: Dictionary) -> void:
	var of := int(result.get("of", 4))
	match str(result.get("status", "")):
		"solved":
			UiKit.set_message(_message, UiKit.t("Solved! You named all %d.") % of, UiKit.OK)
		"closed":
			UiKit.set_message(_message, "Out of tries. The answer is on the board now.", UiKit.WARN)
		_:
			var text := UiKit.t("%d of %d right. Not solved yet.") % [int(result.get("right", 0)), of]
			if result.get("wait_for_match", false):
				text += " " + UiKit.t("Play another Clue Hunt before the next try.")
			UiKit.set_message(_message, text, UiKit.WARN)


# ---------------------------------------------------------------- drawing

func set_zoom(z: float) -> void:
	var centre := (_canvas.size * 0.5 - pan) / zoom if _canvas else Vector2.ZERO
	zoom = clampf(z, MIN_ZOOM, MAX_ZOOM)
	if _canvas:
		pan = _canvas.size * 0.5 - centre * zoom
	_place_layer()


func _place_layer() -> void:
	if _layer:
		_layer.position = pan
		_layer.scale = Vector2(zoom, zoom)
	if _canvas:
		_canvas.queue_redraw()


func _render() -> void:
	if _status == null:
		return
	_status.text = status_line(board)
	for c in _layer.get_children():
		c.queue_free()
	for c in board.get("cards", []):
		_layer.add_child(_card(c))
	for n in board.get("notes", []):
		_layer.add_child(_note(n))
	_place_layer()
	_render_side()


func _card(c: Dictionary) -> Control:
	var id := str(c.get("clueId", ""))
	var panel := PanelContainer.new()
	panel.name = "card_" + id
	panel.position = Vector2(float(c.get("x", 0)), float(c.get("y", 0)))
	panel.custom_minimum_size = CARD_SIZE
	panel.size = CARD_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("f3ead2") if id != _link_from else Color("bfe3ff")
	style.set_corner_radius_all(6)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(col)
	var text := UiKit.label(str(c.get("text", "")), 20, Color("1b1b1b"))
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(text)
	var foot := UiKit.label(card_footer(c), 15, Color("5a5040"))
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	panel.gui_input.connect(_on_card_input.bind(id, panel))
	return panel


func _note(n: Dictionary) -> Control:
	var panel := PanelContainer.new()
	panel.position = Vector2(float(n.get("x", 0)), float(n.get("y", 0)))
	panel.custom_minimum_size = NOTE_SIZE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("fff59a")
	style.set_content_margin_all(6)
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(UiKit.label(str(n.get("text", "")), 18, Color("1b1b1b")))
	var by = n.get("by")
	var who := UiKit.t("former member") if n.get("former", false) else (str(by.get("username", "")) if by is Dictionary else "")
	col.add_child(UiKit.label(who, 11, Color("6a6030")))
	if n.get("mine", false) and not read_only():
		var nid := str(n.get("id", ""))
		col.add_child(UiKit.button("Remove", 13, func() -> void: await remove_note(nid)))
	return panel


func _card_centre(id: String) -> Vector2:
	for c in board.get("cards", []):
		if str(c.get("clueId", "")) == id:
			return pan + (Vector2(float(c.get("x", 0)), float(c.get("y", 0))) + CARD_SIZE * 0.5) * zoom
	return Vector2.INF


func _draw_lines() -> void:
	var font := ThemeDB.fallback_font
	for l in board.get("lines", []):
		var a := _card_centre(str(l.get("a", "")))
		var b := _card_centre(str(l.get("b", "")))
		if a == Vector2.INF or b == Vector2.INF:
			continue
		var c: Color = LINE_COLORS.get(str(l.get("label", "")), Color.WHITE)
		_canvas.draw_line(a, b, c, 3.0, true)
		var label := UiKit.t(str(LINE_LABELS.get(str(l.get("label", "")), "")))
		if str(l.get("text", "")) != "":
			label += ": " + str(l.text)
		_canvas.draw_string(font, (a + b) * 0.5 + Vector2(-40, 22), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, c)   # under the line


# ---------------------------------------------------------------- input: drag cards, pan, link

func _on_card_input(ev: InputEvent, id: String, panel: Control) -> void:
	if read_only():
		return
	if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			if _linking:
				_tap_link(id)
				return
			_drag_card = id
			_drag_from = panel.position
		elif _drag_card == id:
			_drag_card = ""
			if panel.position.distance_to(_drag_from) > 4.0:
				await move_card(id, panel.position)
		panel.accept_event()
	elif ev is InputEventMouseMotion and _drag_card == id:
		panel.position += (ev as InputEventMouseMotion).relative / zoom
		_canvas.queue_redraw()
		panel.accept_event()


func _on_canvas_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		var mb := ev as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_panning = mb.pressed
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			set_zoom(zoom * 1.1)
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			set_zoom(zoom / 1.1)
	elif ev is InputEventMouseMotion and _panning:
		pan += (ev as InputEventMouseMotion).relative
		_place_layer()
	elif ev is InputEventMagnifyGesture:
		set_zoom(zoom * (ev as InputEventMagnifyGesture).factor)   # pinch to zoom (AC5)


func _tap_link(id: String) -> void:
	if _link_from == "":
		_link_from = id
		UiKit.set_message(_message, "Now tap the second card.", UiKit.CYAN)
		_render()
		return
	var a := _link_from
	_link_from = ""
	_linking = false
	if a == id:
		_render()
		return
	_ask_label(a, id)


func _ask_label(a: String, b: String) -> void:
	for c in _side.get_children():
		c.queue_free()
	_side.add_child(UiKit.section("What links these two?"))
	for key in LINE_LABELS:
		var k: String = key
		var btn := UiKit.button(LINE_LABELS[k], 19, func() -> void:
			await add_line(a, b, k)
			_render_side())
		btn.add_theme_color_override("font_color", LINE_COLORS[k])
		_side.add_child(btn)
	_side.add_child(UiKit.button("Cancel", 17, _render_side))


# ---------------------------------------------------------------- side panel: tools, suspect sheet, accusation

func _render_side() -> void:
	for c in _side.get_children():
		c.queue_free()
	var sheet: Dictionary = board.get("sheet", {}) if board.get("sheet") is Dictionary else {}
	if str(sheet.get("title", "")) != "":
		_side.add_child(UiKit.label(str(sheet.title), 21, UiKit.TEXT))
	if str(sheet.get("story", "")) != "":
		_side.add_child(UiKit.label(str(sheet.story), 15, UiKit.MUTED))
	if read_only():
		_render_closed()
		return
	if (board.get("cards", []) as Array).is_empty():
		_side.add_child(UiKit.label("No evidence yet. Get out of a Clue Hunt with clues and they appear here.", 16, UiKit.MUTED))
	var tools := HFlowContainer.new()
	tools.add_theme_constant_override("h_separation", 6)
	_side.add_child(tools)
	tools.add_child(UiKit.button("Link two cards", 17, func() -> void:
		_linking = true
		_link_from = ""
		UiKit.set_message(_message, "Tap the first card.", UiKit.CYAN)))
	_note_edit = LineEdit.new()
	_note_edit.max_length = NOTE_LEN
	_note_edit.placeholder_text = UiKit.t("Write a note (group only)")
	_note_edit.custom_minimum_size = Vector2(0, 48)
	_side.add_child(_note_edit)
	_side.add_child(UiKit.button("Pin note", 17, func() -> void: await add_note(_note_edit.text)))
	for l in board.get("lines", []):
		var lid := str(l.get("id", ""))
		_side.add_child(UiKit.button(UiKit.t("Remove line: %s") % UiKit.t(str(LINE_LABELS.get(str(l.get("label", "")), ""))), 14,
			func() -> void: await remove_line(lid)))
	_render_proposal()
	_side.add_child(UiKit.section("Suspect sheet"))
	var strikes: Dictionary = board.get("strikes", {}) if board.get("strikes") is Dictionary else {}
	for slot in sheet.get("slots", []):
		var sid := str(slot.get("id", ""))
		_side.add_child(UiKit.label(str(slot.get("label", sid)), 18, UiKit.CYAN))
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 6)
		_side.add_child(row)
		var struck: Array = strikes.get(sid, [])
		for cand in slot.get("candidates", []):
			var cid := str(cand.get("id", ""))
			var out := struck.has(cid)
			var b := UiKit.button(("✕ " if out else "") + str(cand.get("name", cid)), 16, func() -> void:
				picks[sid] = cid
				_render_side())
			b.toggle_mode = true
			b.button_pressed = picks.get(sid, "") == cid
			if out:
				b.modulate = Color(1, 1, 1, 0.45)
			row.add_child(b)
			row.add_child(UiKit.button("strike" if not out else "unstrike", 12, func() -> void: await strike(sid, cid, not out)))
	_side.add_child(UiKit.button("Propose accusation", 20, propose))


func _render_proposal() -> void:
	var p = board.get("proposal")
	if not p is Dictionary:
		return
	var card := UiKit.card()
	var col := VBoxContainer.new()
	card.add_child(col)
	var by = p.get("by")
	col.add_child(UiKit.label(UiKit.t("%s wants to accuse:") % (str(by.get("username", "")) if by is Dictionary else UiKit.t("Someone")), 18, UiKit.WARN))
	var ans: Dictionary = p.get("answer", {}) if p.get("answer") is Dictionary else {}
	for slot in board.get("sheet", {}).get("slots", []):
		var sid := str(slot.get("id", ""))
		var name := str(ans.get(sid, ""))
		for cand in slot.get("candidates", []):
			if str(cand.get("id", "")) == name:
				name = str(cand.get("name", name))
		col.add_child(UiKit.label("%s: %s" % [str(slot.get("label", sid)), name], 16, UiKit.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(UiKit.button("Agree", 18, func() -> void: await vote(true)))
	row.add_child(UiKit.button("Not yet", 18, func() -> void: await vote(false)))
	_side.add_child(card)


func _render_closed() -> void:
	_side.add_child(UiKit.label(status_line(board), 19, UiKit.OK if str(board.get("status", "")) == "solved" else UiKit.WARN))
	var ans = board.get("answer")
	if ans is Dictionary:
		for slot in board.get("sheet", {}).get("slots", []):
			var sid := str(slot.get("id", ""))
			var name := str(ans.get(sid, ""))
			for cand in slot.get("candidates", []):
				if str(cand.get("id", "")) == name:
					name = str(cand.get("name", name))
			_side.add_child(UiKit.label("%s: %s" % [str(slot.get("label", sid)), name], 17, UiKit.TEXT))
	var missed: Array = board.get("missed", []) if board.get("missed") is Array else []
	if not missed.is_empty():
		_side.add_child(UiKit.section("Clues you never found"))
		for m in missed:
			_side.add_child(UiKit.label(str(m.get("text", "")) if m is Dictionary else str(m), 15, UiKit.MUTED))
