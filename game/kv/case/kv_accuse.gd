class_name KvAccuse
extends Control
## Accusing (piece 20, chapter 43): one face, two proofs. The seal stays cold until both are there, then you hold it.
## In level 1 nobody is asked for the reason: no clue gives it yet. The person tells it.

signal closed
signal answered(result: String)

const HOLD_S := 1.2

var book: KvCaseBook
var who := ""
var proofs: Array = []                       ## up to two clue ids
var result := ""                             ## "" · right · wrong_person · weak_proof
var _held := 0.0
var _finger := -1
var _waiting := false


func _init(b: KvCaseBook = null, suspect := "") -> void:
	book = b if b else KvCaseBook.new()
	who = suspect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	book.changed.connect(queue_redraw)


func _process(delta: float) -> void:
	if _finger >= 0 and _ready_to_say():
		_held += delta
		queue_redraw()
		if _held >= HOLD_S:
			_finger = -1
			_held = 0.0
			say()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			finger_down(e.index, e.position)
		else:
			finger_up(e.index)
		accept_event()


func finger_down(i: int, p: Vector2) -> void:
	if _waiting:
		return
	if result != "":
		closed.emit()
		return
	if seal_rect().has_point(p):
		if _ready_to_say():
			_finger = i
			_held = 0.0
		return
	for k in book.clues.size():
		if paper_rect(k).has_point(p):
			choose(book.clues[k].id)
			return
	if p.x < _r(.13) + _safe().position.x and p.y < _r(.13):
		closed.emit()


func finger_up(i: int) -> void:
	if i == _finger:
		_finger = -1
		_held = 0.0
		queue_redraw()


## A third proof takes the place of the older one.
func choose(clue_id: String) -> void:
	if clue_id in proofs:
		proofs.erase(clue_id)
	else:
		if proofs.size() == 2:
			proofs.pop_front()
		proofs.append(clue_id)
	queue_redraw()


func say() -> void:
	if not _ready_to_say():
		return
	_waiting = true
	queue_redraw()
	var r := await book.accuse(who, proofs.duplicate())
	_waiting = false
	result = r
	queue_redraw()
	if r != "":
		answered.emit(r)


func _ready_to_say() -> bool:
	return not _waiting and result == "" and book.can_accuse(who, proofs)


func seal_rect() -> Rect2:
	var s := _safe()
	return Rect2(s.end.x - _r(.30), s.end.y - _r(.60), _r(.24), _r(.24))


