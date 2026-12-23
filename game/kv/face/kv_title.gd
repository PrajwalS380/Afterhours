class_name KvTitle
extends Control
## The name of the game, drawn stroke by stroke in our own letters: each A is the two hands of a clock, and has no bar.
## Shown once a night at most, for three seconds, over the city.

const TALL := 0.135                      ## × screen height
const GAP := 0.052
const STROKE := 0.0105
const IN_S := 0.9
const STAY_S := 3.0
const OUT_S := 1.1
## Each letter: its width (× TALL) and strokes in 0…1 (x × width, y down).
const LETTERS := {
	"K": [0.62, [[Vector2(0, 0), Vector2(0, 1)], [Vector2(0.95, 0), Vector2(0.03, 0.60)], [Vector2(0.33, 0.40), Vector2(1, 1)]]],
	"A": [0.72, [[Vector2(0, 1), Vector2(0.5, 0)], [Vector2(0.5, 0), Vector2(1, 1)]]],
	"L": [0.50, [[Vector2(0, 0), Vector2(0, 1), Vector2(1, 1)]]],
	"V": [0.72, [[Vector2(0, 0), Vector2(0.5, 1)], [Vector2(0.5, 1), Vector2(1, 0)]]],
	"N": [0.62, [[Vector2(0, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]]],
	"H": [0.60, [[Vector2(0, 0), Vector2(0, 1)], [Vector2(1, 0), Vector2(1, 1)], [Vector2(0, 0.5), Vector2(1, 0.5)]]],
}

var _t := -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func play() -> void:
	_t = 0.0
	visible = true


func _process(dt: float) -> void:
	if _t < 0.0:
		return
	_t += dt
	if _t > IN_S + STAY_S + OUT_S:
		_t = -1.0
		visible = false
	queue_redraw()


static func _strokes(c: String) -> Array:
	if c != "S":
		return LETTERS[c][1]
	var line := PackedVector2Array()
	for i in 13:                             # upper bow, then the lower one
		var a := lerpf(-0.35, -PI * 1.5, i / 12.0)
		line.append(Vector2(0.5 + 0.5 * cos(a), 0.25 + 0.25 * sin(a)))
	for i in range(1, 13):
		var a := lerpf(-PI / 2, PI - 0.35, i / 12.0)
		line.append(Vector2(0.5 + 0.5 * cos(a), 0.75 + 0.25 * sin(a)))
	return [line]


static func width(c: String) -> float:
	return 0.56 if c == "S" else float(LETTERS[c][0])


func _draw() -> void:
	if _t < 0.0:
		return
	var h := size.y
	var name_ := "KAALVANSH"
	var long := 0.0
	for c in name_:
		long += width(c) * TALL + GAP
	long -= GAP
	var k := minf(1.0, size.x * 0.86 / (long * h))      # narrow screens
	var x := (size.x - long * h * k) * 0.5
	var y := h * 0.13
	var out := 1.0 - smoothstep(IN_S + STAY_S, IN_S + STAY_S + OUT_S, _t)
	for pass_ in 2:                          # all shadows first, then all letters
		var at := x
		for i in name_.length():
			var c := name_[i]
			var a := smoothstep(0.0, 1.0, clampf((_t - i * 0.055) / 0.45, 0.0, 1.0)) * out
			var w := width(c) * TALL * h * k
			var wide := STROKE * h * k * (1.9 if pass_ == 0 else 1.0)
			var ink := Color(0, 0, 0, 0.22 * a) if pass_ == 0 else Color(KvScreen.INK, a)
			for s in _strokes(c):
				for q in s.size() - 1:
					draw_line(Vector2(at + s[q].x * w, y + s[q].y * TALL * h * k), Vector2(at + s[q + 1].x * w, y + s[q + 1].y * TALL * h * k), ink, wide, true)
				if pass_ == 1 and a > 0.98:
					for p: Vector2 in s:
						draw_circle(Vector2(at + p.x * w, y + p.y * TALL * h * k), wide * 0.5, ink, true, -1.0, true)
			at += w + GAP * h * k
