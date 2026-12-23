class_name KvWall
extends Control
## The case wall (piece 20, chapter 43). Papers on old plaster, four faces, red thread.
##   Drag a paper to move it. Pull from its nail to tie a thread, the same again takes it off.
##   Touch a paper to read it. Touch a face to begin accusing. New clues lie on the ledge below until you pin them.

signal back_pressed
signal accuse_pressed(suspect: String)

const PAPER := Color(0.90, 0.85, 0.73)
const INK := Color(0.16, 0.13, 0.11)
const THREAD := Color(0.72, 0.13, 0.11)
const NAIL := Color(0.80, 0.68, 0.42)
const CARD := Vector2(0.250, 0.200)          ## × screen height
const NAIL_R := 0.042                        ## the part of a paper a thumb pulls thread from
const TAP := 0.018                           ## a finger that moved less than this was a tap
const SMALL_WORDS := ["a", "an", "the", "in", "on", "of", "at", "to", "from", "for", "with", "by", "and", "that", "no", "who", "which",
	"का", "की", "के", "में", "से", "पर", "को", "ने", "और", "एक"]
const SENSE_SIGN := {"seen": "search", "heard": "talk", "felt": "take", "smelled": "light"}

var book: KvCaseBook
var reading := ""                            ## the clue held close, "" = none
var _finger := -1
var _from := Vector2.ZERO
var _at := Vector2.ZERO
var _grab := ""
var _grab_by := Vector2.ZERO
var _pulling := false
var _moved := false


func _init(b: KvCaseBook = null) -> void:
	book = b if b else KvCaseBook.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	book.changed.connect(queue_redraw)


func _exit_tree() -> void:
	book.send_wall()


func _process(delta: float) -> void:
	book.tick(delta)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		if e.pressed:
			finger_down(e.index, e.position)
		else:
			finger_up(e.index, e.position)
		accept_event()
	elif e is InputEventScreenDrag:
		finger_move(e.index, e.position)
		accept_event()


func finger_down(i: int, p: Vector2) -> void:
	if _finger >= 0:
		return
	_finger = i
	_from = p
	_at = p
	_moved = false
	_grab = ""
	_pulling = false
	if reading != "":
		return
	_grab = card_at(p)
	if _grab != "":
		_grab_by = p - rect_of(_grab).position
		_pulling = book.cards.has(_grab) and p.distance_to(nail_of(_grab)) <= _r(NAIL_R)


func finger_move(i: int, p: Vector2) -> void:
	if i != _finger:
		return
	_at = p
	_moved = _moved or p.distance_to(_from) > _r(TAP)
	queue_redraw()


func finger_up(i: int, p: Vector2) -> void:
	if i != _finger:
		return
	_finger = -1
	_at = p
	_moved = _moved or p.distance_to(_from) > _r(TAP)
	var g := _grab
	_grab = ""
	if reading != "":
		reading = ""
	elif not _moved:
		if g != "":
			reading = g
		elif face_at(p) != "":
			if book.state == "open":
				accuse_pressed.emit(face_at(p))
		elif back_rect().has_point(p):
			back_pressed.emit()
	elif g != "" and _pulling:
		var to := face_at(p)
		if to == "":
			to = card_at(p)
		if to != "":
			book.tie(g, to)
	elif g != "":
		var a := area()
		if p.y > ledge().position.y:
			book.unpin(g)
		else:
			book.pin(g, (p - _grab_by - a.position) / (a.size - _card()))
	_pulling = false
	queue_redraw()


# ---------------------------------------------------------------- where things are

## The part of the wall for papers, below the faces and above the ledge.
func area() -> Rect2:
	var s := _safe()
	return Rect2(s.position + Vector2(_r(.02), _r(.27)), Vector2(s.size.x - _r(.04), s.size.y - _r(.27) - _r(.225)))


func ledge() -> Rect2:
	var s := _safe()
	return Rect2(s.position.x, s.end.y - _r(.21), s.size.x, _r(.21))


func back_rect() -> Rect2:
	return Rect2(_safe().position + Vector2.ONE * _r(.015), Vector2.ONE * _r(.11))


func face_pos(k: int) -> Vector2:
	var s := _safe()
	var n := maxi(book.suspects.size(), 1)
	return Vector2(s.position.x + s.size.x * (.5 + (k - (n - 1) / 2.0) * minf(.19, .8 / n)), s.position.y + _r(.115))


func face_at(p: Vector2) -> String:
	for k in book.suspects.size():
		if p.distance_to(face_pos(k)) <= _r(.105):
			return book.suspects[k].id
	return ""


