class_name KvScreen
extends Control
## The screen while playing: almost empty (piece 14, chapter 23).
## Left half: a stick that begins where the thumb lands and is only seen while it's used. Right half: look around.
## Right corner: one big button that shows what is near, and nothing when nothing is. Top corner: your level as a clock.
## It knows nothing about the world: KvHand decides, whoever owns this feeds it.

signal crouch_pressed
signal jump_pressed
signal view_pressed                      ## a tap on the eye: from your own eyes, or from behind you
signal lie_pressed                       ## the same button, held
signal flicked(way: Vector2)             ## from the big button, when its option says "flick": x right, y down
signal fire_pressed
signal fire_let_go
signal aim_pressed
signal load_pressed
signal arranged                         ## the buttons are where they shall be: go on
signal leaves                            ## out of this night
signal flick_over                        ## that finger is up again

const STICK_ZONE := 0.45                 ## the left part of the screen
const STICK_R := 0.11                    ## × screen height
const DEAD := 0.12
const SLIDE_OFF := 1.7                   ## × radius: further away, the finger has changed its mind
const FLICK := 0.62                      ## × radius: so far, and it was a flick
const TAP_S := 0.25                      ## shorter, and without moving: a tap
const LIE_S := 0.30                      ## held so long: down on the belly, or up from it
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
var places := KvButtons.saved()
var arranging := false: set = _set_arranging      ## the game waits, every button can be moved and made bigger
var gun := {}                            ## {rounds, holds, spare, aim, up, spread, loading} while one is in the hand, {} = none
var seen := {}                           ## verb → how often it was used

var _stick := -1
var _stick_from := Vector2.ZERO
var _stick_at := Vector2.ZERO
var _look := -1
var _look_sum := Vector2.ZERO
var _big := -1
var _low := -1
var _low_s := -1.0                       ## how long it's held, −1: it has done its work
var lies := false                        ## on the belly now
var _fire := -1
var _jump := -1
var _round := -1                         ## the finger on the eye
var _round_sum := Vector2.ZERO
var _round_s := 0.0
var _round_way := 0.0                    ## how far that finger went
var _big_from := Vector2.ZERO
var _flick := -1                         ## a finger that flicked and is still down
var _held := {}                          ## arranging: finger → where it is
var _moves := ""                         ## the button under the first finger
var _off := Vector2.ZERO                 ## the finger beside its middle
var _before := []                        ## place and size before this finger
var _spread := 0.0                       ## two fingers: how far apart at first
var _tops := -1                          ## a finger on one of the signs above
var _show := 0.0                         ## 0..1, how much of the big button is seen
var _shown := {}                         ## stays while fading out
var _shake := 0.0
var _told := []                          ## signs of the body waiting to be seen: "cold", "wet"
var _told_s := 0.0
var _clock_s := 4.0                      ## the clock is seen for a while, then rests


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mirrored = bool(Settings.get_value("hud", "kv_left"))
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
	if arranging:
		_arrange_down(i, p)
		return
	if _big < 0 and not _shown.is_empty() and p.distance_to(big_at()) <= big_r() * TOUCH_MORE:
		_big = i
		_big_from = p
		hand.press()
	elif not gun.is_empty() and _fire < 0 and p.distance_to(spot("big")) <= rad("big") * TOUCH_MORE:
		_fire = i                                # and the same finger may look around while it stays
		fire_pressed.emit()
	elif not gun.is_empty() and p.distance_to(spot("aim")) <= rad("aim") * TOUCH_MORE:
		aim_pressed.emit()
	elif not gun.is_empty() and p.distance_to(spot("load")) <= rad("load") * TOUCH_MORE:
		load_pressed.emit()
	elif _jump < 0 and p.distance_to(jump_at()) <= rad("jump") * TOUCH_MORE:
		_jump = i                                # at once, not when the finger goes up
		jump_pressed.emit()
	elif _round < 0 and p.distance_to(eye_at()) <= rad("eye") * TOUCH_MORE:
		_round = i
		_round_s = 0.0
		_round_way = 0.0
	elif _low < 0 and p.distance_to(low_at()) <= rad("low") * TOUCH_MORE:
		_low = i
		_low_s = 0.0
		if sprinting:                            # into the slide at once
			_low_s = -1.0
			crouch_pressed.emit()
	elif _on_stick_side(p):
		if _stick < 0:
			_stick = i
			_stick_from = p
			_stick_at = p
	elif _look < 0:
		_look = i


