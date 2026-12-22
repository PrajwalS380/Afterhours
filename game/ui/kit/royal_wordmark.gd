class_name RoyalWordmark
extends Control
## AFTERHOURS in our own letters (D-1556): tall art-deco capitals with one thick and one thin stroke each, drawn here
## (no font file), in moving gold leaf, with the 3:17 clock crest above when `crest` is on.

@export var letter_h := 92.0
@export var crest := false

const GAP := 0.2
## letter → [width, strokes]; a stroke is [thickness (0 thin … 1 thick), points…] in a box 1 tall.
const LETTERS := {
	"A": [0.86, [[0, Vector2(0.0, 1), Vector2(0.42, 0)], [1, Vector2(0.42, 0.02), Vector2(0.80, 1)], [0, Vector2(0.17, 0.68), Vector2(0.64, 0.68)]]],
	"F": [0.56, [[1, Vector2(0.1, 0), Vector2(0.1, 1)], [0, Vector2(0.1, 0.02), Vector2(0.56, 0.02)], [0, Vector2(0.1, 0.42), Vector2(0.44, 0.42)]]],
	"T": [0.72, [[1, Vector2(0.36, 0), Vector2(0.36, 1)], [0, Vector2(0.0, 0.02), Vector2(0.72, 0.02)]]],
	"E": [0.56, [[1, Vector2(0.1, 0), Vector2(0.1, 1)], [0, Vector2(0.1, 0.02), Vector2(0.56, 0.02)], [0, Vector2(0.1, 0.42), Vector2(0.46, 0.42)], [0, Vector2(0.1, 0.98), Vector2(0.56, 0.98)]]],
	"H": [0.74, [[1, Vector2(0.1, 0), Vector2(0.1, 1)], [0, Vector2(0.66, 0), Vector2(0.66, 1)], [0, Vector2(0.1, 0.42), Vector2(0.66, 0.42)]]],
}

var _mat: ShaderMaterial


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://game/art/shaders/royal_gold.gdshader")
	_mat.set_shader_parameter("top", _crest_h())
	_mat.set_shader_parameter("tall", letter_h)
	_mat.set_shader_parameter("wide", width())
	material = _mat
	custom_minimum_size = Vector2(width(), _crest_h() + letter_h * 1.12)


func _crest_h() -> float:
	return letter_h * 1.25 if crest else 0.0


static func _width_of(c: String) -> float:
	match c:
		"R": return 0.64
		"O": return 0.92
		"U": return 0.74
		"S": return 0.56
	return LETTERS[c][0]


func width() -> float:
	var w := 0.0
	for c in "AFTERHOURS":
		w += (_width_of(c) + GAP) * letter_h
	return w - GAP * letter_h


func _draw() -> void:
	var o := Vector2(maxf(0.0, (size.x - width()) * 0.5), _crest_h())
	if crest:
		_draw_crest(Vector2(size.x * 0.5, letter_h * 0.55), letter_h * 0.5)
	for pass_i in 2:                    # a dark drop edge first, then the gold
		var at := o + (Vector2(0, letter_h * 0.035) if pass_i == 0 else Vector2.ZERO)
		var tint := Color(0.10, 0.03, 0.02, 0.85) if pass_i == 0 else Color.WHITE
		for c in "AFTERHOURS":
			_letter(c, at, tint)
			at.x += (_width_of(c) + GAP) * letter_h


func _stroke(at: Vector2, pts: PackedVector2Array, thick: float, tint: Color) -> void:
	var p := PackedVector2Array()
	for q in pts:
		p.append(at + q * letter_h)
	draw_polyline(p, tint, letter_h * lerpf(0.042, 0.15, thick), true)


func _serif(at: Vector2, x: float, y: float, w: float, tint: Color) -> void:
	_stroke(at, PackedVector2Array([Vector2(x - w, y), Vector2(x + w, y)]), 0.0, tint)


static func _arc(c: Vector2, r: Vector2, a0: float, a1: float, n := 28) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / n))
		out.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return out


