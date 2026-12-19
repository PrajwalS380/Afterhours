class_name HitMarker
extends Control
## Crosshair dot + short "X" flash when a bullet hits (white), hits the head (pink) or kills (bigger).
## D-1317: four short lines around the dot show the bullet spread: they open while walking or firing from the
## hip and close in when crouched or prone; a ring for shotguns; they fade out while aiming down sights.

var _timer := 0.0
var _color := Color.WHITE
var _size := 14.0
var _head := false
var spread_px := 0.0          ## the gap the lines should sit at (CombatHud sets it each frame)
var ring := false             ## shotgun: draw a ring instead of lines
var lines_alpha := 1.0        ## 0 while aiming down sights
var _gap := 0.0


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
	var g := move_toward(_gap, spread_px, delta * maxf(120.0, absf(spread_px - _gap) * 10.0))
	if g != _gap or _timer > 0.0 or lines_alpha > 0.0:
		_gap = g
		queue_redraw()


func _draw() -> void:
	var c := size * 0.5
	draw_circle(c, 2.5, Color(0, 0, 0, 0.45))
	draw_circle(c, 2.0, Color(1, 1, 1, 0.95))
	if lines_alpha > 0.01:
		var gap := clampf(_gap, 6.0, size.y * 0.25)
		var col := Color(1, 1, 1, 0.85 * lines_alpha)
		var shade := Color(0, 0, 0, 0.4 * lines_alpha)
		if ring:
			draw_arc(c, gap, 0, TAU, 40, shade, 3.0, true)
			draw_arc(c, gap, 0, TAU, 40, col, 1.5, true)
		else:
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(c + d * gap, c + d * (gap + 9.0), shade, 3.5)
				draw_line(c + d * gap, c + d * (gap + 9.0), col, 1.8)
	if _timer > 0.0:
		var a := 6.0
		for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * a, c + d * (a + _size), _color, 3.0)
		if _head:   # head hits also draw a ring, so it's never colour alone (UX-004 AC3)
			draw_arc(c, a + _size + 4.0, 0, TAU, 24, _color, 2.0)
