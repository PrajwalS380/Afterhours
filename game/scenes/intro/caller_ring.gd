class_name CallerRing
extends Control
## The unknown caller on the first launch's phone screen (D-1556): a figure in shadow in a round frame, rings going out
## with every ring of the phone. Also draws the green answer knob.

var beat := 0.0:                     ## 0 … 1 through one ring
	set(v):
		beat = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var c := Vector2(size.x * 0.5, size.y * 0.5 - 150.0)
	var r := 82.0
	for i in 3:
		var f := fmod(beat + i / 3.0, 1.0)
		draw_arc(c, r + 12.0 + f * 78.0, 0, TAU, 72, Color(0.45, 0.9, 1.0, 0.42 * (1.0 - f)), 2.5, true)
	draw_circle(c, r, Color(0.05, 0.07, 0.12, 0.95), true, -1.0, true)
	for i in 9:                        # a cold light behind the head
		draw_circle(c + Vector2(0, -8), r * (0.92 - i * 0.07), Color(0.25, 0.55, 0.7, 0.05), true, -1.0, true)
	var body := PackedVector2Array()   # head, neck and shoulders in shadow, kept inside the ring
	for i in 41:
		var a := lerpf(0.13 * PI, 0.87 * PI, i / 40.0)
		body.append(c + Vector2(cos(a), sin(a)) * (r - 2.0))
	body.append_array(PackedVector2Array([c + Vector2(-60, 28), c + Vector2(-36, 18), c + Vector2(-15, 12), c + Vector2(-14, -2),
		c + Vector2(14, -2), c + Vector2(15, 12), c + Vector2(36, 18), c + Vector2(60, 28)]))
	draw_colored_polygon(body, Color(0.012, 0.016, 0.03))
	draw_set_transform(c + Vector2(0, -20), 0.0, Vector2(0.8, 1.0))
	draw_circle(Vector2.ZERO, 33.0, Color(0.012, 0.016, 0.03), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	draw_arc(c + Vector2(0, -20), 30.0, -PI * 0.42, PI * 0.18, 20, Color(0.5, 0.85, 1.0, 0.35), 1.8, true)   # rim light on one side
	draw_arc(c, r, 0, TAU, 80, Color(1, 1, 1, 0.32), 2.0, true)


## The round green answer button with a handset, as a picture for the slider.
static func knob() -> ImageTexture:
	var n := 88
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / n * 2.0 - Vector2.ONE
			var a := clampf((0.86 - p.length()) * n * 0.5, 0.0, 1.0)
			var col := Color(0.1, 0.62, 0.32).lerp(Color(0.28, 0.86, 0.48), clampf(0.5 - p.y * 0.6, 0.0, 1.0))
			var q := p.rotated(-PI * 0.25)                                  # handset: a bent bar with two pads
			var arc := absf(Vector2(q.x, q.y + 0.42).length() - 0.56)
			var pad := minf((Vector2(absf(q.x) - 0.36, q.y - 0.05).abs() - Vector2(0.11, 0.09)).max(Vector2.ZERO).length(), 9.0)
			var d := minf(arc - 0.07 if q.y > -0.12 and absf(q.x) < 0.42 else 9.0, pad - 0.05)
			im.set_pixel(x, y, Color(col.lerp(Color.WHITE, clampf(-d * n * 0.5 + 0.5, 0.0, 1.0)), a))
	return ImageTexture.create_from_image(im)
