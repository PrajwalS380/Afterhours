class_name KvScreen
extends Control
## The screen while playing: almost empty (piece 14, chapter 23).
## Left half: a stick that begins where the thumb lands and is only seen while it's used. Right half: look around.
## Right corner: one big button that shows what is near, and nothing when nothing is. Top corner: your level as a clock.
## It knows nothing about the world: KvHand decides, whoever owns this feeds it.

signal crouch_pressed
signal flicked(way: Vector2)             ## from the big button, when its option says "flick": x right, y down
signal flick_over                        ## that finger is up again

const STICK_ZONE := 0.45                 ## the left part of the screen
const STICK_R := 0.11                    ## × screen height
const DEAD := 0.12
const BIG_R := 0.105
const LOW_R := 0.062
const BIG_AT := Vector2(0.875, 0.70)
const LOW_AT := Vector2(0.955, 0.90)
const SLIDE_OFF := 1.7                   ## × radius: further away, the finger has changed its mind
const FLICK := 0.62                      ## × radius: so far, and it was a flick
const TOUCH_MORE := 1.25                 ## a thumb may miss the picture by this much
const SPRINT_PULL := 1.35
const TELL_S := 5.0
const WORD_TIMES := 5                    ## the word is shown the first few times, then the sign is enough
const INK := Color(0.96, 0.93, 0.85)
const GLOW := Color(0.95, 0.69, 0.29)

var hand := KvHand.new()
var level := 1
var move := Vector2.ZERO                 ## x right, y forward, length ≤ 1
var sprinting := false
var enabled := true: set = _set_enabled
var mirrored := false                    ## for left-handed players
var seen := {}                           ## verb → how often it was used

var _stick := -1
var _stick_from := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _look := -1
var _look_sum := Vector2.ZERO
var _big := -1
var _low := -1
var _big_from := Vector2.ZERO
var _flick := -1                         ## a finger that flicked and is still down
var _show := 0.0                         ## 0..1, how much of the big button is seen
var _shown := {}                         ## stays while fading out
var _shake := 0.0
var _told := []                          ## signs of the body waiting to be seen: "cold", "wet"
var _told_s := 0.0
var _clock_s := 4.0                      ## the clock is seen for a while, then rests


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hand.done.connect(func(o: Dictionary) -> void: seen[o.verb] = int(seen.get(o.verb, 0)) + 1)
	hand.refused.connect(func(_o: Dictionary, why: String) -> void: _shake = 0.25 if why == "early" else 0.0)


func _notification(what: int) -> void:
	# A call comes in, the app goes to the back: no finger stays pressed.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		let_go()


func _input(e: InputEvent) -> void:
	if not enabled:
		return
	if e is InputEventScreenTouch:
		if e.pressed and not e.canceled:
			finger_down(e.index, e.position)
		else:
			finger_up(e.index, e.position, e.canceled)
	elif e is InputEventScreenDrag:
		finger_move(e.index, e.position, e.relative)


func finger_down(i: int, p: Vector2) -> void:
	if _big < 0 and not _shown.is_empty() and p.distance_to(big_at()) <= _r(BIG_R) * TOUCH_MORE:
		_big = i
		_big_from = p
		hand.press()
	elif _low < 0 and p.distance_to(low_at()) <= _r(LOW_R) * TOUCH_MORE:
		_low = i
		crouch_pressed.emit()
	elif _on_stick_side(p):
		if _stick < 0:
			_stick = i
			_stick_from = p
			_stick_at = p
	elif _look < 0:
		_look = i


func finger_move(i: int, p: Vector2, by: Vector2) -> void:
	if i == _stick:
		_stick_at = p
		var pull := (p - _stick_from) / _r(STICK_R)
		var n := pull.length()
		move = Vector2.ZERO if n < DEAD else (Vector2(pull.x, -pull.y) / n) * clampf((n - DEAD) / (1.0 - DEAD), 0.0, 1.0)
		sprinting = n > SPRINT_PULL and -pull.y > absf(pull.x)
		# The stick follows a thumb that wanders, so turning back is always near.
		if n > SPRINT_PULL * 1.25:
			_stick_from = p - (p - _stick_from).limit_length(_r(STICK_R) * SPRINT_PULL * 1.25)
	elif i == _look:
		_look_sum += by
	elif i == _big and hand.locked().get("flick", false):
		if p.distance_to(_big_from) > _r(BIG_R) * FLICK:
			_big = -1
			_flick = i
			hand.release(true)
			flicked.emit((p - _big_from).normalized())
	elif i == _big and p.distance_to(big_at()) > _r(BIG_R) * SLIDE_OFF:
		_big = -1
		hand.release(true)


