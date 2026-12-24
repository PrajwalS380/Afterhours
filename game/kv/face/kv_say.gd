class_name KvSay
extends Control
## Subtitles, only for whoever switches them on (Settings, accessibility, kv_words). Otherwise nothing is drawn: the
## world and its people show it (D-1785).

var papers := 0                           ## how many clues you hold
var who := ""
var speaker_id := ""                      ## has a photo
var text := ""
var signs: Array = []                     ## of what is being said
var held := {}                            ## the clue being held up
var _left := 0.0
var _age := 0.0
var _next := []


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
	papers = n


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
	if text == "":
		return
	_age += dt
	_left -= dt
	if _left <= 0.0:
		text = ""
		if not _next.is_empty():
			_begin(_next.pop_front())
	queue_redraw()


func _draw() -> void:
	if text == "" or _age < 0.0 or not words_on():
		return
	var h := size.y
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
