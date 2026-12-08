class_name LedgerDecode
extends Control
## The decode screen (DR-009 AC6): the torn page at the top with its 3-symbol cipher line, the manifest below.
## Tap the manifest line that matches the next symbol. A wrong tap only shakes; after 15 s the right line glows;
## after 40 s Meera reads it out. Big touch targets, works at large font sizes, every line goes through tr().

signal solved(by_meera: bool)

var cipher: LedgerCipher
var reduced := false
var elapsed := 0.0
var hinted := false
var by_meera := false
var _slots: Array[Label] = []
var _rows: Array[Button] = []
var _reveal: Label
var _note: Label
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.025, 0.03, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var col := VBoxContainer.new()
	col.anchor_left = 0.18
	col.anchor_right = 0.82
	col.anchor_top = 0.06
	col.anchor_bottom = 0.96
	col.add_theme_constant_override("separation", 10)
	add_child(col)

	var page := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = Color(0.84, 0.78, 0.64)
	paper.set_corner_radius_all(4)
	paper.content_margin_left = 18
	paper.content_margin_right = 18
	paper.content_margin_top = 10
	paper.content_margin_bottom = 10
	page.add_theme_stylebox_override("panel", paper)
	col.add_child(page)
	var pv := VBoxContainer.new()
	page.add_child(pv)
	var head := Label.new()
	head.text = tr("Torn ledger page — the last line is in code")
	head.add_theme_color_override("font_color", Color(0.22, 0.16, 0.1))
	head.add_theme_font_size_override("font_size", 20)
	pv.add_child(head)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 26)
	pv.add_child(line)
	for i in 3:
		var l := Label.new()
		l.name = "Slot%d" % i
		l.custom_minimum_size = Vector2(150, 56)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 34)
		l.add_theme_color_override("font_color", Color(0.45, 0.08, 0.06))
		line.add_child(l)
		_slots.append(l)

	var mh := Label.new()
	mh.text = tr("Shipping manifest, painted on the container door")
	mh.add_theme_font_size_override("font_size", 18)
	mh.add_theme_color_override("font_color", Color(0.85, 0.85, 0.8))
	col.add_child(mh)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(grid)
	for i in cipher.manifest.size():
		var b := Button.new()
		b.name = "Row%d" % i
		b.text = "%s   %s" % [cipher.manifest[i].symbol, cipher.manifest[i].text]
		b.custom_minimum_size = Vector2(0, 64)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(tap.bind(i))
		grid.add_child(b)
		_rows.append(b)

	_reveal = Label.new()
	_reveal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reveal.add_theme_font_size_override("font_size", 28)
	_reveal.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	col.add_child(_reveal)
	_note = Label.new()
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.add_theme_font_size_override("font_size", 18)
	col.add_child(_note)
	_refresh()


func tap(i: int) -> void:
	if _done:
		return
	if cipher.pick(i):
		_rows[i].disabled = true
	elif not reduced and i < _rows.size():
		var b := _rows[i]
		var tw := create_tween()
		tw.tween_property(b, "position:x", b.position.x + 8.0, 0.05)
		tw.tween_property(b, "position:x", b.position.x, 0.08)
	_refresh()
	if cipher.solved():
		_finish()


func tick(dt: float) -> void:
	if _done:
		return
	elapsed += dt
	if not hinted and elapsed >= LedgerCipher.HINT_AT:
		hinted = true
		_note.text = tr("Match the first symbol on the page to the same symbol on the manifest.")
	if elapsed >= LedgerCipher.MEERA_AT:
		by_meera = true
		cipher.solve_all()
		_note.text = tr("Meera: \"Give it here. Took you long enough.\"")
		_refresh()
		_finish()
		return
	if hinted:
		var k := cipher.answer_index(cipher.filled)   # -1 once solved: nothing glows
		for i in _rows.size():
			var glow := i == k and (reduced or fmod(elapsed, 0.8) < 0.5)
			_rows[i].modulate = Color(0.6, 1.0, 1.2) if glow else Color.WHITE


func _process(dt: float) -> void:
	tick(dt)


func _refresh() -> void:
	for i in 3:
		_slots[i].text = cipher.line[i] if i >= cipher.filled else "✓"
	_reveal.text = cipher.reveal()


func _finish() -> void:
	_done = true
	for b in _rows:
		b.modulate = Color.WHITE
	get_tree().create_timer(0.1 if reduced else 2.2).timeout.connect(func() -> void: solved.emit(by_meera))
