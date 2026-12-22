class_name TouchControls
extends Control
## On-screen controls for phones (CBT-010, first version).
## - Left side: a floating joystick appears where the thumb lands. Push it far forward to
##   lock sprint (the usual mobile-shooter habit).
## - Right side: drag anywhere to look around.
## - Buttons: Jump, Crouch, View (TPP/FPP), Menu.
## Supports several fingers at once. Positions come from a layout table (normalised 0..1),
## so the customisable layout of CBT-010 (drag/resize/opacity, 3 saved layouts) can build on it.
## Desktop: mouse acts as a single finger (project setting emulate_touch_from_mouse).

signal view_pressed
signal menu_pressed
## Any button that went down (id), e.g. "ads", "reload", "swap", "settings".
signal button_pressed(id: String)

const JOYSTICK_ZONE := 0.42          ## left part of the screen that starts the joystick
const JOYSTICK_RADIUS := 0.11        ## × screen height


## D-1325: where the faint resting joystick sits (the stick still starts wherever the thumb lands on the left).
static func joystick_rest(screen: Vector2) -> Vector2:
	return Vector2(screen.x * 0.14, screen.y * 0.72)
const SPRINT_LOCK_PULL := 1.35       ## pull past this × radius, mostly forward, to lock sprint
const BUTTON_RADIUS := 0.075         ## × screen height

## id → [normalised centre, size factor, label]
const DEFAULT_LAYOUT := {
	"fire": [Vector2(0.80, 0.55), 1.2, "FIRE"],
	"fire_left": [Vector2(0.10, 0.53), 0.9, "FIRE"],
	"ads": [Vector2(0.93, 0.38), 0.85, "ADS"],
	"jump": [Vector2(0.93, 0.64), 0.85, "JUMP"],
	"crouch": [Vector2(0.92, 0.86), 0.85, "CROUCH"],   # while sprinting: SLIDE
	"prone": [Vector2(0.82, 0.94), 0.6, "PRONE"],
	"reload": [Vector2(0.71, 0.86), 0.7, "RELOAD"],
	"swap": [Vector2(0.60, 0.90), 0.65, "SWAP"],
	"bandage": [Vector2(0.62, 0.12), 0.58, "BANDAGE"],   # meds: top row, clear of the joystick zone and clock
	"medkit": [Vector2(0.69, 0.12), 0.58, "MEDKIT"],
	"adrenaline": [Vector2(0.76, 0.12), 0.58, "ADREN"],
	"frag": [Vector2(0.62, 0.74), 0.58, "FRAG"],   # throwables: above SWAP/RELOAD, clear of the fire button
	"smoke": [Vector2(0.69, 0.74), 0.58, "SMOKE"],
	"flash": [Vector2(0.55, 0.74), 0.58, "FLASH"],
	"view": [Vector2(0.88, 0.10), 0.65, "VIEW"],
	"settings": [Vector2(0.13, 0.09), 0.6, "SET"],
	"interact": [Vector2(0.62, 0.62), 0.9, "REVIVE"],
	"ping": [Vector2(0.87, 0.26), 0.6, "PING"],
	"chat": [Vector2(0.78, 0.26), 0.6, "CHAT"],
	"menu": [Vector2(0.05, 0.09), 0.6, "MENU"],
	"bag": [Vector2(0.21, 0.09), 0.6, "BAG"],   # CBT-014: the inventory, one tap
}

## Buttons you can also drag to aim while holding them (fire while tracking a target).
const AIM_WHILE_HELD := ["fire", "fire_left"]

var layout := DEFAULT_LAYOUT.duplicate(true)
var opacity := {}             ## button id → 0.15..1 (CBT-010); missing = 1
var edit_mode := false        ## layout editor open: draw every button, contextual ones dimmed
var highlight := ""           ## layout editor: the selected button gets a coloured ring
var enabled := true           ## false while a menu/panel is open
## D-1331: MENU first asks "Leave?" (one stray tap used to end the match). Scenes with their own flow turn it off.
var confirm_menu := true
var leave_confirm: Control
var hidden_buttons := {"interact": true, "bandage": true, "medkit": true, "adrenaline": true, "frag": true, "smoke": true, "flash": true, "ping": true, "chat": true, "bag": true}   ## contextual buttons only appear when usable
var move := Vector2.ZERO      ## x right, y forward, length ≤ 1
var sprint_locked := false

var _joy_finger := -1
var _joy_origin := Vector2.ZERO
var _joy_pos := Vector2.ZERO
var _look_finger := -1
var _look_delta := Vector2.ZERO
var _button_fingers := {}     ## finger index → button id


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	apply_layout(HudLayouts.active())
	EventBus.settings_changed.connect(func(key: String, _v: Variant) -> void:
		if key.begins_with("hud/") and not edit_mode:
			apply_layout(HudLayouts.active()))


