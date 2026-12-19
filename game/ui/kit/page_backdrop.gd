class_name PageBackdrop
extends Control
## D-1318: the backdrop behind every menu page instead of flat black: a night sky that warms toward the horizon,
## two rows of city skyline (a hazy far row and a dark near row) with a scatter of lit windows and a few red roof
## lights, a pink and a cyan neon haze, and a vignette. Drawn once per size change; it never animates, so it costs
## nothing per frame. The same seed gives the same city.

const SKY_TOP := Color(0.025, 0.03, 0.055)
const SKY_MID := Color(0.07, 0.05, 0.1)
const SKY_LOW := Color(0.13, 0.07, 0.11)
const GROUND := Color(0.015, 0.016, 0.025)

var seed_value := 317
var dim := 0.0          ## 0…1: darken it all (pages full of text use about 0.4)
var shade_left := 0.0   ## 0…1: darken the left side behind a column of text, fading out by 65 % across
static var _glow: GradientTexture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


static func glow_texture() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 128
		_glow.height = 128
	return _glow


func _draw() -> void:
	var s := size
	if s.x < 2.0 or s.y < 2.0:
		return
	var horizon := s.y * 0.72
	_vgrad(0.0, horizon * 0.55, SKY_TOP, SKY_MID)
	_vgrad(horizon * 0.55, horizon, SKY_MID, SKY_LOW)
	draw_rect(Rect2(0, horizon, s.x, s.y - horizon), GROUND)
	# Neon haze over the city: pink on the left, cyan on the right.
	var tex := glow_texture()
	draw_texture_rect(tex, Rect2(s.x * -0.1, horizon - s.y * 0.45, s.x * 0.6, s.y * 0.7), false, Color(1, 0.24, 0.5, 0.22))
	draw_texture_rect(tex, Rect2(s.x * 0.55, horizon - s.y * 0.4, s.x * 0.55, s.y * 0.6), false, Color(0.24, 0.84, 1.0, 0.14))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_skyline(rng, horizon, s.y * 0.26, Color(0.075, 0.06, 0.1), 0.35, s.x / 34.0)    # far, hazy
	var street := horizon + s.y * 0.04
	draw_rect(Rect2(0, horizon, s.x, street - horizon), Color(0.04, 0.035, 0.06))
	var lights := _skyline(rng, street, s.y * 0.34, Color(0.025, 0.027, 0.04), 1.0, s.x / 20.0)   # near, dark
	# The wet street: a dark sheen, and the lit windows smeared into it as soft vertical streaks.
	draw_rect(Rect2(0, street, s.x, s.y - street), GROUND)
	_vgrad(street, s.y, Color(0.12, 0.06, 0.1, 0.4), Color(0, 0, 0, 0.0))
	for l: Array in lights:
		if rng.randf() < 0.45:
			continue
		var len := (s.y - street) * rng.randf_range(0.25, 0.7)
		var c: Color = l[1]
		draw_polygon(PackedVector2Array([Vector2(l[0] - 1.5, street + 2), Vector2(l[0] + 1.5, street + 2),
			Vector2(l[0] + 0.5, street + len), Vector2(l[0] - 0.5, street + len)]),
			PackedColorArray([Color(c, 0.15), Color(c, 0.15), Color(c, 0.0), Color(c, 0.0)]))
	_vgrad(0.0, s.y * 0.18, Color(0, 0, 0, 0.45), Color(0, 0, 0, 0))
	_vgrad(s.y * 0.8, s.y, Color(0, 0, 0, 0), Color(0, 0, 0, 0.55))
	if shade_left > 0.0:
		var k := Color(0.01, 0.012, 0.02, 0.85 * shade_left)
		var z := Color(k, 0.0)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x * 0.65, 0), Vector2(s.x * 0.65, s.y), Vector2(0, s.y)]),
			PackedColorArray([k, z, z, k]))
	if dim > 0.0:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.01, 0.012, 0.02, dim))
	var edge := Color(0, 0, 0, 0.5)
	var none := Color(0, 0, 0, 0)
	var w := s.x * 0.12
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w, s.y), Vector2(0, s.y)]), PackedColorArray([edge, none, none, edge]))
	draw_polygon(PackedVector2Array([Vector2(s.x - w, 0), Vector2(s.x, 0), s, Vector2(s.x - w, s.y)]), PackedColorArray([none, edge, edge, none]))


func _vgrad(y0: float, y1: float, a: Color, b: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]),
		PackedColorArray([a, a, b, b]))


## A row of blocks standing on `base`, up to `tall` high, `width` wide on average, with lit windows.
## Returns a few low lit windows as [x, colour] for the street reflections.
func _skyline(rng: RandomNumberGenerator, base: float, tall: float, col: Color, lit: float, width: float) -> Array:
	var low: Array = []
	var x := -rng.randf() * width
	while x < size.x:
		var w := width * rng.randf_range(0.6, 1.5)
		var h := tall * rng.randf_range(0.25, 1.0) * (0.55 if absf(x - size.x * 0.5) < size.x * 0.18 else 1.0)
		var top := base - h
		draw_rect(Rect2(x, top, w - 1.0, base - top), col)
		if rng.randf() < 0.3:   # a stepped top or a mast
			draw_rect(Rect2(x + w * 0.3, top - h * 0.08, w * 0.35, h * 0.08 + 1.0), col)
		if rng.randf() < 0.25:
			draw_rect(Rect2(x + w * 0.5, top - h * 0.2, 1.5, h * 0.2), col)
			draw_circle(Vector2(x + w * 0.5 + 0.75, top - h * 0.2), 1.6, Color(1, 0.15, 0.1, 0.8 * lit))
		var cell := maxf(4.0, width * 0.11)
		var cols := int((w - cell) / cell)
		var rows := int((h - cell) / (cell * 1.4))
		for r in rows:
			for c in cols:
				if rng.randf() < 0.13:
					var warm := rng.randf() < 0.75
					var wc := Color(1.0, 0.78, 0.45) if warm else Color(0.55, 0.8, 1.0)
					draw_rect(Rect2(x + cell * 0.6 + c * cell, top + cell * 0.8 + r * cell * 1.4, cell * 0.5, cell * 0.65),
						Color(wc, rng.randf_range(0.25, 0.7) * lit))
					if r >= rows - 3 and low.size() < 40:
						low.append([x + cell * 0.85 + c * cell, wc])
		x += w
	return low
