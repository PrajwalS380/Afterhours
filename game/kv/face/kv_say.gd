class_name KvSay
extends Control
## The few words of the night: who speaks, one line, gone again. And your papers in the corner: touch them for the wall.

signal papers_pressed

const PAPERS := Vector2(0.075, 0.10)      ## × screen height from the left upper corner

var papers := 0                           ## how many clues you hold. 0 = nothing in the corner
var who := ""
var text := ""
var _left := 0.0
var _age := 0.0
var _next := []
var _new := 0.0                           ## the papers glow when one more is there
var _finger := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `now`: takes the place of what is being said. Otherwise it waits for its turn.
func line(speaker: String, words: String, now := true) -> void:
	if now:
		_next.clear()
		_begin(speaker, words)
	elif text == "":
		_begin(speaker, words)
	else:
		_next.append([speaker, words])


static func seconds(words: String) -> float:
	return 1.8 + 0.055 * words.length()          # about 18 letters a second, slower than people read


func set_papers(n: int) -> void:
	if n > papers:
		_new = 1.0
	papers = n
	queue_redraw()


func papers_at() -> Vector2:
	var a := DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i()
	var inset := float(a.position.x) * size.x / maxf(DisplayServer.window_get_size().x, 1.0)
	return Vector2(inset + PAPERS.x * size.y, PAPERS.y * size.y)


func _begin(speaker: String, words: String) -> void:
	who = KvTongue.say(speaker)
	text = words
	_left = seconds(words)
	_age = 0.0
	queue_redraw()


func _process(dt: float) -> void:
	if _new > 0.0:
		_new = maxf(_new - dt / 1.5, 0.0)
		queue_redraw()
	if text == "":
		return
	_age += dt
	_left -= dt
	if _left <= 0.0:
		text = ""
		if not _next.is_empty():
			var n: Array = _next.pop_front()
			_begin(n[0], n[1])
	queue_redraw()


func _input(e: InputEvent) -> void:
	if not e is InputEventScreenTouch or papers == 0 or not is_visible_in_tree():
		return
	var on: bool = e.position.distance_to(papers_at()) < 0.075 * size.y
	if e.pressed and on:
		_finger = e.index
		get_viewport().set_input_as_handled()
	elif not e.pressed and e.index == _finger:
		_finger = -1
		get_viewport().set_input_as_handled()
		if on and not e.canceled:
			papers_pressed.emit()


func _draw() -> void:
	var h := size.y
	if papers > 0:
		var p := papers_at()
		for i in mini(papers, 3):
			draw_set_transform(p + Vector2(i, -i) * 0.006 * h, 0.10 * (i - 1), Vector2.ONE)
			var r := Rect2(Vector2(-0.030, -0.038) * h, Vector2(0.060, 0.076) * h)
			draw_rect(r, KvWall.PAPER.lerp(KvScreen.GLOW, _new * 0.6) * Color(1, 1, 1, 0.92))
			draw_rect(r, Color(0, 0, 0, 0.35), false, 1.0)
		draw_string(get_theme_default_font(), Vector2(-0.030, 0.015) * h, str(papers), HORIZONTAL_ALIGNMENT_CENTER, 0.060 * h, int(0.040 * h), KvWall.INK)
		draw_set_transform(Vector2.ZERO)
	if text == "":
		return
	var a := minf(_age / 0.2, 1.0) * minf(_left / 0.35, 1.0)
	var wide := minf(size.x * 0.52, 1.05 * h)
	var para := TextParagraph.new()
	para.width = wide
	para.alignment = HORIZONTAL_ALIGNMENT_CENTER
	para.max_lines_visible = 4
	para.add_string(text, get_theme_default_font(), int(0.036 * h))
	var tall := para.get_size().y
	var at := Vector2((size.x - wide) * 0.5, h * 0.93 - tall)
	var back := Rect2(at - Vector2(0.025, 0.012) * h, Vector2(wide + 0.05 * h, tall + 0.024 * h))
	if who != "":
		back = back.grow_side(SIDE_TOP, 0.036 * h)
	draw_style_box(_box(a), back)
	if who != "":
		draw_string(get_theme_default_font(), at - Vector2(0, 0.010 * h), who, HORIZONTAL_ALIGNMENT_CENTER, wide, int(0.026 * h), Color(KvScreen.GLOW, a))
	para.draw(get_canvas_item(), at, Color(KvScreen.INK, a))


func _box(a: float) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(0.02, 0.05, 0.06, 0.66 * a)
	b.set_corner_radius_all(int(size.y * 0.015))
	return b
