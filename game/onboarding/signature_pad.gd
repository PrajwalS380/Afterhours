class_name SignaturePad
extends Control
## The signature line on the table (DR-004 step 2, AC6): draw a short stroke with a finger. Long enough counts as
## signed. A "Sign" button next to it does the same for people who can't draw (accessibility).

signal signed

const MIN_LENGTH := 120.0              ## px of ink
var ink := 0.0
var done := false
var _line: Line2D
var _last := Vector2.INF


func _ready() -> void:
	custom_minimum_size = Vector2(420, 110)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var paper := ColorRect.new()
	paper.color = Color("e9e2d0")
	paper.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(paper)
	var rule := ColorRect.new()
	rule.color = Color("6b6457")
	rule.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	rule.offset_top = -26
	rule.offset_bottom = -24
	rule.offset_left = 16
	rule.offset_right = -16
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rule)
	var x := UiKit.label("✕", 20, Color("6b6457"))
	x.position = Vector2(10, 50)
	add_child(x)
	_line = Line2D.new()
	_line.width = 3.0
	_line.default_color = Color("1b2a52")
	_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_line.begin_cap_mode = Line2D.LINE_CAP_ROUND
	add_child(_line)


func _gui_input(e: InputEvent) -> void:
	var p := Vector2.INF
	if e is InputEventScreenDrag:
		p = (e as InputEventScreenDrag).position
	elif e is InputEventMouseMotion and (e as InputEventMouseMotion).button_mask != 0:
		p = (e as InputEventMouseMotion).position
	elif (e is InputEventScreenTouch and not (e as InputEventScreenTouch).pressed) or (e is InputEventMouseButton and not (e as InputEventMouseButton).pressed):
		_last = Vector2.INF
		return
	if p != Vector2.INF:
		draw_to(p)


## Adds ink from the last point to `p` (tests drive this directly).
func draw_to(p: Vector2) -> void:
	if done:
		return
	if _last != Vector2.INF:
		ink += _last.distance_to(p)
	_last = p
	_line.add_point(p)
	if ink >= MIN_LENGTH:
		sign_now()


## Wipes the line so the player can sign again.
func clear() -> void:
	done = false
	ink = 0.0
	_last = Vector2.INF
	if _line:
		_line.clear_points()


func sign_now() -> void:
	if done:
		return
	done = true
	signed.emit()
