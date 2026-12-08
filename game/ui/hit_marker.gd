class_name HitMarker
extends Control
## Crosshair dot + short "X" flash when a bullet hits (white), hits the head (pink) or kills (bigger).

var _timer := 0.0
var _color := Color.WHITE
var _size := 14.0
var _head := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func flash(zone: String, killed: bool) -> void:
	_timer = 0.18 if not killed else 0.35
	_color = ColourMode.get_color("head") if zone == "head" else Color.WHITE
	_head = zone == "head"
	_size = 20.0 if killed else 14.0
	queue_redraw()


func _process(delta: float) -> void:
	if _timer > 0.0:
		_timer -= delta
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, 3.0, Color(1, 1, 1, 0.9))
	if _timer > 0.0:
		var a := 6.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * a, c + d * (a + _size), _color, 3.0)
		if _head:   # head hits also draw a ring, so it's never colour alone (UX-004 AC3)
			draw_arc(c, a + _size + 4.0, 0, TAU, 24, _color, 2.0)
