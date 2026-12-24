class_name KvSay
extends Control
## What somebody says, as their photo and one to four signs, gone again (D-1761: nobody has to read to play on). A clue
## you find is held up as a picture and then goes to your papers in the corner: touch them for the wall. The sentences
## are still here for whoever switches words on (Settings, accessibility, kv_words).

signal papers_pressed

const PAPERS := Vector2(0.075, 0.10)      ## × screen height from the left upper corner

var papers := 0                           ## how many clues you hold. 0 = nothing in the corner
var who := ""
var speaker_id := ""                      ## has a photo
var text := ""
var signs: Array = []                     ## of what is being said
var held := {}                            ## the clue being held up
var _left := 0.0
var _age := 0.0
var _next := []
var _new := 0.0                           ## the papers glow when one more is there
var _finger := -1


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func words_on() -> bool:
	return bool(Settings.get_value("accessibility", "kv_words"))


## `now`: takes the place of what is being said. Otherwise it waits for its turn. `show`: names from KvSigns, or
## "face/<person>".
func line(speaker: String, words: String, now := true, show: Array = []) -> void:
	_add([speaker, words, show, {}], now)


## A clue was found, or somebody told you one.
## `later`: s in which you see the thing itself first.
func clue(c: Dictionary, speaker := "", later := 0.0) -> void:
	_add([speaker, KvTongue.say(c.text), [], c], true)
	_age = -later
	_left += later


func _add(what: Array, now: bool) -> void:
	if now:
		_next.clear()
		_begin(what)
	elif text == "":
		_begin(what)
	else:
		_next.append(what)


## What still waited for its turn has been overtaken.
func forget() -> void:
	_next.clear()


static func seconds(words: String) -> float:
	return 1.8 + 0.055 * words.length() if words_on() else 2.4      # without words: long enough for a look


func set_papers(n: int) -> void:
	if n > papers:
		_new = 1.0
	papers = n
	queue_redraw()


func papers_at() -> Vector2:
	var a := DisplayServer.get_display_safe_area() if OS.has_feature("mobile") else Rect2i()
	var inset := float(a.position.x) * size.x / maxf(DisplayServer.window_get_size().x, 1.0)
	return Vector2(inset + PAPERS.x * size.y, PAPERS.y * size.y)


func _begin(what: Array) -> void:
	speaker_id = KvPicture.person(what[0])
	who = KvTongue.say(what[0])
	text = what[1]
	signs = what[2]
	held = what[3]
	_left = maxf(seconds(text), 3.2 if not held.is_empty() else 0.0)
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
			_begin(_next.pop_front())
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
	if text == "" or _age < 0.0:
		return
	var a := minf(_age / 0.2, 1.0) * minf(_left / 0.35, 1.0)
	if not held.is_empty():
		_hold_up()
	elif not signs.is_empty():
		_bubble(a)
	if not words_on():
		return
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


## The clue comes up large, stays for a look, and flies to your papers.
func _hold_up() -> void:
	var h := size.y
	var up := smoothstep(0.0, 0.25, _age)
	var off := smoothstep(0.45, 0.0, _left)
	var big := Vector2(0.62, 0.40) * h * lerpf(0.6, 1.0, up) * lerpf(1.0, 0.12, off)
	var at := Vector2(size.x * 0.5, h * 0.40).lerp(papers_at(), off)
	draw_set_transform(at, -0.03 * (1.0 - off), Vector2.ONE)
	KvPicture.card(self, held, Rect2(-big * 0.5, big))
	if speaker_id != "" and off == 0.0:
		KvPicture.face(self, speaker_id, Rect2(Vector2(-big.x * 0.5 - 0.17 * h, -0.08 * h), Vector2(0.14, 0.163) * h))
	draw_set_transform(Vector2.ZERO)


## Who speaks, and the signs beside the photo. Without a photo it is something you notice yourself, or the telephone.
func _bubble(a: float) -> void:
	var h := size.y
	var one := 0.105 * h
	var photo := 0.115 * h if speaker_id != "" else 0.0
	var phone := 0.075 * h if who != "" and speaker_id == "" else 0.0
	var wide := photo + phone + one * signs.size() + 0.03 * h
	var tall := 0.135 * h
	var low := 0.045 * h + (0.15 * h if words_on() else 0.0)
	var r := Rect2((size.x - wide) * 0.5, h - low - tall, wide, tall)
	draw_style_box(_box(a), r)
	var x := r.position.x + 0.015 * h
	var y := r.get_center().y
	draw_set_transform(Vector2.ZERO)
	if photo > 0.0:
		KvPicture.face(self, speaker_id, Rect2(x, y - 0.058 * h, 0.1 * h, 0.116 * h))
	if phone > 0.0:
		KvSigns.draw(self, "telephone", Vector2(x + phone * 0.42, y), 0.022 * h, Color(KvScreen.GLOW, a * 0.8))
	x += photo + phone
	for i in signs.size():
		var c := Vector2(x + one * (i + 0.5), y)
		var s: String = signs[i]
		if s.begins_with("face/"):
			KvPicture.face(self, s.trim_prefix("face/"), Rect2(c - Vector2(0.044, 0.051) * h, Vector2(0.088, 0.102) * h))
		else:
			var k := clampf((_age - 0.12 * i) / 0.18, 0.0, 1.0)      # one after the other, like somebody speaking
			KvSigns.draw(self, s, c, 0.036 * h * lerpf(0.7, 1.0, k), Color(KvScreen.INK, a * k))