func _letter(c: String, at: Vector2, tint: Color) -> void:
	match c:
		"R":
			_stroke(at, PackedVector2Array([Vector2(0.1, 0), Vector2(0.1, 1)]), 1.0, tint)
			var bowl := PackedVector2Array([Vector2(0.1, 0.02)])
			bowl.append_array(_arc(Vector2(0.32, 0.25), Vector2(0.24, 0.23), -90, 90))
			bowl.append(Vector2(0.1, 0.48))
			_stroke(at, bowl, 0.12, tint)
			_stroke(at, PackedVector2Array([Vector2(0.27, 0.48), Vector2(0.60, 1)]), 0.8, tint)
			_serif(at, 0.1, 0.98, 0.13, tint)
		"O":                              # a full ring, heavier at its sides
			_stroke(at, _arc(Vector2(0.46, 0.5), Vector2(0.42, 0.485), 0, 360, 56), 0.0, tint)
			for s: float in [0.0, 180.0]:
				_stroke(at, _arc(Vector2(0.46, 0.5), Vector2(0.385, 0.485), s - 52, s + 52), 0.55, tint)
		"U":
			var cup := PackedVector2Array([Vector2(0.1, 0), Vector2(0.1, 0.68)])
			_stroke(at, cup, 1.0, tint)
			var bend := _arc(Vector2(0.38, 0.68), Vector2(0.28, 0.30), 180, 0)
			bend.append(Vector2(0.66, 0.0))
			_stroke(at, bend, 0.12, tint)
			_serif(at, 0.1, 0.02, 0.13, tint)
			_serif(at, 0.66, 0.02, 0.09, tint)
		"S":
			var s := _arc(Vector2(0.28, 0.25), Vector2(0.23, 0.23), -25, -205)
			s.append_array(PackedVector2Array([Vector2(0.17, 0.42), Vector2(0.39, 0.56)]))
			s.append_array(_arc(Vector2(0.28, 0.75), Vector2(0.24, 0.23), -40, 160))
			_stroke(at, s, 0.18, tint)
			_stroke(at, PackedVector2Array([Vector2(0.10, 0.34), Vector2(0.20, 0.44), Vector2(0.38, 0.55), Vector2(0.48, 0.66)]), 0.75, tint)
		_:
			for s: Array in LETTERS[c][1]:
				_stroke(at, PackedVector2Array(s.slice(1)), float(s[0]), tint)
			for s: Array in LETTERS[c][1]:   # small feet on the uprights
				var a: Vector2 = s[1]
				var b: Vector2 = s[2]
				if c != "E" and b.y > 0.9 and a.y < 0.1:
					_serif(at, b.x, 0.98, 0.13 if float(s[0]) > 0.5 else 0.09, tint)
				if c == "H" and a.y < 0.1:
					_serif(at, a.x, 0.02, 0.13 if float(s[0]) > 0.5 else 0.09, tint)


## The clock stopped at 3:17, sun rays round it and a feathered wing each side.
func _draw_crest(c: Vector2, r: float) -> void:
	for ring: Array in [[1.0, 0.05], [0.84, 0.018]]:
		draw_arc(c, r * float(ring[0]) * 0.7, 0, TAU, 64, Color.WHITE, r * float(ring[1]), true)
	for i in 12:
		var a := TAU * i / 12.0
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * r * 0.46, c + d * r * 0.55, Color.WHITE, r * (0.05 if i % 3 == 0 else 0.022), true)
	for i in 24:
		var a := TAU * i / 24.0
		var d := Vector2(cos(a), sin(a))
		draw_line(c + d * r * 0.77, c + d * r * (0.98 if i % 2 == 0 else 0.86), Color.WHITE, r * 0.02, true)
	var h := deg_to_rad(98.5 - 90.0)
	var m := deg_to_rad(102.0 - 90.0)
	draw_line(c, c + Vector2(cos(h), sin(h)) * r * 0.29, Color.WHITE, r * 0.055, true)
	draw_line(c, c + Vector2(cos(m), sin(m)) * r * 0.45, Color.WHITE, r * 0.032, true)
	draw_circle(c, r * 0.05, Color.WHITE, true, -1.0, true)
	for s: float in [-1.0, 1.0]:
		for i in 6:
			var y := r * (-0.42 + i * 0.15)
			var len := r * (3.1 - i * 0.42)
			var pts := PackedVector2Array()
			for j in 13:
				var f := j / 12.0
				pts.append(c + Vector2(s * (r * 0.95 + len * f), y + r * 0.34 * f * f - r * 0.42 * sin(f * PI * 0.5)))
			draw_polyline(pts, Color(1, 1, 1, 1.0 - i * 0.08), r * (0.05 - i * 0.004), true)