func finger_move(i: int, p: Vector2, by: Vector2) -> void:
	if arranging:
		_arrange_move(i, p)
		return
	if i == _stick:
		_stick_at = p
		var pull := (p - _stick_from) / _r(STICK_R)
		var n := pull.length()
		move = Vector2.ZERO if n < DEAD else (Vector2(pull.x, -pull.y) / n) * clampf((n - DEAD) / (1.0 - DEAD), 0.0, 1.0)
		sprinting = n > SPRINT_PULL and -pull.y > absf(pull.x)
		# The stick follows a thumb that wanders, so turning back is always near.
		if n > SPRINT_PULL * 1.25:
			_stick_from = p - (p - _stick_from).limit_length(_r(STICK_R) * SPRINT_PULL * 1.25)
	elif i == _look or i == _fire or i == _jump:
		_look_sum += by
	elif i == _round:
		_round_sum += by
		_round_way += by.length()
	elif i == _big and hand.locked().get("flick", false):
		if p.distance_to(_big_from) > big_r() * FLICK:
			_big = -1
			_flick = i
			hand.release(true)
			flicked.emit((p - _big_from).normalized())
	elif i == _big and p.distance_to(big_at()) > big_r() * SLIDE_OFF:
		_big = -1
		hand.release(true)


func finger_up(i: int, _p: Vector2, broken := false) -> void:
	if arranging:
		_arrange_up(i, _p, broken)
		return
	if i == _stick:
		_stick = -1
		move = Vector2.ZERO
		sprinting = false
	elif i == _look:
		_look = -1
	elif i == _round:
		_round = -1
		if not broken and _round_s < TAP_S and _round_way < _r(0.03):
			view_pressed.emit()
	elif i == _jump:
		_jump = -1
	elif i == _fire:
		_fire = -1
		fire_let_go.emit()
	elif i == _low:
		_low = -1
		if _low_s >= 0.0 and not broken:
			crouch_pressed.emit()
		_low_s = -1.0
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
	if _fire >= 0:
		_fire = -1
		fire_let_go.emit()
	_stick = -1
	_jump = -1
	_round = -1
	_round_sum = Vector2.ZERO
	_look = -1
	_big = -1
	_low = -1
	_low_s = -1.0
	_look_sum = Vector2.ZERO
	move = Vector2.ZERO
	sprinting = false


func take_look() -> Vector2:
	var d := _look_sum
	_look_sum = Vector2.ZERO
	return d


## Is the finger still on the trigger? An automatic gun asks.
func fire_held() -> bool:
	return _fire >= 0 and not arranging


## The same for the finger on the eye.
func take_round() -> Vector2:
	var d := _round_sum
	_round_sum = Vector2.ZERO
	return d


func looks_round() -> bool:
	return _round >= 0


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
	if _low >= 0 and _low_s >= 0.0:
		_low_s += delta
		if _low_s >= LIE_S:
			_low_s = -1.0
			lie_pressed.emit()
	if _round >= 0:
		_round_s += delta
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
	return spot("big" if gun.is_empty() else "hand")


func big_r() -> float:
	return rad("big" if gun.is_empty() else "hand")


func spot(id: String) -> Vector2:
	return _at(places.where(id))


func rad(id: String) -> float:
	return _r(places.radius(id))


func low_at() -> Vector2:
	return spot("low")


func jump_at() -> Vector2:
	return spot("jump")


func eye_at() -> Vector2:
	return spot("eye")


# ---------------------------------------------------------------- putting the buttons where you like them (D-1837)

const TOPS := ["go_on", "as_new", "left_hand", "leave"]      ## the signs above, from the left


func _set_arranging(on: bool) -> void:
	if on == arranging:
		return
	let_go()
	arranging = on
	_held = {}
	_moves = ""
	_tops = -1
	if not on:
		places.save()
		Settings.set_value("hud", "kv_left", mirrored)
	queue_redraw()


