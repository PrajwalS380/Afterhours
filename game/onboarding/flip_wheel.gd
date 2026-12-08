class_name FlipWheel
extends VBoxContainer
## One column of the age door's date wheel (DR-004 step 1), styled like an old flip-number station board:
## amber digits on black split tiles. Up/down buttons, or swipe up and down on the tile.

signal changed(value: int)

var min_value := 1
var max_value := 31
var value := 1
var names: Array = []                  ## optional text per value (month names)
var title := ""
var touched := false                   ## shows "––" until the player turns it (no date is pre-chosen for them)
var start := 1                         ## the first value shown when it is first turned
var _tile: Label
var _drag := 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 4)
	alignment = BoxContainer.ALIGNMENT_CENTER
	var cap := UiKit.label(title, 16, UiKit.MUTED)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(cap)
	add_child(_arrow("▲", 1))
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("0d0c0a")
	sb.border_color = Color("2a2722")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", sb)
	panel.custom_minimum_size = Vector2(120, 86)
	panel.gui_input.connect(_on_tile_input)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(panel)
	_tile = Label.new()
	_tile.add_theme_font_size_override("font_size", 40)
	_tile.add_theme_color_override("font_color", Color("ffb347"))
	_tile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tile.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(_tile)
	var split := ColorRect.new()                 # the split line across a flap
	split.color = Color(0, 0, 0, 0.8)
	split.custom_minimum_size = Vector2(0, 2)
	split.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(split)
	add_child(_arrow("▼", -1))
	_show()


func _arrow(text: String, step: int) -> Button:
	var b := UiKit.button(text, 22, func() -> void: nudge(step))
	b.custom_minimum_size = Vector2(120, 56)
	b.tooltip_text = UiKit.t("Up") if step > 0 else UiKit.t("Down")
	return b


func nudge(step: int) -> void:
	if not touched:
		touched = true
		set_value(start)
		return
	set_value(wrapi(value + step - min_value, 0, max_value - min_value + 1) + min_value)


func set_value(v: int) -> void:
	touched = true
	value = clampi(v, min_value, max_value)
	_show()
	changed.emit(value)


func set_range(lo: int, hi: int) -> void:
	min_value = lo
	max_value = hi
	if value > hi or value < lo:
		value = clampi(value, lo, hi)
	_show()


func _show() -> void:
	if _tile:
		if not touched:
			_tile.text = "––"
		else:
			_tile.text = str(names[value - min_value]) if names.size() > value - min_value else str(value)


func _on_tile_input(e: InputEvent) -> void:
	var dy := 0.0
	if e is InputEventScreenDrag:
		dy = (e as InputEventScreenDrag).relative.y
	elif e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask != 0:
		dy = (e as InputEventMouseMotion).relative.y
	_drag += dy
	while absf(_drag) >= 28.0:
		nudge(-1 if _drag > 0.0 else 1)
		_drag -= signf(_drag) * 28.0