func paper_rect(k: int) -> Rect2:
	var s := _safe()
	var n := maxi(book.clues.size(), 1)
	var w := _r(.235)
	var room := s.size.x - _r(.06)
	var step := minf(w + _r(.015), (room - w) / maxf(n - 1, 1.0))
	var id: String = book.clues[k].id
	var up := _r(.025) if id in proofs else 0.0
	return Rect2(s.position.x + _r(.03) + k * step, s.end.y - _r(.235) - up, w, _r(.215))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.035, .040, .042))
	for i in 9:                                      # one lamp above the table
		draw_circle(Vector2(size.x * .42, size.y * .30), _r(.62 - i * .06), Color(.42, .29, .13, .035))
	var c := Vector2(size.x * .42, size.y * .30)
	draw_circle(c, _r(.085), Color(.10, .085, .07))
	draw_circle(c + Vector2(0, _r(.24)), _r(.155), Color(.075, .065, .055))
	draw_rect(Rect2(0, size.y * .56, size.x, size.y), Color(.085, .058, .040))
	draw_rect(Rect2(0, size.y * .56, size.x, _r(.006)), Color(.30, .20, .11))
	_words(Rect2(0, _r(.035), size.x * .84, _r(.07)), KvTongue.say(book.suspect_name(who)), _r(.044), KvScreen.INK)
	if result != "":
		_draw_answer()
		return
	for k in 2:                                      # the two places on the table
		var slot := Rect2(size.x * .42 + (k * 2 - 1) * _r(.30) - _r(.28), size.y * .572, _r(.56), _r(.128))
		if k < proofs.size():
			draw_rect(slot, KvWall.PAPER)
			_words(slot.grow(-_r(.012)), KvTongue.say(book.clue(proofs[k]).text), _r(.0245), KvWall.INK, HORIZONTAL_ALIGNMENT_LEFT, 3)
		else:
			draw_rect(slot, Color(KvScreen.INK, .22), false, 1.5)
	for k in book.clues.size():
		var r := paper_rect(k)
		draw_rect(Rect2(r.position + Vector2.ONE * _r(.006), r.size), Color(0, 0, 0, .4))
		draw_rect(r, KvWall.PAPER if book.clues[k].id in proofs else KvWall.PAPER.darkened(.18))
		KvSigns.draw(self, KvWall.SENSE_SIGN.get(book.clues[k].sense, "search"), r.position + Vector2(r.size.x / 2.0, _r(.060)), _r(.029), Color(KvWall.INK, .8))
		_words(Rect2(r.position + Vector2(_r(.010), _r(.106)), r.size - Vector2(_r(.020), _r(.11))), KvWall.short(KvTongue.say(book.clues[k].text)), _r(.0255), KvWall.INK, HORIZONTAL_ALIGNMENT_CENTER, 2)
	var warm := _ready_to_say()
	var s := seal_rect().get_center()
	draw_circle(s, _r(.085), Color(.52, .12, .09) if warm else Color(.16, .15, .15))
	draw_arc(s, _r(.072), 0, TAU, 48, Color(1, .8, .6, .35) if warm else Color(1, 1, 1, .08), 2.0, true)
	KvSigns.draw(self, "talk", s, _r(.032), Color(KvScreen.INK, .95 if warm else .25))
	if _held > 0.0:
		draw_arc(s, _r(.100), -PI / 2, -PI / 2 + TAU * _held / HOLD_S, 48, KvScreen.GLOW, _r(.009), true)
	if warm:
		_words(Rect2(s.x - _r(.15), s.y + _r(.105), _r(.30), _r(.05)), tr("Hold to say it"), _r(.028), Color(KvScreen.INK, .8))
	for k in book.tries_left:
		draw_circle(Vector2(s.x + (k - (book.tries_left - 1) / 2.0) * _r(.032), s.y - _r(.125)), _r(.007), Color(KvScreen.GLOW, .85))
	draw_polyline(PackedVector2Array([Vector2(_r(.085), _r(.04)), Vector2(_r(.055), _r(.066)), Vector2(_r(.085), _r(.092))]), Color(KvScreen.INK, .8), _r(.006), true)
	if book.said != "":
		_words(Rect2(0, size.y * .52, size.x * .84, _r(.05)), tr(book.said), _r(.028), Color(1, .75, .5))


func _draw_answer() -> void:
	var a := ""
	var b := ""
	match result:
		"right":
			a = tr("Yes. It was me.")
			b = KvTongue.say(str(book.truth.get("why", "")))
		"wrong_person":
			a = tr("A good question. The wrong person.")
			b = tr("The trail goes cold.") if book.state == "unsolved" else ""
		"weak_proof":
			a = tr("Is that all you have?")
			b = tr("Someone moves the things you haven't found.")
	_words(Rect2(size.x * .1, size.y * .62, size.x * .8, _r(.08)), a, _r(.052), KvScreen.INK)
	_words(Rect2(size.x * .1, size.y * .73, size.x * .8, _r(.14)), b, _r(.034), Color(KvScreen.INK, .7), HORIZONTAL_ALIGNMENT_CENTER, 3)


func _words(r: Rect2, text: String, px: float, ink: Color, how := HORIZONTAL_ALIGNMENT_CENTER, lines := 1) -> void:
	var p := TextParagraph.new()
	p.width = r.size.x
	p.alignment = how
	p.max_lines_visible = lines
	p.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p.add_string(text, get_theme_default_font(), maxi(int(px), 8))
	p.draw(get_canvas_item(), r.position, ink)


func _r(share: float) -> float:
	return share * maxf(size.y, 1.0)


func _safe() -> Rect2:
	var k := SafeArea.current(size)
	return Rect2(k.left, k.top, size.x - k.left - k.right, size.y - k.top - k.bottom)