func top_at(k: int) -> Vector2:
	var s := _safe()
	return s.position + Vector2(s.size.x * (0.5 + (k - 1.5) * 0.09), s.size.y * 0.12)


func _arrange_down(i: int, p: Vector2) -> void:
	_held[i] = p
	if _held.size() == 2 and _moves != "":
		_spread = maxf((_held.values()[0] as Vector2).distance_to(_held.values()[1]), 1.0)
		_before[1] = places.big(_moves)
		return
	if _held.size() > 1:
		return
	for k in TOPS.size():
		if p.distance_to(top_at(k)) < _r(0.062) * TOUCH_MORE:
			_tops = k
			return
	var near := INF
	for id: String in KvButtons.OF:
		var d := p.distance_to(spot(id)) / rad(id)
		if d < TOUCH_MORE and d < near:
			near = d
			_moves = id
	if _moves != "":
		_off = p - spot(_moves)
		_before = [places.where(_moves), places.big(_moves), places.big(_moves)]
		_held = {i: p}


func _arrange_move(i: int, p: Vector2) -> void:
	if not _held.has(i):
		return
	_held[i] = p
	if _moves == "":
		return
	if _held.size() >= 2:
		var v := _held.values()
		places.size[_moves] = clampf(_before[1] * (v[0] as Vector2).distance_to(v[1]) / _spread, KvButtons.SMALL, KvButtons.BIG)
	elif i == _held.keys()[0]:
		_put(_moves, p - _off)


## Always whole on the screen, clear of the notch.
func _put(id: String, p: Vector2) -> void:
	var s := _safe()
	var r := rad(id) + 2.0
	p = p.clamp(s.position + Vector2(r, r), s.end - Vector2(r, r))
	var n := (p - s.position) / s.size
	places.at[id] = Vector2(1.0 - n.x if mirrored else n.x, n.y)


func _arrange_up(i: int, p: Vector2, broken: bool) -> void:
	_held.erase(i)
	if _tops >= 0:
		var k := _tops
		_tops = -1
		if not broken and p.distance_to(top_at(k)) < _r(0.062) * SLIDE_OFF:
			match TOPS[k]:
				"go_on": arranged.emit()
				"as_new": places.fresh()
				"left_hand": mirrored = not mirrored
				"leave": leaves.emit()
		return
	if _moves == "":
		return
	if not _held.is_empty():                 # the other finger may go on moving it
		_off = (_held.values()[0] as Vector2) - spot(_moves)
		return
	_put(_moves, spot(_moves))               # it may have grown over the edge
	var s := _safe()
	if places.under(_moves, s.size.x / maxf(s.size.y, 1.0)) != "":      # never one on another: back where it was
		places.at[_moves] = _before[0]
		places.size[_moves] = _before[2]
		Haptics.buzz(60, 0.6)
	_moves = ""


func _draw_arranging() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.03, 0.04, 0.55))
	var s := _safe()
	for id: String in KvButtons.OF:
		var bad := id == _moves and places.under(id, s.size.x / maxf(s.size.y, 1.0)) != ""
		var c := Color(0.95, 0.35, 0.25) if bad else GLOW if id == _moves else INK
		draw_circle(spot(id), rad(id), Color(0.02, 0.07, 0.08, 0.6))
		draw_arc(spot(id), rad(id), 0, TAU, 56, Color(c, 0.9), 2.5, true)
		KvSigns.draw(self, KvButtons.OF[id][2], spot(id), rad(id) * 0.52, Color(c, 0.95))
	for k in TOPS.size():
		var r := _r(0.062) * (0.92 if _tops == k else 1.0)
		draw_circle(top_at(k), r, Color(0.02, 0.07, 0.08, 0.75))
		draw_arc(top_at(k), r, 0, TAU, 40, Color(GLOW if k == 0 or TOPS[k] == "left_hand" and mirrored else INK, 0.8), 2.0, true)
		KvSigns.draw(self, TOPS[k], top_at(k), r * 0.52, Color(INK, 0.95))


