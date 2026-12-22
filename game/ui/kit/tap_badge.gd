class_name TapBadge
extends Control
## A thing you can tap in a 3D room, shown by a picture instead of a sentence (UX-009, D-1613): a small dark disc with an
## icon and a thin ring that breathes until you have used it once, then rests quietly. The word is there for whoever
## wants it (Settings → "Words under icons") and for screen readers.

const SIZE := 58.0

var icon := ""
var word := ""
var tint := Color(1.0, 0.86, 0.6)
var fresh := true:
	set(v):
		fresh = v
		queue_redraw()
var show_word := false
var still := false                       ## reduced motion: the ring doesn't breathe
var _t := 0.0


static func make(icon_: String, word_: String, tint_ := Color(1.0, 0.86, 0.6)) -> TapBadge:
	var b := TapBadge.new()
	b.icon = icon_
	b.word = word_
	b.tint = tint_
	b.accessibility_name = word_
	b.still = Settings.reduced_motion()
	b.show_word = bool(Settings.get_value("accessibility", "words_under_icons"))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.custom_minimum_size = Vector2(SIZE, SIZE + (24.0 if b.show_word else 0.0))
	b.size = b.custom_minimum_size
	return b


func _process(dt: float) -> void:
	if fresh and not still and is_visible_in_tree():
		_t += dt
		queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x * 0.5, SIZE * 0.5)
	var r := SIZE * 0.5 - 7.0
	draw_circle(c, r, Color(0.04, 0.04, 0.06, 0.62))
	draw_arc(c, r, 0, TAU, 48, Color(tint, 0.95 if fresh else 0.45), 2.0, true)
	if fresh:
		var u := 0.4 if still else fposmod(_t * 0.7, 1.0)
		draw_arc(c, r + 6.0 * u, 0, TAU, 48, Color(tint, 0.6 * (1.0 - u)), 2.0, true)
	HudIcons.draw(self, icon, c, r * 0.6, Color(1, 0.97, 0.9), 2.6)
	if show_word:
		var f := get_theme_default_font()
		var w := f.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var at := Vector2(c.x - w * 0.5, SIZE + 16.0)
		draw_string_outline(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0, 0, 0, 0.9))
		draw_string(f, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 0.95, 0.85))
