class_name RoyalUi
extends RefCounted
## The royal lobby's look for buttons and plates (D-1556): smoked glass with a gold hairline, a gold START button, and
## our own line icons.

const GOLD := Color("f2c46d")
const GOLD_DEEP := Color("8f5a1c")
const INK := Color(0.055, 0.02, 0.05, 0.72)


static func plate(fill := INK, edge := Color(GOLD, 0.55), cut := 10) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = fill
	b.border_color = edge
	b.set_border_width_all(1)
	b.border_width_bottom = 2
	b.set_corner_radius_all(cut)
	b.corner_detail = 1               # cut corners, not round ones
	b.content_margin_left = 14
	b.content_margin_right = 14
	b.content_margin_top = 6
	b.content_margin_bottom = 6
	return b


static func dress(b: Button, font_size := 19) -> void:
	b.add_theme_stylebox_override("normal", plate())
	b.add_theme_stylebox_override("hover", plate(Color(0.12, 0.05, 0.08, 0.8)))
	b.add_theme_stylebox_override("pressed", plate(Color(0.35, 0.2, 0.06, 0.9), GOLD))
	b.add_theme_stylebox_override("disabled", plate(Color(INK, 0.55), Color(GOLD, 0.22)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Color("fbeccb"))
	b.add_theme_color_override("font_disabled_color", Color(0.98, 0.92, 0.8, 0.62))
	b.add_theme_font_size_override("font_size", font_size)


## The big gold button: a metal gradient with a light sweep.
static func dress_gold(b: Button, font_size := 46) -> void:
	for st: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var face := GoldFace.new()
	face.name = "Gold"
	face.show_behind_parent = true
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(face)
	b.button_down.connect(func() -> void: face.modulate = Color(0.8, 0.78, 0.75))
	b.button_up.connect(func() -> void: face.modulate = Color.WHITE)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, Color("2b1206"))
	b.add_theme_color_override("font_outline_color", Color(1.0, 0.93, 0.7, 0.35))
	b.add_theme_constant_override("outline_size", 3)
	b.add_theme_font_size_override("font_size", font_size)


class GoldFace:
	extends Control
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var m := ShaderMaterial.new()
		m.shader = preload("res://game/art/shaders/royal_gold.gdshader")
		material = m
		resized.connect(func() -> void:
			m.set_shader_parameter("tall", size.y)
			m.set_shader_parameter("wide", size.x)
			queue_redraw())

	static func shape(r: Rect2, c: float) -> PackedVector2Array:
		return PackedVector2Array([r.position + Vector2(c, 0), Vector2(r.end.x - c, r.position.y), Vector2(r.end.x, r.position.y + c),
			r.end - Vector2(0, c), r.end - Vector2(c, 0), Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c), r.position + Vector2(0, c)])

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_colored_polygon(shape(r, 18.0), Color.WHITE)
		var rim := shape(r.grow(-6.0), 14.0)
		rim.append(rim[0])
		draw_polyline(rim, Color(0.35, 0.18, 0.08), 1.6, true)
		for s: float in [0.0, 1.0]:            # small diamonds at the ends
			var c := Vector2(lerpf(20.0, size.x - 20.0, s), size.y * 0.5)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -7), c + Vector2(5, 0), c + Vector2(0, 7), c + Vector2(-5, 0)]), Color(0.3, 0.14, 0.06))


## One item of the bottom bar: the button's own text goes under a drawn icon.
static func nav_item(b: Button, icon: String) -> void:
	dress(b, 15)
	b.custom_minimum_size = Vector2(88, 84)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.clip_text = true
	for st: String in ["normal", "hover", "pressed", "disabled"]:
		var sb := b.get_theme_stylebox(st) as StyleBoxFlat
		sb.content_margin_top = 46
		sb.content_margin_left = 3
		sb.content_margin_right = 3
	var i := Icon.new()
	i.id = icon
	i.name = "Icon"
	i.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	i.offset_left = -17
	i.offset_right = 17
	i.offset_top = 11
	i.offset_bottom = 45
	b.add_child(i)