## Clues that aren't on the wall yet, in the order they were found.
func loose() -> Array:
	return book.clues.filter(func(c: Dictionary) -> bool: return not book.cards.has(c.id)).map(func(c: Dictionary) -> String: return c.id)


func rect_of(id: String) -> Rect2:
	var c := _card()
	if id == _grab and _moved and not _pulling:
		return Rect2(_at - _grab_by, c)
	if book.cards.has(id):
		var a := area()
		return Rect2(a.position + book.cards[id] * (a.size - c), c)
	var l := loose()
	var room := ledge()
	var step := minf(c.x + _r(.015), (room.size.x - _r(.04) - c.x) / maxf(l.size() - 1, 1.0))
	return Rect2(room.position + Vector2(_r(.02) + l.find(id) * step, _r(.012)), c)


func nail_of(id: String) -> Vector2:
	var r := rect_of(id)
	return Vector2(r.get_center().x, r.position.y + _r(.016))


## The paper on top at this point. The one drawn last is on top.
func card_at(p: Vector2) -> String:
	var order := loose() + book.cards.keys()
	order.reverse()
	for id: String in order:
		if rect_of(id).has_point(p) or (book.cards.has(id) and p.distance_to(nail_of(id)) <= _r(NAIL_R)):
			return id
	return ""


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	_draw_wall()
	for k in book.suspects.size():
		_draw_face(book.suspects[k], face_pos(k))
	var l := ledge()
	draw_rect(l, Color(.09, .065, .05))
	draw_rect(Rect2(l.position, Vector2(l.size.x, _r(.008))), Color(.32, .23, .15))
	for id: String in book.cards:
		_draw_card(id)
	for t: Array in book.threads:
		if book.cards.has(t[0]):
			_draw_thread(nail_of(t[0]), _end_of(t[1]), book.sags(t))
	for id: String in loose():
		_draw_card(id)
	if _pulling and _finger >= 0 and _grab != "" and _moved:
		_draw_thread(nail_of(_grab), _at, false)
	elif _grab != "" and _moved:
		_draw_card(_grab)
	var b := back_rect().get_center()
	draw_polyline(PackedVector2Array([b + Vector2(_r(.018), -_r(.026)), b + Vector2(-_r(.012), 0), b + Vector2(_r(.018), _r(.026))]), Color(KvScreen.INK, .8), _r(.006), true)
	if book.clues.is_empty() and book.state == "open":
		_words(Rect2(0, size.y * .5, size.x, _r(.06)), tr("Nothing on the wall yet."), _r(.036), Color(KvScreen.INK, .6), HORIZONTAL_ALIGNMENT_CENTER)
	if book.said != "":
		_words(Rect2(0, l.position.y - _r(.055), size.x, _r(.05)), tr(book.said), _r(.030), Color(1, .75, .5), HORIZONTAL_ALIGNMENT_CENTER)
	if reading != "":
		_draw_close()


func _draw_wall() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(.20, .225, .205))
	var rng := RandomNumberGenerator.new()
	rng.seed = 317
	for i in 26:                                     # old paint: soft patches, then a few cracks
		var c := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var tone := Color(.27, .29, .25, .10) if i % 2 == 0 else Color(.12, .14, .13, .12)
		for k in 4:
			draw_circle(c, _r(rng.randf_range(.05, .16)) * (1.0 + k * .22), Color(tone, tone.a * .5))
	for i in 7:
		var p := PackedVector2Array([Vector2(rng.randf() * size.x, rng.randf() * size.y)])
		var way := rng.randf() * TAU
		for k in 7:
			way += rng.randf_range(-.6, .6)
			p.append(p[-1] + Vector2.from_angle(way) * _r(rng.randf_range(.015, .04)))
		draw_polyline(p, Color(.08, .09, .085, .55), 1.0, true)


func _draw_face(s: Dictionary, p: Vector2) -> void:
	var w := _r(.13)
	var r := Rect2(p - Vector2(w, w * 1.12) / 2.0, Vector2(w, w * 1.12))
	draw_rect(Rect2(r.position + Vector2.ONE * _r(.006), r.size), Color(0, 0, 0, .35))
	draw_rect(r, PAPER)
	var photo := r.grow_individual(-_r(.008), -_r(.008), -_r(.008), -_r(.034))
	draw_rect(photo, Color(.33, .31, .27))
	var c := photo.get_center()
	draw_circle(c + Vector2(0, -_r(.010)), _r(.021), Color(.12, .115, .105))     # until the real faces are made (piece 8)
	draw_circle(c + Vector2(0, _r(.040)), _r(.034), Color(.12, .115, .105))
	draw_rect(Rect2(photo.position.x, photo.end.y, photo.size.x, _r(.030)), PAPER)
	_words(Rect2(r.position.x - _r(.02), r.end.y - _r(.032), r.size.x + _r(.04), _r(.03)), KvTongue.say(s.name), _r(.020), INK, HORIZONTAL_ALIGNMENT_CENTER)
	draw_circle(Vector2(p.x, r.position.y + _r(.010)), _r(.007), NAIL)


