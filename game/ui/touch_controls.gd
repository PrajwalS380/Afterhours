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
	"view": [Vector2(0.88, 0.10), 0.65, "VIEW"],
	"settings": [Vector2(0.13, 0.09), 0.6, "SET"],
	"interact": [Vector2(0.62, 0.62), 0.9, "REVIVE"],
	"ping": [Vector2(0.87, 0.26), 0.6, "PING"],
	"chat": [Vector2(0.78, 0.26), 0.6, "CHAT"],
	"menu": [Vector2(0.05, 0.09), 0.6, "MENU"],
}

## Buttons you can also drag to aim while holding them (fire while tracking a target).
const AIM_WHILE_HELD := ["fire", "fire_left"]

var layout := DEFAULT_LAYOUT.duplicate(true)
var enabled := true           ## false while a menu/panel is open
var hidden_buttons := {"interact": true, "bandage": true, "medkit": true, "adrenaline": true, "ping": true, "chat": true}   ## contextual buttons only appear when usable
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
	for id in layout:
		if hidden_buttons.has(id):
			continue
		var centre: Vector2 = layout[id][0] * _screen()
		if pos.distance_to(centre) <= _button_radius(id):
			return id
	return ""


func _button_radius(id: String) -> float:
	return _screen().y * BUTTON_RADIUS * float(layout[id][1])


func _screen() -> Vector2:
	return get_viewport_rect().size


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for id in layout:
		if hidden_buttons.has(id):
			continue
		var centre: Vector2 = layout[id][0] * _screen()
		var r := _button_radius(id)
		var held := is_held(id)
		draw_circle(centre, r, Color(1, 1, 1, 0.28 if held else 0.14))
		draw_arc(centre, r, 0, TAU, 40, Color(1, 1, 1, 0.5), 2.0)
		var lines: PackedStringArray = str(layout[id][2]).split("\n")
		var size := int(r * (0.42 if lines.size() == 1 else 0.3))
		var top := -0.5 * (lines.size() - 1) * size * 1.1
		for i in lines.size():
			draw_string(font, centre + Vector2(-r, top + i * size * 1.1 + size * 0.35), lines[i],
				HORIZONTAL_ALIGNMENT_CENTER, r * 2.0, size, Color(1, 1, 1, 0.85))
	if _joy_finger != -1:
		var radius := _screen().y * JOYSTICK_RADIUS
		draw_circle(_joy_origin, radius, Color(1, 1, 1, 0.10))
		draw_arc(_joy_origin, radius, 0, TAU, 48, Color(1, 1, 1, 0.4), 2.0)
		var knob := _joy_origin + Vector2(move.x, -move.y) * radius
		draw_circle(knob, radius * 0.4, Color(1.0, 0.24, 0.5, 0.75) if sprint_locked else Color(1, 1, 1, 0.5))