class Icon:
	extends Control
	var id := ""
	var color := GOLD

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _line(p: Array, w := 2.4, closed := false) -> void:
		var out := PackedVector2Array()
		for v: Vector2 in p:
			out.append(v * size.x)
		if closed:
			out.append(out[0])
		draw_polyline(out, color, w, true)

	func _ring(c: Vector2, r: float, a0 := 0.0, a1 := TAU, w := 2.4) -> void:
		draw_arc(c * size.x, r * size.x, a0, a1, 32, color, w, true)

	func _dot(c: Vector2, r: float) -> void:
		draw_circle(c * size.x, r * size.x, color, true, -1.0, true)

	func _draw() -> void:
		var v := func(x: float, y: float) -> Vector2: return Vector2(x, y)
		match id:
			"store":
				_line([v.call(0.14, 0.34), v.call(0.86, 0.34), v.call(0.78, 0.94), v.call(0.22, 0.94)], 2.4, true)
				_ring(v.call(0.5, 0.36), 0.2, PI, TAU)
			"alerts":
				_line([v.call(0.14, 0.76), v.call(0.24, 0.62), v.call(0.26, 0.38), v.call(0.36, 0.2), v.call(0.5, 0.14), v.call(0.64, 0.2), v.call(0.74, 0.38), v.call(0.76, 0.62), v.call(0.86, 0.76)], 2.4, true)
				_ring(v.call(0.5, 0.8), 0.12, 0.2, PI - 0.2)
			"party":
				_ring(v.call(0.34, 0.32), 0.15)
				_ring(v.call(0.7, 0.38), 0.12)
				_ring(v.call(0.34, 0.92), 0.28, PI, TAU)
				_ring(v.call(0.72, 0.92), 0.22, PI * 1.12, TAU)
			"people":
				_ring(v.call(0.5, 0.32), 0.18)
				_ring(v.call(0.5, 0.94), 0.34, PI, TAU)
			"phone":
				_line([v.call(0.28, 0.06), v.call(0.72, 0.06), v.call(0.72, 0.94), v.call(0.28, 0.94)], 2.4, true)
				_line([v.call(0.28, 0.76), v.call(0.72, 0.76)], 1.8)
				_dot(v.call(0.5, 0.85), 0.035)
			"look":
				_line([v.call(0.5, 0.36), v.call(0.92, 0.72), v.call(0.86, 0.8), v.call(0.14, 0.8), v.call(0.08, 0.72)], 2.4, true)
				_ring(v.call(0.5, 0.22), 0.11, -PI, PI * 0.5)
			"emote":
				_ring(v.call(0.5, 0.52), 0.4)
				_ring(v.call(0.5, 0.56), 0.22, 0.2, PI - 0.2)
				_dot(v.call(0.36, 0.42), 0.05)
				_dot(v.call(0.64, 0.42), 0.05)
			"room":
				_line([v.call(0.06, 0.5), v.call(0.5, 0.12), v.call(0.94, 0.5)])
				_line([v.call(0.18, 0.44), v.call(0.18, 0.92), v.call(0.82, 0.92), v.call(0.82, 0.44)])
				_line([v.call(0.42, 0.92), v.call(0.42, 0.62), v.call(0.6, 0.62), v.call(0.6, 0.92)], 2.0)
			"hero":
				_line([v.call(0.12, 0.8), v.call(0.06, 0.28), v.call(0.32, 0.5), v.call(0.5, 0.16), v.call(0.68, 0.5), v.call(0.94, 0.28), v.call(0.88, 0.8)], 2.4, true)
				_line([v.call(0.12, 0.92), v.call(0.88, 0.92)])
			"more":
				for x: float in [0.2, 0.5, 0.8]:
					_dot(v.call(x, 0.5), 0.075)
			"go":
				_ring(v.call(0.5, 0.5), 0.42)
				_line([v.call(0.36, 0.64), v.call(0.44, 0.44), v.call(0.64, 0.36), v.call(0.56, 0.56)], 2.0, true)