## Places buttons from a saved layout (only changed buttons are listed; the rest use the default).
## Labels stay as they are (they change during play: med counts, REVIVE/PICK UP…).
func apply_layout(overrides: Dictionary) -> void:
	opacity.clear()
	for id in DEFAULT_LAYOUT:
		var d: Array = DEFAULT_LAYOUT[id]
		var label: String = layout[id][2] if layout.has(id) else d[2]
		if overrides.has(id):
			var o: Array = overrides[id]
			layout[id] = [Vector2(o[0], o[1]), float(o[2]), label]
			opacity[id] = float(o[3])
		else:
			layout[id] = [d[0], d[1], label]
	queue_redraw()


func is_held(button_id: String) -> bool:
	return _button_fingers.values().has(button_id)


## Releases every finger (used when a panel opens over the controls).
func release_all() -> void:
	_button_fingers.clear()
	_joy_finger = -1
	_look_finger = -1
	move = Vector2.ZERO
	sprint_locked = false
	queue_redraw()


## Look movement since the last call, in pixels. LocalInput turns it into rotation.
func consume_look() -> Vector2:
	var d := _look_delta
	_look_delta = Vector2.ZERO
	return d


func _input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventScreenTouch:
		_on_touch(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_on_drag(event.index, event.position, event.relative)


func _on_touch(finger: int, pos: Vector2, pressed: bool) -> void:
	if pressed:
		var button := _button_at(pos)
		if not button.is_empty():
			_button_fingers[finger] = button
			button_pressed.emit(button)
			if button == "view":
				view_pressed.emit()
			elif button == "menu":
				if confirm_menu:
					open_leave_confirm()
				else:
					menu_pressed.emit()
		elif pos.x < _screen().x * JOYSTICK_ZONE and _joy_finger == -1:
			_joy_finger = finger
			_joy_origin = pos
			_joy_pos = pos
			_update_move()
		elif _look_finger == -1:
			_look_finger = finger
	else:
		_button_fingers.erase(finger)
		if finger == _joy_finger:
			_joy_finger = -1
			move = Vector2.ZERO
			sprint_locked = false
		if finger == _look_finger:
			_look_finger = -1
	queue_redraw()


func _on_drag(finger: int, pos: Vector2, relative: Vector2) -> void:
	if finger == _joy_finger:
		_joy_pos = pos
		_update_move()
		queue_redraw()
	elif finger == _look_finger or AIM_WHILE_HELD.has(_button_fingers.get(finger, "")):
		_look_delta += relative


func _update_move() -> void:
	var radius := _screen().y * JOYSTICK_RADIUS
	var offset := _joy_pos - _joy_origin
	var v := offset / radius
	sprint_locked = v.length() > SPRINT_LOCK_PULL and -v.y > 0.8 * v.length()
	if v.length() > 1.0:
		v = v.normalized()
	move = Vector2(v.x, -v.y)   # screen up = forward


## Changes a button's label (e.g. "REVIVE" ↔ "PICK UP", or a med count).
func set_button_label(id: String, text: String) -> void:
	if layout.has(id) and layout[id][2] != text:
		layout[id][2] = text
		queue_redraw()


## Shows or hides a contextual button (e.g. REVIVE next to a downed teammate).
func set_button_visible(id: String, shown: bool) -> void:
	var was_hidden := hidden_buttons.has(id)
	if shown:
		hidden_buttons.erase(id)
	else:
		hidden_buttons[id] = true
		for f in _button_fingers.keys():
			if _button_fingers[f] == id:
				_button_fingers.erase(f)
	if was_hidden == shown:
		queue_redraw()


func _button_at(pos: Vector2) -> String:
	return button_at(pos, false)


## The button under `pos` ("" if none). The layout editor also finds hidden contextual buttons.
## Smaller buttons win when they overlap a bigger one.
func button_at(pos: Vector2, include_hidden: bool) -> String:
	var best := ""
	var best_r := INF
	for id in layout:
		if hidden_buttons.has(id) and not include_hidden:
			continue
		var centre: Vector2 = _place(layout[id][0])
		var r := _button_radius(id)
		if pos.distance_to(centre) <= r and r < best_r:
			best = id
			best_r = r
	return best


func button_radius(id: String) -> float:
	return _button_radius(id)


func _button_radius(id: String) -> float:
	return _screen().y * BUTTON_RADIUS * float(layout[id][1])


func _screen() -> Vector2:
	return get_viewport_rect().size


## UX-005 AC3: buttons keep clear of notches and rounded corners.
func _place(n: Vector2) -> Vector2:
	return SafeArea.place(n, _screen(), SafeArea.current(_screen()))


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for id in layout:
		var a: float = opacity.get(id, 1.0)
		if hidden_buttons.has(id):
			if not edit_mode:
				continue
			a *= 0.5   # contextual: only shows up in play when usable
		var centre: Vector2 = _place(layout[id][0])
		var r := _button_radius(id)
		var held := is_held(id)
		draw_circle(centre, r, Color(1, 1, 1, (0.28 if held else 0.14) * a))
		draw_arc(centre, r, 0, TAU, 40, Color(1, 1, 1, 0.5 * a), 2.0)
		if edit_mode and id == highlight:
			draw_arc(centre, r + 4.0, 0, TAU, 48, Color(1.0, 0.24, 0.5, 0.95), 4.0)
		var lines: PackedStringArray = str(layout[id][2]).split("\n")
		# D-1313: a pictogram while the button does its usual job, with its name small underneath (and a med
		# count after it); a button relabelled for something else (HANDBRAKE, PICK UP, a fight move) shows the words.
		var usual := str(DEFAULT_LAYOUT[id][2]).split("\n")[0] if DEFAULT_LAYOUT.has(id) else ""
		if HudIcons.has(id) and lines[0] == usual:
			HudIcons.draw(self, id, centre + Vector2(0, -r * 0.13), r * 0.4, Color(1, 1, 1, 0.92 * a), maxf(1.5, r * 0.075))
			var cs := maxi(8, int(r * 0.21))
			draw_string(font, centre + Vector2(-r, r * 0.6), " ".join(lines), HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, cs,
				Color(1, 1, 1, 0.72 * a))
			continue
		var size := int(r * (0.42 if lines.size() == 1 else 0.3))
		var top := -0.5 * (lines.size() - 1) * size * 1.1
		for i in lines.size():
			draw_string(font, centre + Vector2(-r, top + i * size * 1.1 + size * 0.35), lines[i],
				HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, Color(1, 1, 1, 0.85 * a))
	if _joy_finger == -1 and enabled:   # D-1325: a faint resting stick shows where the thumb goes
		var rest := joystick_rest(_screen())
		var rr := _screen().y * JOYSTICK_RADIUS
		draw_circle(rest, rr, Color(0, 0, 0, 0.12))
		draw_arc(rest, rr, 0, TAU, 48, Color(1, 1, 1, 0.16), 1.5, true)
		draw_circle(rest, rr * 0.4, Color(1, 1, 1, 0.12))
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:   # four little direction marks
			var tip := rest + d * rr * 0.82
			var sd := Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([tip, tip - d * rr * 0.1 + sd * rr * 0.07, tip - d * rr * 0.1 - sd * rr * 0.07]),
				Color(1, 1, 1, 0.22))
	if _joy_finger != -1:
		var radius := _screen().y * JOYSTICK_RADIUS
		draw_circle(_joy_origin, radius, Color(1, 1, 1, 0.10))
		draw_arc(_joy_origin, radius, 0, TAU, 48, Color(1, 1, 1, 0.4), 2.0)
		var knob := _joy_origin + Vector2(move.x, -move.y) * radius
		draw_circle(knob, radius * 0.4, Color(1.0, 0.24, 0.5, 0.75) if sprint_locked else Color(1, 1, 1, 0.5))


## D-1331: the "Leave?" card over the match. Stay closes it; Leave sends `menu_pressed` as the button used to.
## The controls ignore touches while it is open.
func open_leave_confirm() -> void:
	if leave_confirm and is_instance_valid(leave_confirm):
		return
	var was := enabled
	enabled = false
	release_all()
	var root := Control.new()
	root.name = "LeaveConfirm"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	leave_confirm = root
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.012, 0.02, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var card := UiKit.card()
	card.custom_minimum_size = Vector2(520, 0)
	center.add_child(card)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	card.add_child(col)
	col.add_child(UiKit.label("Leave?", 30, Color.WHITE))
	col.add_child(UiKit.label("You'll go back to the menu.", 19, UiKit.MUTED))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	col.add_child(row)
	var close := func() -> void:
		root.queue_free()
		leave_confirm = null
		enabled = was
	var stay := UiKit.button("Stay", 22, close)
	stay.name = "Stay"
	stay.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(stay)
	var leave := UiKit.primary_button("Leave", 22, func() -> void:
		close.call()
		menu_pressed.emit())
	leave.name = "Leave"
	leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leave.custom_minimum_size = Vector2(0, 64)
	row.add_child(leave)
