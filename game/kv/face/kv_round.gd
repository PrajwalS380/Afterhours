class_name KvRound
extends Control
## A few answers around the thumb, and a ring that empties. For moments when there's no time to read (hold-up, both
## sides). A finger that was already down when it opened chooses nothing: nobody gives their bag away by accident.

signal chosen(id: String)
signal ran_out

const R := 0.075                          ## × screen height, one answer
const AWAY := 0.225
const AT := Vector2(0.80, 0.60)
const INK := KvScreen.INK
const GLOW := KvScreen.GLOW

var mirrored := false
var choices: Array = []                   ## ids; the sign and the word come from KvSigns
var _left := 0.0
var _long := 1.0
var _show := 0.0
var _finger := -1
var _on := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func open(what: Array, seconds: float) -> void:
	choices = what.duplicate()
	_left = seconds
	_long = maxf(seconds, 0.01)
	_show = 0.0
	_finger = -1
	_on = ""
	queue_redraw()


func close() -> void:
	choices = []
	_finger = -1
	queue_redraw()


func is_open() -> bool:
	return not choices.is_empty()


## The answers lie on a half circle that a thumb reaches without letting go of the phone.
func place(i: int) -> Vector2:
	var n := choices.size()
	var a := lerpf(-2.2, 2.2, 0.5 if n < 2 else float(i) / (n - 1)) * (0.5 + 0.1 * minf(n, 5)) + PI
	var p := Vector2(AT.x * size.x, AT.y * size.y) + Vector2(cos(a), sin(a)) * AWAY * size.y
	return Vector2(size.x - p.x, p.y) if mirrored else p


func _at(p: Vector2) -> String:
	for i in choices.size():
		if p.distance_to(place(i)) <= R * size.y * 1.2:
			return choices[i]
	return ""


func _input(e: InputEvent) -> void:
	if not is_open() or not e is InputEventScreenTouch:
		return
	if _at(e.position) != "" or e.index == _finger:
		get_viewport().set_input_as_handled()        # not also the big button below it
	if e.pressed and not e.canceled:
		finger_down(e.index, e.position)
	else:
		finger_up(e.index, e.position, e.canceled)


func finger_down(i: int, p: Vector2) -> void:
	if _finger < 0 and _at(p) != "":
		_finger = i
		_on = _at(p)
		queue_redraw()


## Down and up on the same sign. Sliding off changes your mind.
func finger_up(i: int, p: Vector2, broken := false) -> void:
	if i != _finger:
		return
	_finger = -1
	var what := _on
	_on = ""
	if not broken and what != "" and _at(p) == what:
		close()
		chosen.emit(what)
	queue_redraw()


func _process(dt: float) -> void:
	if not is_open():
		return
	_show = minf(_show + dt / 0.15, 1.0)
	_left -= dt
	queue_redraw()
	if _left <= 0.0:
		close()
		ran_out.emit()


func _draw() -> void:
	if not is_open():
		return
	var h := size.y
	var mid := Vector2(AT.x * size.x, AT.y * size.y)
	if mirrored:
		mid.x = size.x - mid.x
	draw_arc(mid, 0.085 * h, 0, TAU, 64, Color(INK, 0.15 * _show), 0.008 * h, true)
	var share := clampf(_left / _long, 0.0, 1.0)
	draw_arc(mid, 0.085 * h, -PI / 2, -PI / 2 + TAU * share, 64, Color(GLOW, 0.95 * _show), 0.010 * h, true)
	for i in choices.size():
		var p := mid.lerp(place(i), smoothstep(0.0, 1.0, _show))
		var r := R * h * (0.92 if _on == choices[i] else 1.0)
		draw_circle(p, r, Color(0.02, 0.07, 0.08, 0.62 * _show))
		draw_arc(p, r, 0, TAU, 48, Color(GLOW if _on == choices[i] else INK, 0.7 * _show), 2.0, true)
		KvSigns.draw(self, choices[i], p + Vector2(0, -r * 0.12), r * 0.46, Color(INK, 0.95 * _show))
		draw_string(get_theme_default_font(), p + Vector2(-r, r * 0.78), KvSigns.word(choices[i]), HORIZONTAL_ALIGNMENT_CENTER, r * 2, int(h * 0.024), Color(INK, 0.85 * _show))