func _draw() -> void:
	if not enabled:
		return
	if arranging:
		_draw_arranging()
		return
	if _stick >= 0:
		draw_circle(_stick_from, _r(STICK_R), Color(INK, 0.06))
		draw_arc(_stick_from, _r(STICK_R), 0, TAU, 48, Color(INK, 0.22), 1.5, true)
		draw_circle(_stick_from + (_stick_at - _stick_from).limit_length(_r(STICK_R)), _r(0.04), Color(GLOW if sprinting else INK, 0.35))
	draw_arc(low_at(), rad("low"), 0, TAU, 32, Color(INK, 0.14 if _low < 0 else 0.6), 1.5, true)
	if _low >= 0 and _low_s > 0.08:
		draw_arc(low_at(), rad("low"), -PI / 2.0, -PI / 2.0 + TAU * minf(_low_s / LIE_S, 1.0), 32, Color(GLOW, 0.95), 3.0, true)
	KvSigns.draw(self, "flat" if lies else "low", low_at(), rad("low") * 0.5, Color(INK, 0.9 if _low >= 0 else 0.55 if lies else 0.3))
	draw_arc(jump_at(), rad("jump"), 0, TAU, 32, Color(INK, 0.14 if _jump < 0 else 0.6), 1.5, true)
	KvSigns.draw(self, "hop", jump_at(), rad("jump") * 0.5, Color(INK, 0.3 if _jump < 0 else 0.9))
	draw_arc(eye_at(), rad("eye") * 0.9, 0, TAU, 32, Color(INK, 0.14 if _round < 0 else 0.6), 1.5, true)
	KvSigns.draw(self, "search", eye_at(), rad("eye") * 0.5, Color(INK, 0.3 if _round < 0 else 0.9))
	if not gun.is_empty():
		_draw_gun()
	if _show > 0.0 and not _shown.is_empty():
		_draw_big()


## The trigger with a small light for every round, the eye over the sights, the drum. A dot where it points.
func _draw_gun() -> void:
	var p := spot("big")
	var r := rad("big") * (0.92 if _fire >= 0 else 1.0)
	draw_circle(p, r, Color(0.02, 0.07, 0.08, 0.42))
	draw_arc(p, r, 0, TAU, 64, Color(INK, 0.55), 2.0, true)
	KvSigns.draw(self, "gun", p, r * 0.52, Color(INK, 0.95))
	var n := int(gun.holds)
	for i in n:
		var q := p + Vector2.from_angle(-PI / 2.0 + TAU * i / n) * (r + _r(0.020))
		draw_circle(q, _r(0.0085 if n < 12 else 0.0055), Color(GLOW, 0.95) if i < int(gun.rounds) else Color(INK, 0.22))
	var a := spot("aim")
	draw_circle(a, rad("aim"), Color(0.02, 0.07, 0.08, 0.36))
	draw_arc(a, rad("aim"), 0, TAU, 48, Color(GLOW if gun.aim else INK, 0.8 if gun.aim else 0.45), 2.0, true)
	KvSigns.draw(self, "aim", a, rad("aim") * 0.55, Color(INK, 0.9))
	if int(gun.rounds) < n and int(gun.spare) > 0:
		var l := spot("load")
		var on: bool = gun.loading or int(gun.rounds) == 0
		draw_circle(l, rad("load"), Color(0.02, 0.07, 0.08, 0.36))
		draw_arc(l, rad("load"), 0, TAU, 40, Color(GLOW if on else INK, 0.8 if on else 0.4), 2.0, true)
		KvSigns.draw(self, "reload", l, rad("load") * 0.55, Color(INK, 0.9))
	if float(gun.ads) < 0.5 and not gun.loading and _round < 0:      # over the sights there are real sights
		var c := size / 2.0
		var k := 0.35 + 0.55 * float(gun.up)
		draw_circle(c, _r(0.0028), Color(INK, k))
		var wide := maxf(float(gun.spread), _r(0.008))
		for i in 4:
			var w := Vector2.from_angle(PI / 2.0 * i)
			draw_line(c + w * wide, c + w * (wide + _r(0.010)), Color(INK, k * 0.8), 2.0, true)


func _draw_big() -> void:
	var p := big_at() + Vector2(sin(_shake * 60.0) * _r(0.01) * signf(_shake), 0)
	var r := big_r() * (0.92 if hand.is_down() else lerpf(0.85, 1.0, _show))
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