func _draw_card(id: String) -> void:
	var c := book.clue(id)
	var r := rect_of(id)
	draw_rect(Rect2(r.position + Vector2.ONE * _r(.007), r.size), Color(0, 0, 0, .32))
	var tone := PAPER.darkened((hash(id) % 5) * .025)
	draw_rect(r, tone)
	KvSigns.draw(self, SENSE_SIGN.get(c.sense, "search"), r.position + Vector2(r.size.x / 2.0, _r(.068)), _r(.031), Color(INK, .8))
	_words(Rect2(r.position + Vector2(_r(.010), _r(.116)), r.size - Vector2(_r(.020), _r(.12))), short(KvTongue.say(c.text)), _r(.0265), INK, HORIZONTAL_ALIGNMENT_CENTER, 2)
	if book.cards.has(id):
		draw_circle(nail_of(id) + Vector2(1, 2), _r(.010), Color(0, 0, 0, .4))
		draw_circle(nail_of(id), _r(.009), NAIL)


## The few words on a paper: up to the first pause, five words at most. The rest is read by touching it.
static func short(text: String) -> String:
	var cut := text.length()
	for stop in [":", ",", ".", "।", "\""]:
		var i := text.find(stop)
		if i > 0:
			cut = mini(cut, i)
	var w := Array(text.substr(0, cut).split(" ", false)).slice(0, 5)
	while w.size() > 1 and str(w.back()).to_lower() in SMALL_WORDS:
		w.pop_back()
	return " ".join(w)


func _draw_close() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, .62))
	var c := book.clue(reading)
	var r := Rect2(size / 2.0 - Vector2(_r(.52), _r(.24)), Vector2(_r(1.04), _r(.48)))
	draw_rect(Rect2(r.position + Vector2.ONE * _r(.012), r.size), Color(0, 0, 0, .4))
	draw_rect(r, PAPER)
	KvSigns.draw(self, SENSE_SIGN.get(c.sense, "search"), r.position + Vector2(_r(.075), _r(.075)), _r(.036), Color(INK, .8))
	_words(Rect2(r.position + Vector2(_r(.05), _r(.15)), r.size - Vector2(_r(.10), _r(.17))), KvTongue.say(c.text), _r(.044), INK, HORIZONTAL_ALIGNMENT_LEFT, 6)


func _draw_thread(a: Vector2, b: Vector2, loose_: bool) -> void:
	var hang := _r(.10) if loose_ else minf(a.distance_to(b) * .04, _r(.02))
	var p := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		p.append(a.lerp(b, t) + Vector2(0, hang * 4.0 * t * (1.0 - t)))
	var under := PackedVector2Array()
	for q in p:
		under.append(q + Vector2(1.5, 3))
	draw_polyline(under, Color(0, 0, 0, .3), _r(.005), true)
	draw_polyline(p, Color(THREAD.darkened(.35), .75) if loose_ else THREAD, _r(.0045), true)


func _end_of(id: String) -> Vector2:
	for k in book.suspects.size():
		if book.suspects[k].id == id:
			return face_pos(k) + Vector2(0, -_r(.13) * .56 + _r(.010))
	return nail_of(id)


## Words in a box, cut with "…" when they don't fit.
func _words(r: Rect2, text: String, px: float, ink: Color, how: HorizontalAlignment, lines := 1) -> void:
	var p := TextParagraph.new()
	p.width = r.size.x
	p.alignment = how
	p.max_lines_visible = lines
	p.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	p.add_string(text, get_theme_default_font(), maxi(int(px), 8))
	p.draw(get_canvas_item(), r.position, ink)


func _card() -> Vector2:
	return CARD * maxf(size.y, 1.0)


func _r(share: float) -> float:
	return share * maxf(size.y, 1.0)


func _safe() -> Rect2:
	var k := SafeArea.current(size)
	return Rect2(k.left, k.top, size.x - k.left - k.right, size.y - k.top - k.bottom)
