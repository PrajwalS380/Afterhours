class_name HudEditor
extends Control
## Button layout editor (CBT-010). Opens from Settings → "Customize buttons".
##  • Drag any button to move it (contextual ones such as REVIVE or BANDAGE are shown dimmed).
##  • Tap a button, then use the Size and Opacity sliders.
##  • Three layouts: switch between them with the Layout 1/2/3 tabs; Save makes the shown one active.
##  • Reset puts the shown layout back to the default.
## Works on the live TouchControls (so what you see is exactly what you play with) and only writes to the
## phone's settings on Save.

signal closed

var touch: TouchControls
var slot := 0
var selected := ""
var _layouts: Array[Dictionary] = []   ## working copy of every slot
var _drag_finger := -1
var _drag_offset := Vector2.ZERO
var _top_bar: PanelContainer
var _sel_bar: PanelContainer
var _sel_label: Label
var _size_slider: HSlider
var _opacity_slider: HSlider
var _slot_buttons: Array[Button] = []
var _syncing := false
var _was_enabled := true


func setup(t: TouchControls) -> void:
	touch = t


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in HudLayouts.SLOTS:
		_layouts.append(HudLayouts.load_slot(i))
	slot = HudLayouts.active_slot()
	_was_enabled = touch.enabled
	touch.enabled = false
	touch.release_all()
	touch.edit_mode = true
	_build_bars()
	_show_slot(slot)


func _build_bars() -> void:
	_top_bar = _bar()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_top_bar.add_child(row)
	var group := ButtonGroup.new()
	for i in HudLayouts.SLOTS:
		var b := _button("Layout %d" % (i + 1), func() -> void: _show_slot(i))
		b.toggle_mode = true
		b.button_group = group
		row.add_child(b)
		_slot_buttons.append(b)
	row.add_child(_button("Reset", reset_slot))
	row.add_child(_button("Save", save))
	row.add_child(_button("Cancel", cancel))
	add_child(_top_bar)
	_top_bar.position = Vector2(0, 0)

	_sel_bar = _bar()
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	_sel_bar.add_child(box)
	_sel_label = Label.new()
	_sel_label.add_theme_font_size_override("font_size", 20)
	_sel_label.custom_minimum_size = Vector2(120, 0)
	box.add_child(_sel_label)
	box.add_child(_small_label("Size"))
	_size_slider = _slider(HudLayouts.MIN_SIZE, HudLayouts.MAX_SIZE, func(v: float) -> void: _set_selected(2, v))
	box.add_child(_size_slider)
	box.add_child(_small_label("Opacity"))
	_opacity_slider = _slider(HudLayouts.MIN_OPACITY, 1.0, func(v: float) -> void: _set_selected(3, v))
	box.add_child(_opacity_slider)
	add_child(_sel_bar)


func _process(_dt: float) -> void:
	# Keep the bars centred: top bar at ~22 % height, the selection bar under it (both clear of the
	# default button positions, and they can be moved out of the way by dragging buttons elsewhere).
	var screen := get_viewport_rect().size
	_top_bar.position = Vector2((screen.x - _top_bar.size.x) * 0.5, screen.y * 0.2)
	_sel_bar.position = Vector2((screen.x - _sel_bar.size.x) * 0.5, screen.y * 0.2 + _top_bar.size.y + 10)


# ---------------------------------------------------------------- editing (also called by tests)

func _show_slot(i: int) -> void:
	slot = i
	for k in _slot_buttons.size():
		_slot_buttons[k].set_pressed_no_signal(k == i)
	touch.apply_layout(_layouts[slot])
	select("")


func select(id: String) -> void:
	selected = id
	touch.highlight = id
	touch.queue_redraw()
	for c in _sel_bar.get_child(0).get_children():
		c.visible = id != "" or c == _sel_label
	if id == "":
		_sel_label.text = UiKit.t("Drag a button to move it · tap one to change its size and opacity")
		return
	var e := _entry(id)
	_syncing = true
	_sel_label.text = str(TouchControls.DEFAULT_LAYOUT[id][2])
	_size_slider.value = e[2]
	_opacity_slider.value = e[3]
	_syncing = false


## Moves the selected button so its centre is at `pos` (pixels), kept fully on screen.
func move_selected_to(pos: Vector2) -> void:
	if selected == "":
		return
	var screen := get_viewport_rect().size
	var safe := SafeArea.current(screen)          # UX-005: kept clear of notches too
	var r := touch.button_radius(selected)
	var p := Vector2(clampf(pos.x, safe.left + r, screen.x - safe.right - r), clampf(pos.y, safe.top + r, screen.y - safe.bottom - r))
	var n := SafeArea.unplace(p, screen, safe)
	var e := _entry(selected)
	e[0] = n.x
	e[1] = n.y
	_store(selected, e)


func reset_slot() -> void:
	_layouts[slot] = {}
	touch.apply_layout(_layouts[slot])
	select("")


func save() -> void:
	HudLayouts.save_slot(slot, _layouts[slot])
	for i in HudLayouts.SLOTS:
		if i != slot:
			Settings.set_value("hud", "layout_%d" % i, HudLayouts.sanitize(_layouts[i]))
	_close()


func cancel() -> void:
	_close()


func _close() -> void:
	touch.edit_mode = false
	touch.highlight = ""
	touch.apply_layout(HudLayouts.active())
	touch.enabled = _was_enabled
	closed.emit()


## [x, y, size, opacity] for a button in the shown layout (default values if it wasn't changed).
func _entry(id: String) -> Array:
	if _layouts[slot].has(id):
		return (_layouts[slot][id] as Array).duplicate()
	var d: Array = TouchControls.DEFAULT_LAYOUT[id]
	return [d[0].x, d[0].y, float(d[1]), 1.0]


func _store(id: String, e: Array) -> void:
	_layouts[slot][id] = e
	touch.apply_layout(_layouts[slot])


func _set_selected(index: int, v: float) -> void:
	if _syncing or selected == "":
		return
	var e := _entry(selected)
	e[index] = v
	_store(selected, e)


# ---------------------------------------------------------------- touch input

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			if _over_bars(t.position) or _drag_finger != -1:
				return
			var id := touch.button_at(t.position, true)
			select(id)
			if id != "":
				_drag_finger = t.index
				_drag_offset = touch._place(touch.layout[id][0]) - t.position
				get_viewport().set_input_as_handled()
		elif t.index == _drag_finger:
			_drag_finger = -1
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _drag_finger:
			move_selected_to(d.position + _drag_offset)
			get_viewport().set_input_as_handled()


func _over_bars(pos: Vector2) -> bool:
	return _top_bar.get_global_rect().has_point(pos) or _sel_bar.get_global_rect().has_point(pos)


# ---------------------------------------------------------------- widgets

func _bar() -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.09, 0.9)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(12)
	p.add_theme_stylebox_override("panel", style)
	return p


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 60)
	b.add_theme_font_size_override("font_size", 20)
	b.pressed.connect(on_press)
	return b


func _small_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 18)
	return l


func _slider(lo: float, hi: float, on_change: Callable) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.custom_minimum_size = Vector2(170, 56)
	s.value_changed.connect(on_change)
	return s