func finger_up(i: int, _p: Vector2, broken := false) -> void:
	if i == _stick:
		_stick = -1
		move = Vector2.ZERO
		sprinting = false
	elif i == _look:
		_look = -1
	elif i == _low:
		_low = -1
	elif i == _flick:
		_flick = -1
		flick_over.emit()
	elif i == _big:
		_big = -1
		hand.release(broken)


func let_go() -> void:
	if _big >= 0:
		hand.release(true)
	if _flick >= 0:
		_flick = -1
		flick_over.emit()
	_stick = -1
	_look = -1
	_big = -1
	_low = -1
	_look_sum = Vector2.ZERO
	move = Vector2.ZERO
	sprinting = false


func take_look() -> Vector2:
	var d := _look_sum
	_look_sum = Vector2.ZERO
	return d


## Something is about to matter: one small sign, once, for a few seconds. Never two at the same time.
func tell(what: String) -> void:
	if what not in _told:
		_told.append(what)


func set_level(n: int) -> void:
	level = clampi(n, 1, 720)
	_clock_s = 4.0


## Level 1 is 3:17, level 720 is 3:17 once more, twelve hours later: one level is one minute.
static func level_clock(n: int) -> String:
	var m := (3 * 60 + 17 + n - 1) % 720
	return "%d:%02d" % [12 if m < 60 else floori(m / 60.0), m % 60]


func _process(delta: float) -> void:
	if not hand.chosen.is_empty():
		_shown = hand.chosen
	var want := 1.0 if not hand.chosen.is_empty() else 0.0
	_show = move_toward(_show, want, delta / (0.12 if want > 0.0 else 0.25))
	if _show <= 0.0 and _big < 0:
		_shown = {}
	_shake = maxf(_shake - delta, 0.0)
	_clock_s = maxf(_clock_s - delta, 0.0)
	if not _told.is_empty():
		_told_s += delta
		if _told_s > TELL_S:
			_told_s = 0.0
			_told.pop_front()
	queue_redraw()


func big_at() -> Vector2:
	return _at(BIG_AT)


func low_at() -> Vector2:
	return _at(LOW_AT)


func _draw() -> void:
	if not enabled:
		return
	if _stick >= 0:
		draw_circle(_stick_from, _r(STICK_R), Color(INK, 0.06))
		draw_arc(_stick_from, _r(STICK_R), 0, TAU, 48, Color(INK, 0.22), 1.5, true)
		draw_circle(_stick_from + (_stick_at - _stick_from).limit_length(_r(STICK_R)), _r(0.04), Color(GLOW if sprinting else INK, 0.35))
	draw_arc(low_at(), _r(LOW_R), 0, TAU, 32, Color(INK, 0.14 if _low < 0 else 0.6), 1.5, true)
	KvSigns.draw(self, "low", low_at(), _r(LOW_R) * 0.5, Color(INK, 0.3 if _low < 0 else 0.9))
	if _show > 0.0 and not _shown.is_empty():
		_draw_big()


func _draw_big() -> void:
	var p := big_at() + Vector2(sin(_shake * 60.0) * _r(0.01) * signf(_shake), 0)
	var r := _r(BIG_R) * (0.92 if hand.is_down() else lerpf(0.85, 1.0, _show))
	draw_circle(p, r, Color(0.02, 0.07, 0.08, 0.42 * _show))
	draw_arc(p, r, 0, TAU, 64, Color(INK, 0.55 * _show), 2.0, true)
	if float(_shown.get("hold", 0.0)) > 0.0:
		draw_arc(p, r + _r(0.012), 0, TAU, 64, Color(GLOW, 0.2 * _show), _r(0.007), true)
		if hand.progress() > 0.0:
			draw_arc(p, r + _r(0.012), -PI / 2, -PI / 2 + TAU * hand.progress(), 64, Color(GLOW, 0.95), _r(0.009), true)
	KvSigns.draw(self, _shown.verb, p, r * 0.52, Color(INK, 0.95 * _show))
	if KvSay.words_on():
		var s := int(_r(0.034))
		draw_string(get_theme_default_font(), p + Vector2(-r * 2, -r - _r(0.022)), KvSigns.word(_shown.verb), HORIZONTAL_ALIGNMENT_CENTER, r * 4, s, Color(INK, 0.85 * _show))


func _set_enabled(on: bool) -> void:
	enabled = on
	if not on:
		let_go()
	queue_redraw()


func _on_stick_side(p: Vector2) -> bool:
	var x := p.x / maxf(size.x, 1.0)
	return x > 1.0 - STICK_ZONE if mirrored else x < STICK_ZONE


func _r(share: float) -> float:
	return share * maxf(size.y, 1.0)


func _safe() -> Rect2:
	var k := SafeArea.current(size)
	return Rect2(k.left, k.top, size.x - k.left - k.right, size.y - k.top - k.bottom)


func _at(n: Vector2) -> Vector2:
	var c := _safe()
	return c.position + Vector2(1.0 - n.x if mirrored else n.x, n.y) * c.size
